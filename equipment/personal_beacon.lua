-- Personal beacon (and, with Tenebris Prime, the personal biobeacon): a hidden beacon
-- entity that follows the player and holds the modules, standing in for the equipment.

local armor = require("lib.armor")

local M = {}

-- Personal beacon kinds: equipment name -> hidden beacon entity name (normal quality;
-- other qualities add a suffix, see BEACON_QUALITY_SUFFIX).
local KINDS = {
  ["personal-beacon-equipment"]    = "personal-beacon",
  ["personal-biobeacon-equipment"] = "personal-biobeacon",  -- Tenebris Prime only
}

local BEACON_QUALITY_SUFFIX = {
  normal    = "",
  uncommon  = "-uncommon",
  rare      = "-rare",
  epic      = "-epic",
  legendary = "-legendary",
}

function M.is_beacon_equipment(eq_name)
  return KINDS[eq_name] ~= nil
end

-- The personal beacon equipment (either kind) in the worn armor, or nil.
local function find_personal_beacon_equip(player)
  local grid = armor.worn_grid(player)
  if not grid then return nil end
  for _, eq in pairs(grid.equipment) do
    if KINDS[eq.name] then return eq end
  end
  return nil
end

-- Name of the hidden beacon entity the worn equipment calls for, or nil if none is worn.
local function expected_beacon_entity(player)
  local eq = find_personal_beacon_equip(player)
  if not eq then return nil end
  return KINDS[eq.name] .. (BEACON_QUALITY_SUFFIX[eq.quality.name] or "")
end

local function destroy_personal_beacon(player)
  local beacon = storage.personal_beacons[player.index]
  storage.personal_beacons[player.index] = nil
  if not beacon or not beacon.valid then return end
  local inv = beacon.get_module_inventory()
  if inv then
    for i = 1, #inv do
      local stack = inv[i]
      if stack.valid_for_read then
        player.insert({name = stack.name, count = stack.count, quality = stack.quality.name})
      end
    end
  end
  beacon.destroy()
end

local function create_personal_beacon(player)
  local entity_name = expected_beacon_entity(player)
  if not entity_name then return end
  local pos         = player.physical_position
  local beacon = player.physical_surface.create_entity({
    name     = entity_name,
    position = {x = pos.x, y = pos.y - 1},
    force    = player.force,
  })
  if beacon then beacon.destructible = false end
  storage.personal_beacons[player.index] = beacon
end

-- The beacon only follows the player within a surface, so after a surface change it is
-- rebuilt on the new one, modules included. Not into the pocket dimension, though: there
-- it waits on the surface the player left.
local function move_personal_beacon_to_player(player)
  if player.physical_surface.name:find("^pocket%-dimension%-") then return end
  local old = storage.personal_beacons[player.index]
  create_personal_beacon(player)
  local new = storage.personal_beacons[player.index]
  local from = old.get_module_inventory()
  local to   = new and new.valid and new.get_module_inventory()
  if from then
    for i = 1, #from do
      local stack = from[i]
      if stack.valid_for_read then
        local moved = to and to.insert(stack) or 0
        if moved < stack.count then
          player.insert({name = stack.name, count = stack.count - moved, quality = stack.quality.name})
        end
      end
    end
  end
  old.destroy()
end

-- Brings the hidden beacon in line with the worn equipment: creates, rebuilds, moves or
-- removes it as needed.
function M.sync(player)
  if not player or not player.valid then return end
  local expected   = player.character and expected_beacon_entity(player)
  local has_eq     = expected ~= nil
  local beacon     = storage.personal_beacons[player.index]
  local has_beacon = beacon and beacon.valid
  if has_eq and has_beacon then
    -- Another kind or quality than the one standing: rebuild (modules go to the player).
    if beacon.name ~= expected then
      destroy_personal_beacon(player)
      create_personal_beacon(player)
    elseif beacon.surface ~= player.physical_surface then
      move_personal_beacon_to_player(player)
    end
  elseif has_eq and not has_beacon then
    create_personal_beacon(player)
  elseif not has_eq and has_beacon then
    destroy_personal_beacon(player)
  end
end

-- Teleport the beacon to follow the player. Only teleports when the player moves more
-- than 1 tile from the beacon's target position, to limit beacon recalculation.
-- Surface guard: don't chase the player into the pocket dimension.
function M.follow(player)
  local beacon = storage.personal_beacons[player.index]
  if beacon and beacon.valid and beacon.surface == player.physical_surface then
    local pp = player.physical_position
    local tx = pp.x
    local ty = pp.y - 1
    local bp = beacon.position
    if (tx - bp.x)^2 + (ty - bp.y)^2 > 1 then
      beacon.teleport({x = tx, y = ty})
    end
  end
end

-- Right-clicking the personal beacon in the armor grid opens the hidden beacon's GUI.
function M.on_open_input(event)
  local sp = event.selected_prototype
  if not (sp and sp.base_type == "equipment" and KINDS[sp.name]) then return end
  local player = game.get_player(event.player_index)
  local beacon = player and storage.personal_beacons[player.index]
  if beacon and beacon.valid then
    player.opened = beacon
  end
end

return M
