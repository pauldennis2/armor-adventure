-- Personal beacon (and, with Tenebris Prime, the personal biobeacon): a hidden beacon
-- entity that follows the player and holds the modules, standing in for the equipment.
--
-- The hidden beacon only exists while it holds modules. An empty beacon would still count
-- toward the beacon profile of every machine in range, cutting real beacons' effect for
-- nothing. So it is created when the player opens it from the grid, and removed again
-- when its GUI closes empty (or on any sync while it's empty and not open).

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

local function is_empty(beacon)
  local inv = beacon.get_module_inventory()
  return not inv or inv.is_empty()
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

-- Brings the hidden beacon in line with the worn equipment: rebuilds, moves or removes it
-- as needed. Never creates one: that happens on demand when the player opens it.
function M.sync(player)
  if not player or not player.valid then return end
  local expected   = player.character and expected_beacon_entity(player)
  local beacon     = storage.personal_beacons[player.index]
  if not (beacon and beacon.valid) then
    storage.personal_beacons[player.index] = nil
    return
  end
  if not expected or beacon.name ~= expected then
    -- Equipment gone, or another kind or quality than the one standing: remove it
    -- (modules go to the player). The player reopens it to set up the new one.
    destroy_personal_beacon(player)
  elseif is_empty(beacon) and player.opened ~= beacon then
    destroy_personal_beacon(player)
  elseif beacon.surface ~= player.physical_surface then
    move_personal_beacon_to_player(player)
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

-- Right-clicking the personal beacon in the armor grid opens the hidden beacon's GUI,
-- creating the beacon first if it doesn't exist (it only lives while it has modules).
function M.on_open_input(event)
  local sp = event.selected_prototype
  if not (sp and sp.base_type == "equipment" and KINDS[sp.name]) then return end
  local player = game.get_player(event.player_index)
  if not (player and player.character) then return end
  M.sync(player)
  local beacon = storage.personal_beacons[player.index]
  if not (beacon and beacon.valid) then
    create_personal_beacon(player)
    beacon = storage.personal_beacons[player.index]
  end
  if beacon and beacon.valid then
    player.opened = beacon
  end
end

-- Closing the beacon's GUI with no modules in it removes the beacon.
function M.on_gui_closed(player, entity)
  local beacon = storage.personal_beacons[player.index]
  if beacon and beacon.valid and beacon == entity and is_empty(beacon) then
    destroy_personal_beacon(player)
  end
end

return M
