-- Personal Time Stopper: an activated ability that speeds the player up and slows
-- nearby enemies for a while, then goes on cooldown. Units and vehicles get a slowing
-- sticker; turrets, which stickers don't attach to, fire at a fraction of their speed
-- (see "Turrets" below). A Promethium Warpotron the player rides speeds up with them.

local armor = require("lib.armor")
local WARPOTRON = require("equipment.promethium_spider").WARPOTRON_NAME

local M = {}

local PTS_EQUIP       = "personal-time-stopper"
local PTS_SPEED_BONUS = 1.5   -- added to character_running_speed_modifier
local PTS_CRAFT_BONUS = 2.0   -- added to character_crafting_speed_modifier
local PTS_SLOW_RADIUS = {normal=3, uncommon=7, rare=11, epic=15, legendary=19}
local PTS_COOLDOWN    = 60 * 60  -- 60s cooldown after effect ends

local PTS_DURATION_BY_QUALITY = {
  normal    = 5 * 60,
  uncommon  = 8 * 60,
  rare      = 11 * 60,
  epic      = 14 * 60,
  legendary = 20 * 60,
}

-- ─── Turrets ─────────────────────────────────────────────────────────────────
-- A single turret's attack speed can't be changed, so slowed turrets are switched off and
-- on in pulses: each runs for 1 step of 10 ticks in every TURRET_SLOWDOWN steps, staggered
-- so they don't all fire at once. storage.time_stopper_turrets: player index -> list of
-- turrets, refreshed once a second with the slowed units and only while a time stop is
-- running. UPS: one filtered search a second and at most two writes per turret per
-- TURRET_SLOWDOWN steps; nothing otherwise.

local TURRET_SLOWDOWN = 5
local TURRET_TYPES = {"ammo-turret", "electric-turret", "fluid-turret", "artillery-turret", "turret"}

function M.release_turrets(player_index)
  local slowed = storage.time_stopper_turrets
  if not (slowed and slowed[player_index]) then return end
  for _, turret in pairs(slowed[player_index]) do
    if turret.valid then turret.disabled_by_script = false end
  end
  slowed[player_index] = nil
end

