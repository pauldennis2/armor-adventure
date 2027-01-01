-- Survival equipment that reacts to being hit, for the Promethium Armor's wearer and for
-- the Promethium Warpotron / Spidertron ("the host"). Prototypes:
-- prototypes/battle_equipment.lua, prototypes/mirror_images.lua.
--
--   * Regenerative Plating, vehicles only: the engine applies an armor's resistances to a
--     character's energy shields, but a vehicle's shields take the full damage (headless
--     test, 2026-12-24). So what the host's resistances would have stopped is given back
--     to the plating's shield. The engine splits a hit evenly over all shields, so the plating
--     stays full while the others drain, then holds alone, taking only resisted damage.
--   * Phase Mirror: when a hit gets through the shields and health is below MIRROR_HEALTH,
--     the host survives it and mirror images run off in all directions. Turrets ignore images
--     by themselves, so nearby turrets are pointed at them (shooting_target). The images shoot
--     at nearby enemies, weakly, which also turns those enemies on them. With a Promethium
--     Core of the mirror's quality or better in the same grid, the host also goes out of
--     phase: it can't be hit or targeted. It needs a full energy buffer (240 MJ) and empties
--     it; the engine refills it from the grid.
--   * Kinetic Reservoir: raw damage taken from enemies charges it; full, it lets go in a
--     shockwave that hurts every enemy military target around the host. A Promethium Core of
--     its quality or better in the same grid adds the gun turret damage research bonus.
-- For the Warpotron, a core its driver wears counts as in the same grid (promethium_core.lua).
--
-- UPS: one call per hit on a character or one of our spiders; what the host carries is read
-- from its grid at most once a second. Shockwaves, retargeting and image cleanup run from
-- control.lua's 10-tick handler, which does two next() checks while nothing is going on.
--
-- storage.battle_kits: unit_number -> {entity, refresh (tick to re-read the grid), plating,
--   mirror (equipment or nil), reservoir (quality level or nil), core (its quality
--   level or nil), mirror_ready (tick), charge, wave_ready (tick)}
-- storage.battle_phases: unit_number -> {entity, riders, phase_end (nil: not out of
--   phase), images, images_end, retarget (tick), retarget_every, shot_damage}
-- storage.battle_waves: unit_number -> kit, shockwaves due at the next 10-tick step

local promethium_spider = require("equipment.promethium_spider")
local promethium_core   = require("equipment.promethium_core")

local M = {}

local PLATING   = {["regenerative-plating"] = true, ["regenerative-plating-intensified"] = true}
local MIRROR    = "phase-mirror-equipment"
local RESERVOIR = "kinetic-reservoir-equipment"

local IMAGE_CHARACTER = "mirror-image-character"
local IMAGE_SPIDER    = "mirror-image-warpotron"

local KIT_REFRESH = 60

-- Phase Mirror. Quality level: normal 0 ... legendary 5.
local MIRROR_HEALTH   = 0.9
local function mirror_cooldown(level) return (300 - 30 * math.min(level, 4)) * 60 end  -- 300/270/240/210/180 s
local IMAGE_TICKS     = 3 * 60
local RETARGET_RADIUS = 40
local BURST_RADIUS    = 4     -- the mist burst (prototypes/battle_effects.lua)
local BURST_TICKS     = 24
local function phase_ticks(level) return 60 + 18 * level end               -- 1 s ... 2.5 s
local function image_count(level) return 3 + math.floor(level / 2) end     -- 3 ... 5

-- The images' weapon: one shot per image every IMAGE_SHOT_STEPS 10-tick steps, staggered.
-- A fifth of the laser damage research bonus applies.
local IMAGE_RANGE      = 18
local IMAGE_SHOT_STEPS = 3
local BEAM_TICKS       = 15
local IMAGE_RESEARCH   = 0.2
local function image_damage(level) return 10 * (1 + 0.3 * level) end       -- 10 ... 25

