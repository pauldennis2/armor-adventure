-- Personal Radiative Heater (Cerys; prototypes: prototypes/cerys.lua): a hidden reactor
-- with a native heating radius follows the player, standing in for the equipment.
-- Mirrors the personal beacon's follow logic (equipment/personal_beacon.lua), minus the
-- modules. The reactor's quality suffix follows the equipment's quality, and an
-- "-intensified" variant (30% larger radius) is used while a Promethium Core is worn.
--
-- Right-clicking the equipment in the armor grid switches it off and on: off means no hidden
-- reactor. storage.personal_heater_off[player_index] = true while off; taking the equipment
-- out resets it to on.
--
-- Cost: one teleport when the player moves more than a tile from the reactor, from
-- on_player_changed_position; nothing on tick.

local armor          = require("lib.armor")
local promethium_core = require("equipment.promethium_core")

local M = {}

M.EQUIP = "personal-radiative-heater-equipment"
local ENTITY_PREFIX = "personal-radiative-heater-"
local TEMPERATURE   = 40  -- the reactor's max; it heats from creation instead of warming up

local function heaters()
  storage.personal_heaters = storage.personal_heaters or {}
  return storage.personal_heaters
end

local function off_list()
  storage.personal_heater_off = storage.personal_heater_off or {}
  return storage.personal_heater_off
end

-- Name of the hidden reactor the worn equipment calls for, or nil (none, or switched off).
local function expected_entity(player)
  local eq = armor.find_equipment(player, M.EQUIP)
  if not eq then
    off_list()[player.index] = nil
    return nil
  end
  if off_list()[player.index] then return nil end
  local name = ENTITY_PREFIX .. eq.quality.name
  if promethium_core.boosts(player, eq.quality) then name = name .. "-intensified" end
  return prototypes.entity[name] and name or nil
end

local function destroy(player)
  local list = heaters()
  local heater = list[player.index]
  list[player.index] = nil
  if heater and heater.valid then heater.destroy() end
end

local function create(player, name)
  local pos = player.physical_position
  local heater = player.physical_surface.create_entity({
    name     = name,
    position = pos,
    force    = player.force,
    create_build_effect_smoke = false,
  })
  if heater then
    heater.destructible = false
    heater.minable_flag = false
    heater.temperature  = TEMPERATURE
  end
  heaters()[player.index] = heater
end

-- Brings the hidden reactor in line with the worn equipment: creates, rebuilds, moves or
-- removes it. Not into the pocket dimension: there it waits on the surface the player left.
function M.sync(player)
  if not (player and player.valid) then return end
  -- No character (riding a cargo pod, for one) says nothing about the armor: leave the heater
  -- where it is. Reading it as "unequipped" removed it for good (2026-12-29; the personal
  -- beacon had the same bug). M.follow brings it over once the character is back.
  if not player.character then return end
  local expected = expected_entity(player)
  local heater   = heaters()[player.index]
  local valid    = heater and heater.valid
  if not expected then
    if heater then destroy(player) end
    return
  end
  if player.physical_surface.name:find("^pocket%-dimension%-") then return end
  if valid and heater.name == expected and heater.surface == player.physical_surface then return end
  destroy(player)
  create(player, expected)
end

-- Right-click on the heater in the armor grid (the input is shared with the personal beacon).
function M.on_toggle_input(event)
  local sp = event.selected_prototype
  if not (sp and sp.base_type == "equipment" and sp.name == M.EQUIP) then return end
  local player = game.get_player(event.player_index)
  if not (player and player.character and armor.find_equipment(player, M.EQUIP)) then return end
  local off = not off_list()[player.index]
  off_list()[player.index] = off or nil
  M.sync(player)
  player.create_local_flying_text({
    text = {off and "armor-adventure.heater-off" or "armor-adventure.heater-on"}, create_at_cursor = true,
  })
end

-- Follow the player within a surface, only once they are more than a tile away.
-- Recreated instead if the engine refuses to teleport it. Left on another surface by a cargo
-- pod ride: M.sync rebuilds it here (but not in the pocket dimension, where it stays behind).
function M.follow(player)
  local heater = heaters()[player.index]
  if not (heater and heater.valid) then return end
  if heater.surface ~= player.physical_surface then
    M.sync(player)
    return
  end
  local pp = player.physical_position
  local hp = heater.position
  if (pp.x - hp.x)^2 + (pp.y - hp.y)^2 > 1 then
    if not heater.teleport(pp) then
      local name = heater.name
      destroy(player)
      create(player, name)
    end
  end
end

return M