function M.slow_turrets(player_index, surface, position, radius)
  storage.time_stopper_turrets = storage.time_stopper_turrets or {}
  local ours = {}
  for _, turret in pairs(storage.time_stopper_turrets[player_index] or {}) do
    if turret.valid then ours[turret.unit_number] = turret end
  end
  local list = {}
  for _, turret in pairs(surface.find_entities_filtered({
    position = position, radius = radius, force = "enemy", type = TURRET_TYPES,
  })) do
    -- One that another script switched off isn't ours to switch on again.
    if ours[turret.unit_number] or not turret.disabled_by_script then
      list[#list + 1] = turret
      ours[turret.unit_number] = nil
    end
  end
  for _, turret in pairs(ours) do turret.disabled_by_script = false end  -- out of range now
  storage.time_stopper_turrets[player_index] = list
end

-- The pulse. From control.lua's 10-tick handler: one next() check while no time stop runs.
function M.on_tick_10()
  local slowed = storage.time_stopper_turrets
  if not (slowed and next(slowed)) then return end
  local step = math.floor(game.tick / 10)
  for _, list in pairs(slowed) do
    for i, turret in ipairs(list) do
      if turret.valid then
        local off = (step + i) % TURRET_SLOWDOWN ~= 0
        if turret.disabled_by_script ~= off then turret.disabled_by_script = off end
      end
    end
  end
end

local function apply_slow(player, radius)
  M.slow_turrets(player.index, player.surface, player.position, radius)
  local enemies = player.surface.find_entities_filtered({
    position = player.position,
    radius   = radius,
    force    = "enemy",
    type     = "unit",
  })
  for _, enemy in pairs(enemies) do
    if enemy.valid then
      player.surface.create_entity({
        name     = "time-stopper-slow",
        position = enemy.position,
        target   = enemy,
      })
    end
  end
end

-- A spider vehicle's speed can't be set from script, but a sticker's vehicle modifier works on
-- it (headless test, 2026-12-31). Renewing one restarts its timer; they don't add up.
-- physical_vehicle: also the one they sit in while looking at the map.
local function boost_warpotron(player)
  local vehicle = player.physical_vehicle
  if vehicle and vehicle.valid and vehicle.name == WARPOTRON then
    vehicle.surface.create_entity({
      name     = "time-stopper-vehicle-boost",
      position = vehicle.position,
      target   = vehicle,
      force    = vehicle.force,
    })
  end
end

local function draw_aura(player, radius)
  if not (player.character and player.character.valid) then return nil end
  return rendering.draw_circle({
    color   = {r = 0.1, g = 0.7, b = 1.0, a = 0.6},
    radius  = radius,
    width   = 3,
    filled  = false,
    target  = player.character,
    surface = player.surface,
    players = {player},
  })
end

local function destroy_aura(player)
  local render = storage.time_stopper_render and storage.time_stopper_render[player.index]
  if render and render.valid then render.destroy() end
  storage.time_stopper_render[player.index] = nil
end

local function deactivate(player)
  if not storage.time_stopper_active[player.index] then return end
  storage.time_stopper_active[player.index] = nil
  M.release_turrets(player.index)
  destroy_aura(player)
  if player.character and player.character.valid then
    player.character.character_running_speed_modifier =
      math.max(-1, player.character.character_running_speed_modifier - PTS_SPEED_BONUS)
    player.character.character_crafting_speed_modifier =
      math.max(-1, player.character.character_crafting_speed_modifier - PTS_CRAFT_BONUS)
  end
  player.set_shortcut_toggled("time-stopper-activate", false)
end

function M.activate(player)
  if not player.character then return end
  if not armor.has_tech(player, "personal-time-stopper") then
    player.print({"armor-adventure.time-stopper-locked"})
    return
  end
  local eq = armor.find_equipment(player, PTS_EQUIP)
          or armor.find_equipment(player, PTS_EQUIP .. "-intensified")  -- Promethium Core copy
  if not eq then
    player.print({"armor-adventure.time-stopper-no-equipment"})
    return
  end
  local tick = game.tick
  local cooldown_until = storage.time_stopper_cooldown[player.index]
  if cooldown_until and tick < cooldown_until then
    local remaining = math.ceil((cooldown_until - tick) / 60)
    player.print({"armor-adventure.time-stopper-on-cooldown", remaining})
    return
  end
  if storage.time_stopper_active[player.index] then return end

  local quality  = eq.quality.name
  local duration = PTS_DURATION_BY_QUALITY[quality] or PTS_DURATION_BY_QUALITY.normal
  local radius   = PTS_SLOW_RADIUS[quality] or PTS_SLOW_RADIUS.normal
  storage.time_stopper_active[player.index]   = {expires = tick + duration, radius = radius}
  storage.time_stopper_cooldown[player.index] = tick + duration + PTS_COOLDOWN

  player.character.character_running_speed_modifier =
    player.character.character_running_speed_modifier + PTS_SPEED_BONUS
  player.character.character_crafting_speed_modifier =
    player.character.character_crafting_speed_modifier + PTS_CRAFT_BONUS

  -- Activation shockwave: ring of explosions expanding from the player
  for i = 1, 8 do
    local angle = (i - 1) * (math.pi * 2 / 8)
    player.surface.create_entity({
      name     = "medium-explosion",
      position = {
        x = player.position.x + math.cos(angle) * 6,
        y = player.position.y + math.sin(angle) * 6,
      },
    })
  end
  storage.time_stopper_render[player.index] = draw_aura(player, radius)

  apply_slow(player, radius)
  boost_warpotron(player)
  player.set_shortcut_toggled("time-stopper-activate", true)
end

-- Ends expired time stops; keeps slowing enemies around active ones.
function M.on_tick_60()
  local tick = game.tick
  for _, player in pairs(game.players) do
    local pts = storage.time_stopper_active[player.index]
    if pts then
      if tick >= pts.expires then
        deactivate(player)
      else
        if player.character and player.character.valid then apply_slow(player, pts.radius) end
        boost_warpotron(player)
      end
    end
  end
end

-- New character has clean modifiers; clear time stopper state without removal.
function M.on_respawned(player)
  storage.time_stopper_active[player.index] = nil
  M.release_turrets(player.index)
  -- The shortcut only exists with Panglia (prototypes/shortcuts.lua).
  if prototypes.shortcut["time-stopper-activate"] then
    player.set_shortcut_toggled("time-stopper-activate", false)
  end
  destroy_aura(player)
end

-- The aura is drawn on one surface: redraw it on the new one.
function M.on_player_changed_surface(player)
  local active = storage.time_stopper_active and storage.time_stopper_active[player.index]
  if not active then return end
  destroy_aura(player)
  storage.time_stopper_render[player.index] = draw_aura(player, active.radius)
end

-- LuaRenderObjects are not kept across a mod configuration change: wipe and recreate
-- them for any active time stoppers.
function M.redraw_all()
  storage.time_stopper_render = {}
  for _, player in pairs(game.players) do
    local active = storage.time_stopper_active[player.index]
    if active then
      storage.time_stopper_render[player.index] = draw_aura(player, active.radius)
    end
  end
end

return M