-- Kinetic Reservoir.
local CAPACITY      = 10000   -- raw damage
local WAVE_INTERVAL = 2 * 60  -- at most one shockwave per
local function wave_radius(level) return 10 + 2 * math.min(level, 4) end   -- 10/12/14/16/18
local function wave_damage(level) return 240 * (1 + 0.3 * level) end       -- 240 ... 600
local WAVE_TICKS    = 36      -- how long the ring lives (prototypes/battle_effects.lua)
local WAVE_RIM      = 0.3     -- share of the damage left at the rim; full strength at the center

-- Not artillery: it doesn't shoot at vehicles or characters nearby.
local TURRET_TYPES = {"ammo-turret", "electric-turret", "fluid-turret", "turret"}

-- What on_entity_damaged has to let through (control.lua).
M.DAMAGE_FILTER = {{filter = "type", type = "character"}}
for _, name in ipairs(promethium_spider.NAMES) do
  M.DAMAGE_FILTER[#M.DAMAGE_FILTER + 1] = {filter = "name", name = name}
end

local function get_kit(entity)
  storage.battle_kits = storage.battle_kits or {}
  local kits, id, tick = storage.battle_kits, entity.unit_number, game.tick
  local kit = kits[id]
  -- The game can replace a character with a new object under the same unit number (seen in a
  -- real save; a plain teleport does not). The stored one is then dead, and the shockwave
  -- never came (2026-12-29).
  if kit then kit.entity = entity end
  if kit and tick < kit.refresh then return kit end
  if not kit then
    for old_id, old in pairs(kits) do
      if not old.entity.valid then kits[old_id] = nil end
    end
    kit = {entity = entity, mirror_ready = 0, charge = 0, wave_ready = 0}
    kits[id] = kit
  end
  kit.refresh = tick + KIT_REFRESH
  kit.plating, kit.mirror, kit.reservoir, kit.core = nil, nil, nil, promethium_core.lent_level(entity)
  local grid = entity.grid
  if grid then
    for _, eq in pairs(grid.equipment) do
      local name = eq.name
      if PLATING[name] then kit.plating = eq
      elseif name == MIRROR then kit.mirror = eq
      elseif name == RESERVOIR then kit.reservoir = eq.quality.level
      elseif name == promethium_core.EQUIP then kit.core = math.max(kit.core or 0, eq.quality.level) end
    end
  end
  return kit
end

-- ─── Regenerative Plating on vehicles ────────────────────────────────────────

-- Entity name -> its resistances; reading them builds a new table each time.
local resistances = {}

-- The engine's resistance formula: the flat part first (damage below it is squashed
-- towards 0 instead of cancelled), then the percentage.
local function resisted(entity, damage, damage_type)
  local all = resistances[entity.name]
  if not all then
    all = entity.prototype.resistances or {}
    resistances[entity.name] = all
  end
  local r = all[damage_type]
  if not r then return damage end
  local flat, left = r.decrease or 0, damage
  if flat > 0 then
    left = damage - flat
    if left < 1 then left = 1 / (flat - damage + 2) end
  end
  return left * (1 - (r.percent or 0))
end

local function refund_plating(plating, event)
  if not plating.valid then return end
  local damage = event.original_damage_amount
  local back = damage - resisted(event.entity, damage, event.damage_type.name)
  if back > 0 then plating.shield = math.min(plating.max_shield, plating.shield + back) end
end

-- ─── Phase Mirror ────────────────────────────────────────────────────────────

local function puff(surface, position)
  surface.create_entity({name = "medium-explosion", position = position})
end

-- A ring of puffs racing outward (prototypes/battle_effects.lua). Only shows.
local function ring(entity, name, radius, ticks)
  local surface, p, count = entity.surface, entity.position, radius * 4
  for i = 1, count do
    local angle = i * 2 * math.pi / count
    surface.create_entity({name = name, position = p, force = entity.force, speed = radius / ticks,
      target = {x = p.x + math.cos(angle), y = p.y + math.sin(angle)}})
  end
end

