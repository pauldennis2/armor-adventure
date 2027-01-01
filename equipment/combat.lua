-- Combat equipment: regenerative plating's hit effect, the Dimensional Safety Hatch, and
-- the personal combat roboports.

local armor           = require("lib.armor")
local pocket          = require("equipment.pocket_dimension")
local promethium_core = require("equipment.promethium_core")
local promethium_spider = require("equipment.promethium_spider")

local M = {}

-- Regenerative Plating Hit Effect --

local REGEN_HIT_THRESHOLD = 100

-- Dimensional Safety Hatch --
-- A lethal hit on a character with a Dimensional Safety Hatch in its grid is undone: the
-- character keeps the health it had before the hit, sheds its stickers (fire, acid, slows),
-- is pulled into its pocket dimension and is invulnerable for HATCH_INVULN_TICKS. The
-- hatch is replaced in its slot by a Collapsed Safety Hatch. It only works when the player
-- could enter the pocket dimension right now (researched, generator worn, not already
-- inside); otherwise the hit kills as usual. Setting health above 0 inside
-- on_entity_damaged stops the death. Deaths that skip damage (script die(), surface
-- deletion) can't be caught.

local HATCH_EQUIP          = "dimensional-safety-hatch-equipment"
local COLLAPSED_HATCH_EQUIP = "collapsed-safety-hatch-equipment"
local HATCH_INVULN_TICKS   = 30  -- 0.5 s (checked every 10 ticks)

local function try_hatch_save(event)
  local character = event.entity
  local player    = character.player
  if not player then return false end
  local grid = character.grid
  if not grid then return false end
  local hatch  -- scan instead of grid.find: a bare name may only match normal quality
  for _, eq in pairs(grid.equipment) do
    if eq.name == HATCH_EQUIP then hatch = eq break end
  end
  if not hatch then return false end
  if not pocket.can_emergency_enter(player) then return false end

  if not pocket.emergency_enter(player) then return false end
  character.health = math.max(1, event.final_health + event.final_damage_amount)
  for _, sticker in pairs(character.stickers or {}) do
    if sticker.valid then sticker.destroy() end
  end

  local position = hatch.position
  local quality  = hatch.quality.name
  grid.take({equipment = hatch})
  grid.put({name = COLLAPSED_HATCH_EQUIP, position = position, quality = quality})

  character.destructible = false
  storage.hatch_invuln   = storage.hatch_invuln or {}
  storage.hatch_invuln[character.unit_number] = {
    character = character,
    expires   = game.tick + HATCH_INVULN_TICKS,
  }
  player.print({"armor-adventure.hatch-saved"})
  return true
end

-- Ends safety hatch invulnerability. Cheap no-op while nobody is invulnerable.
function M.on_tick_10()
  local invuln = storage.hatch_invuln
  if not invuln or not next(invuln) then return end
  local tick = game.tick
  for id, entry in pairs(invuln) do
    if not entry.character.valid then
      invuln[id] = nil
    elseif tick >= entry.expires then
      entry.character.destructible = true
      invuln[id] = nil
    end
  end
end

-- Registered with a character-type filter.
function M.on_entity_damaged(event)
  if event.final_health <= 0 and try_hatch_save(event) then return end
  if event.final_damage_amount < REGEN_HIT_THRESHOLD then return end
  local player = event.entity.player
  if not player then return end
  if not armor.is_wearing_mk2(player) then return end
  if not (armor.find_equipment(player, "regenerative-plating")
          or armor.find_equipment(player, "regenerative-plating-intensified")) then return end
  local pos     = event.entity.position
  local surface = event.entity.surface
  for _ = 1, 4 do
    surface.create_entity({
      name     = "explosion",
      position = {
        x = pos.x + (math.random() * 3 - 1.5),
        y = pos.y + (math.random() * 3 - 1.5),
      },
    })
  end
end

-- Personal Combat Roboport --

local COMBAT_ROBOPORT_TECH    = "operation-data-tap"
local ROBOPORT_COOLDOWN_TICKS = 1800  -- 30s after a spawn
local ROBOPORT_RETRY_TICKS    = 60    -- 1s after a check that found nothing

-- Maps equipment name to the bot entity it spawns
local COMBAT_ROBOPORT_BOTS = {
  ["personal-combat-roboport"]            = "defender",
  ["personal-combat-roboport-distractor"] = "distractor",
  ["personal-combat-roboport-destroyer"]  = "destroyer",
}

local ROBOPORT_STATS = {
  normal    = {count = 2, range = 20, duration = 20 * 60},
  uncommon  = {count = 3, range = 26, duration = 26 * 60},
  rare      = {count = 4, range = 32, duration = 32 * 60},
  epic      = {count = 5, range = 38, duration = 38 * 60},
  legendary = {count = 7, range = 50, duration = 50 * 60},
}

