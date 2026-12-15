-- Personal Radiative Heater (Cerys; prototypes: prototypes/cerys.lua): a hidden reactor
-- with a native heating radius follows the player, standing in for the equipment.
-- Mirrors the personal beacon's follow logic (equipment/personal_beacon.lua), minus the
-- modules. The reactor's quality suffix follows the equipment's quality, and an
-- "-intensified" variant (50% larger radius) is used while a Promethium Core is worn.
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

-- Name of the hidden reactor the worn equipment calls for, or nil.
local function expected_entity(player)
  if not player.character then return nil end
  local eq = armor.find_equipment(player, M.EQUIP)
  if not eq then return nil end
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

-- Follow the player within a surface, only once they are more than a tile away.
-- Recreated instead if the engine refuses to teleport it.
function M.follow(player)
  local heater = heaters()[player.index]
  if not (heater and heater.valid and heater.surface == player.physical_surface) then return end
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
