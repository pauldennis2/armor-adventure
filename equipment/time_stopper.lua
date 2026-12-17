-- Personal Time Stopper: an activated ability that speeds the player up and slows
-- nearby enemies for a while, then goes on cooldown.

local armor = require("lib.armor")

local M = {}

local PTS_EQUIP       = "personal-time-stopper"
local PTS_SPEED_BONUS = 1.5   -- added to character_running_speed_modifier
local PTS_CRAFT_BONUS = 2.0   -- added to character_crafting_speed_modifier
local PTS_SLOW_RADIUS = {normal=3, uncommon=7, rare=11, epic=15, legendary=19}
local PTS_COOLDOWN    = 60 * 60  -- 60s cooldown after effect ends

local PTS_DURATION_BY_QUALITY = {
  normal    = 10 * 60,
  uncommon  = 12 * 60,
  rare      = 15 * 60,
  epic      = 20 * 60,
  legendary = 30 * 60,
}

local function apply_slow(player, radius)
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
      elseif player.character and player.character.valid then
        apply_slow(player, pts.radius)
      end
    end
  end
end

-- New character has clean modifiers; clear time stopper state without removal.
function M.on_respawned(player)
  storage.time_stopper_active[player.index] = nil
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