-- A worn Promethium Core deploys 50% more drones, rounded up (legendary: 7 -> 11).
local CORE_DRONE_FACTOR = 1.5

-- owner: the entity the drones follow (the character, or the Promethium Spidertron).
local function spawn_bots(host, owner, bot_name, quality_name, count)
  local stats = ROBOPORT_STATS[quality_name] or ROBOPORT_STATS.normal
  for _ = 1, count do
    local pos = {
      x = host.position.x + math.random(-2, 2),
      y = host.position.y + math.random(-2, 2),
    }
    local robot = host.surface.create_entity({
      name = bot_name, position = pos, force = host.force, quality = quality_name,
    })
    if robot and robot.valid then
      robot.time_to_live = stats.duration
      if owner and owner.valid then pcall(function() robot.combat_robot_owner = owner end) end
    end
  end
end

-- The nearest enemy worth deploying for, or nil. Asteroids are military targets of the enemy
-- force, so drones used to deploy on space platforms (2026-12-28). When the nearest target is
-- an asteroid, look for anything else hostile in range: that extra search only runs near
-- asteroids, at most once a second per roboport.
local function find_threat(host, range)
  local surface, position, force = host.surface, host.position, host.force
  local nearest = surface.find_nearest_enemy({position = position, max_distance = range, force = force})
  if not nearest or nearest.type ~= "asteroid" then return nearest end
  local enemies = {}
  for _, other in pairs(game.forces) do
    if force.is_enemy(other) then enemies[#enemies + 1] = other end
  end
  for _, e in pairs(surface.find_entities_filtered({
    position = position, radius = range, force = enemies, is_military_target = true,
  })) do
    if e.type ~= "asteroid" and e.destructible then return e end
  end
  return nil
end

-- One grid's combat roboports: deploy drones when an enemy is in range, then cool down.
-- next_check: equipment name -> tick of its next check. boosts(quality): Promethium Core.
local function run_roboports(grid, host, owner, next_check, boosts)
  local tick = game.tick
  for _, equipment in pairs(grid.equipment) do
    local bot_name = COMBAT_ROBOPORT_BOTS[equipment.name]
    if bot_name and tick >= (next_check[equipment.name] or 0) then
      local quality_name  = equipment.quality.name
      local stats         = ROBOPORT_STATS[quality_name] or ROBOPORT_STATS.normal
      local nearest_enemy = find_threat(host, stats.range)
      if nearest_enemy then
        -- Diagnostic for drones deploying with no visible enemy (2026-12-26): names the target
        -- in factorio-current.log. At most one line per roboport per 30 s.
        local e = nearest_enemy
        log(string.format("[combat-roboport] %s deployed for %s: target %s (%s), force %s, at %.0f,%.0f on %s",
          equipment.name, host.name, e.name, e.type, e.force.name, e.position.x, e.position.y, e.surface.name))
        local count = stats.count
        if boosts and boosts(equipment.quality) then count = math.ceil(count * CORE_DRONE_FACTOR) end
        spawn_bots(host, owner, bot_name, quality_name, count)
        next_check[equipment.name] = tick + ROBOPORT_COOLDOWN_TICKS
      else
        next_check[equipment.name] = tick + ROBOPORT_RETRY_TICKS
      end
    end
  end
end

-- Poll frequently so the roboport reacts quickly; cooldown is tracked in storage.
-- Spiders: one pass over the (tiny) Promethium Spidertron registry. Their drones always
-- belong to the spider: a remote driver's character can be anywhere on the map.
function M.on_tick_30()
  for _, player in pairs(game.players) do
    local character = player.character
    if character and armor.has_tech(player, COMBAT_ROBOPORT_TECH) then
      local grid       = armor.worn_grid(player)
      local next_check = storage.roboport_cooldowns[player.index]
      if grid and next_check then
        run_roboports(grid, character, character, next_check, function(quality)
          return promethium_core.boosts(player, quality)
        end)
      end
    end
  end

  for _, spider in ipairs(promethium_spider.all()) do
    local tech = spider.force.technologies[COMBAT_ROBOPORT_TECH]
    if spider.grid and tech and tech.researched then
      storage.spider_roboport_cooldowns = storage.spider_roboport_cooldowns or {}
      local cooldowns  = storage.spider_roboport_cooldowns
      local next_check = cooldowns[spider.unit_number] or {}
      cooldowns[spider.unit_number] = next_check
      run_roboports(spider.grid, spider, spider, next_check, function(quality)
        return promethium_core.driver_boosts(spider, quality)
      end)
    end
  end
end

return M