-- The characters in a vehicle.
local function riders_of(entity)
  local riders = {}
  if entity.type == "character" then return riders end
  for _, rider in pairs({entity.get_driver() or nil, entity.get_passenger() or nil}) do
    local character = rider.object_name == "LuaPlayer" and rider.character or rider
    if character and character.valid and character.object_name == "LuaEntity" then
      riders[#riders + 1] = character
    end
  end
  return riders
end

-- Point the turrets around `entity` at the images, spread evenly. `all`: every turret,
-- otherwise only the ones aiming at the host again.
local function distract_turrets(entity, images, all)
  local live, surface = {}, entity.surface
  for _, image in ipairs(images) do
    -- The host may have warped to another surface since.
    if image.valid and image.surface == surface then live[#live + 1] = image end
  end
  if #live == 0 then return end
  local n = 0
  for _, turret in pairs(surface.find_entities_filtered({
    position = entity.position, radius = RETARGET_RADIUS, type = TURRET_TYPES, force = "enemy",
  })) do
    if all or turret.shooting_target == entity then
      n = n + 1
      turret.shooting_target = live[n % #live + 1]
    end
  end
end

local function spawn_images(entity, count)
  local images = {}
  local is_character = entity.type == "character"
  local name = is_character and IMAGE_CHARACTER or IMAGE_SPIDER
  if not prototypes.entity[name] then return images end
  local surface, p = entity.surface, entity.position
  local start = math.random() * 2 * math.pi
  for i = 1, count do
    local angle = start + i * 2 * math.pi / count
    local dx, dy = math.sin(angle), -math.cos(angle)
    local target = {x = p.x + dx * 5, y = p.y + dy * 5}
    local position = surface.find_non_colliding_position(name, target, 5, 0.5) or target
    local image = surface.create_entity({name = name, position = position, force = entity.force})
    if image then
      image.operable = false
      if entity.color then image.color = entity.color end
      if is_character then
        image.walking_state = {walking = true, direction = math.floor(angle / (2 * math.pi) * 16 + 0.5) % 16}
      else
        image.autopilot_destination = {x = p.x + dx * 25, y = p.y + dy * 25}
      end
      puff(surface, position)
      images[#images + 1] = image
    end
  end
  return images
end

-- The mirror is re-read at most once a second, so it may be gone by now.
local function mirror_charged(mirror)
  return mirror.valid and mirror.energy >= mirror.max_energy * 0.999
end

-- Does the grid hold a Promethium Core that boosts equipment of this quality level?
local function core_boosts(kit, level)
  return kit.core ~= nil and kit.core >= level
end

local function trigger_mirror(entity, kit)
  local level, tick = kit.mirror.quality.level, game.tick
  local ticks = core_boosts(kit, level) and phase_ticks(level) or 0
  kit.mirror.energy = 0
  kit.mirror_ready = tick + ticks + mirror_cooldown(level)
  local riders = {}
  if ticks > 0 then
    riders = riders_of(entity)
    entity.destructible = false
    for _, rider in ipairs(riders) do rider.destructible = false end
    ring(entity, "phase-mirror-burst", BURST_RADIUS, BURST_TICKS)
  end
  local images = spawn_images(entity, image_count(level))
  distract_turrets(entity, images, true)
  storage.battle_phases = storage.battle_phases or {}
  storage.battle_phases[entity.unit_number] = {entity = entity, riders = riders,
    phase_end = ticks > 0 and tick + ticks or nil, images = images, images_end = tick + IMAGE_TICKS,
    -- Never untouchable: only the images keep the turrets off, so re-aim at every step.
    retarget = ticks == 0 and tick + 10 or nil, retarget_every = ticks == 0 and 10 or 60,
    shot_damage = image_damage(level) * (1 + IMAGE_RESEARCH * entity.force.get_ammo_damage_modifier("laser"))}
end

local function fire_images(phase, tick)
  local step = math.floor(tick / 10)
  for i, image in ipairs(phase.images) do
    if (step + i) % IMAGE_SHOT_STEPS == 0 and image.valid then
      local surface, force = image.surface, image.force
      local target = surface.find_nearest_enemy({position = image.position, max_distance = IMAGE_RANGE, force = force})
      if target then
        surface.create_entity({
          name = "mirror-image-beam", position = image.position, force = force, source = image, target = target,
          duration = BEAM_TICKS, source_offset = {0, image.type == "character" and -1.3 or -3},
        })
        target.damage(phase.shot_damage, force, "electric", image, image)
      end
    end
  end
end

local function end_phase(phase)
  phase.phase_end = nil
  if phase.entity.valid then
    phase.entity.destructible = true
    ring(phase.entity, "phase-mirror-burst", BURST_RADIUS, BURST_TICKS)
  end
  for _, rider in ipairs(phase.riders) do
    if rider.valid then rider.destructible = true end
  end
end

-- ─── Kinetic Reservoir ───────────────────────────────────────────────────────

local function shockwave(kit)
  local entity = kit.entity
  if not (entity.valid and kit.reservoir) then return end
  local surface, p, force = entity.surface, entity.position, entity.force
  local radius, damage = wave_radius(kit.reservoir), wave_damage(kit.reservoir)
  if core_boosts(kit, kit.reservoir) then
    damage = damage * (1 + force.get_turret_attack_modifier("gun-turret"))
  end
  ring(entity, "kinetic-shockwave-" .. radius, radius, WAVE_TICKS)
  surface.play_sound({path = "kinetic-shockwave", position = p})
  for _, target in pairs(surface.find_entities_filtered({
    position = p, radius = radius, force = "enemy", is_military_target = true,
  })) do
    if target.valid and target.health then
      local q = target.position
      local reach = math.min(1, math.sqrt((q.x - p.x) ^ 2 + (q.y - p.y) ^ 2) / radius)
      target.damage(damage * (1 - (1 - WAVE_RIM) * reach), force, "physical", entity, entity)
    end
    if not entity.valid then return end
  end
end

-- ─── Events ──────────────────────────────────────────────────────────────────

-- A character or one of our spiders was hit. Returns true if the Phase Mirror undid the hit.
function M.on_damaged(event)
  local entity = event.entity
  if entity.name == IMAGE_CHARACTER then return false end
  local kit = get_kit(entity)
  local tick, through = game.tick, event.final_damage_amount

  -- Held by the shields entirely. (A hit that breaks through isn't refunded.)
  if kit.plating and through <= 0 and entity.type ~= "character" then
    refund_plating(kit.plating, event)
  end

  if kit.reservoir and event.force and event.force.is_enemy(entity.force) then
    kit.charge = math.min(CAPACITY, kit.charge + event.original_damage_amount)
    if kit.charge >= CAPACITY and tick >= kit.wave_ready then
      kit.charge, kit.wave_ready = 0, tick + WAVE_INTERVAL
      storage.battle_waves = storage.battle_waves or {}
      storage.battle_waves[entity.unit_number] = kit
    end
  end

  if kit.mirror and through > 0 and tick >= kit.mirror_ready
     and event.final_health < entity.max_health * MIRROR_HEALTH
     and mirror_charged(kit.mirror) then
    if event.final_health <= 0 then entity.health = math.max(1, through) end  -- stops the death
    trigger_mirror(entity, kit)
    return true
  end
  return false
end

function M.on_tick_10()
  local waves = storage.battle_waves
  if waves and next(waves) then
    storage.battle_waves = {}
    for _, kit in pairs(waves) do shockwave(kit) end
  end

  local phases = storage.battle_phases
  if not (phases and next(phases)) then return end
  local tick = game.tick
  for id, phase in pairs(phases) do
    local entity = phase.entity
    if phase.phase_end and tick >= phase.phase_end then
      end_phase(phase)
      phase.retarget = tick
    end
    if tick >= phase.images_end or not entity.valid then
      if phase.phase_end then end_phase(phase) end
      for _, image in ipairs(phase.images) do
        if image.valid then
          puff(image.surface, image.position)
          image.destroy()
        end
      end
      phases[id] = nil
    else
      if phase.retarget and tick >= phase.retarget then
        -- Turrets drift back to the host: send them after the images again.
        phase.retarget = tick + phase.retarget_every
        distract_turrets(entity, phase.images, false)
      end
      fire_images(phase, tick)
    end
  end
end

return M
