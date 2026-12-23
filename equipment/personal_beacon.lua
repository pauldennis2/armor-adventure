-- Personal beacon (and, with Tenebris Prime, the personal biobeacon): a hidden beacon
-- entity that follows the player and holds the modules, standing in for the equipment.
--
-- The hidden beacon only exists while it does something. Any beacon in range, even an
-- empty or disabled one, counts toward the beacon profile of every machine nearby, cutting
-- real beacons' effect for nothing. So it is created when the player opens it from the
-- grid, and removed again when its GUI closes while it is inert (or on any sync while it
-- is inert and not open). Inert means empty, or switched off with the on/off switch shown
-- beside its GUI. A switched-off beacon's modules wait in a script inventory (the stash)
-- until it is opened again.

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

-- ─── On/off state and the stash ──────────────────────────────────────────────
-- storage.personal_beacon_off[player_index] = true while switched off.
-- storage.personal_beacon_stash[player_index] = {inventory = LuaInventory, name = the
-- hidden beacon entity the modules came from}, only while switched off and closed.

local function is_off(player)
  return storage.personal_beacon_off and storage.personal_beacon_off[player.index] or false
end

-- Hands `count` of a stack's item to the player. Whatever doesn't fit (full inventory, or
-- no character to hold it) is spilled at their feet: player.insert alone silently drops
-- the rest, which lost legendary modules (2026-12-23).
local function give(player, stack, count)
  local item = {name = stack.name, count = count or stack.count, quality = stack.quality.name}
  local inserted = player.character and player.insert(item) or 0
  if inserted >= item.count then return end
  item.count = item.count - inserted
  player.physical_surface.spill_item_stack({position = player.physical_position, stack = item,
                                            enable_looted = true, allow_belts = false})
end

local function give_back(player, inv)
  for i = 1, #inv do
    local stack = inv[i]
    if stack.valid_for_read then give(player, stack) end
  end
end

-- Returns the stashed modules to the player and drops the stash.
local function empty_stash(player)
  local stash = storage.personal_beacon_stash and storage.personal_beacon_stash[player.index]
  if not stash then return end
  storage.personal_beacon_stash[player.index] = nil
  if stash.inventory.valid then
    give_back(player, stash.inventory)
    stash.inventory.destroy()
  end
end

local function destroy_personal_beacon(player)
  local beacon = storage.personal_beacons[player.index]
  storage.personal_beacons[player.index] = nil
  if not beacon or not beacon.valid then return end
  local inv = beacon.get_module_inventory()
  if inv then give_back(player, inv) end
  beacon.destroy()
end

local function is_empty(beacon)
  local inv = beacon.get_module_inventory()
  return not inv or inv.is_empty()
end

-- Switched off and not open: move the modules to the stash and remove the beacon.
local function park(player)
  local beacon = storage.personal_beacons[player.index]
  storage.personal_beacons[player.index] = nil
  if not (beacon and beacon.valid) then return end
  local from = beacon.get_module_inventory()
  if from and not from.is_empty() then
    local inventory = game.create_inventory(#from)
    for i = 1, #from do
      if from[i].valid_for_read then inventory[i].transfer_stack(from[i]) end
    end
    storage.personal_beacon_stash = storage.personal_beacon_stash or {}
    storage.personal_beacon_stash[player.index] = {inventory = inventory, name = beacon.name}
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
  if not beacon then return end
  beacon.destructible       = false
  beacon.disabled_by_script = is_off(player)
  storage.personal_beacons[player.index] = beacon
  -- Stashed modules go back in (sync has already returned any from another kind/quality).
  local stash = storage.personal_beacon_stash and storage.personal_beacon_stash[player.index]
  if stash then
    storage.personal_beacon_stash[player.index] = nil
    local to = beacon.get_module_inventory()
    if stash.inventory.valid then
      for i = 1, #stash.inventory do
        local stack = stash.inventory[i]
        if stack.valid_for_read then
          local moved = to and to.insert(stack) or 0
          if moved < stack.count then give(player, stack, stack.count - moved) end
        end
      end
      stash.inventory.destroy()
    end
  end
end

-- The beacon only follows the player within a surface, so after a surface change it is
-- rebuilt on the new one, modules included. Not into the pocket dimension, though: there
-- it waits on the surface the player left.
local function move_personal_beacon_to_player(player)
  if player.physical_surface.name:find("^pocket%-dimension%-") then return end
  local old = storage.personal_beacons[player.index]
  storage.personal_beacons[player.index] = nil
  create_personal_beacon(player)
  local new = storage.personal_beacons[player.index]
  if not (new and new.valid) then
    -- Couldn't build it here: keep the old one (and its modules) where it is. Before,
    -- "new" was then still the old beacon, its modules were "moved" into themselves and
    -- destroyed with it.
    storage.personal_beacons[player.index] = old
    return
  end
  local from = old.get_module_inventory()
  local to   = new.get_module_inventory()
  if from then
    for i = 1, #from do
      local stack = from[i]
      if stack.valid_for_read then
        local moved = to and to.insert(stack) or 0
        if moved < stack.count then give(player, stack, stack.count - moved) end
      end
    end
  end
  old.destroy()
end

-- Brings the hidden beacon in line with the worn equipment: rebuilds, moves, parks or
-- removes it as needed. Never creates one: that happens on demand when the player opens it.
function M.sync(player)
  if not player or not player.valid then return end
  -- No character (riding a cargo pod, for one) says nothing about the armor: leave the
  -- beacon and stash as they are. Reading it as "unequipped" removed the beacon and handed
  -- its modules to a player with no inventory, so they vanished (2026-12-23; same bug as
  -- the fusion roboport's on 2026-12-19). M.follow catches up once the character is back.
  if not player.character then return end
  local expected = expected_beacon_entity(player)
  local stash    = storage.personal_beacon_stash and storage.personal_beacon_stash[player.index]
  if stash and stash.name ~= expected then
    -- Equipment gone, or another kind or quality: the stashed modules go to the player.
    empty_stash(player)
  end
  local beacon = storage.personal_beacons[player.index]
  if not (beacon and beacon.valid) then
    storage.personal_beacons[player.index] = nil
    return
  end
  if not expected or beacon.name ~= expected then
    -- Equipment gone, or another kind or quality than the one standing: remove it
    -- (modules go to the player). The player reopens it to set up the new one.
    destroy_personal_beacon(player)
  elseif player.opened ~= beacon and is_empty(beacon) then
    destroy_personal_beacon(player)
  elseif player.opened ~= beacon and is_off(player) then
    park(player)
  elseif beacon.surface ~= player.physical_surface then
    move_personal_beacon_to_player(player)
  end
end

-- Teleport the beacon to follow the player. Only teleports when the player moves more
-- than 1 tile from the beacon's target position, to limit beacon recalculation.
-- Surface guard: don't chase the player into the pocket dimension.
function M.follow(player)
  local beacon = storage.personal_beacons[player.index]
  if not (beacon and beacon.valid) then return end
  local surface = player.physical_surface
  if beacon.surface ~= surface then
    -- Left behind by a surface change while the player had no character (cargo pod):
    -- bring it over now. Not in the pocket dimension, where it waits on purpose (and this
    -- would run a sync on every step).
    if player.character and not surface.name:find("^pocket%-dimension%-") then M.sync(player) end
    return
  end
  local pp = player.physical_position
  local tx = pp.x
  local ty = pp.y - 1
  local bp = beacon.position
  if (tx - bp.x)^2 + (ty - bp.y)^2 > 1 then
    beacon.teleport({x = tx, y = ty})
  end
end

-- ─── GUI ─────────────────────────────────────────────────────────────────────
-- The switch sits in a small frame anchored to the vanilla beacon GUI, shown only for the
-- hidden beacon entities (the anchor's names list), so it can stay in place between uses.

local SWITCH_FRAME = "armor-adventure-personal-beacon-frame"
local SWITCH       = "armor-adventure-personal-beacon-switch"

local function hidden_beacon_names()
  local names = {}
  for _, kind in pairs(KINDS) do
    for _, suffix in pairs(BEACON_QUALITY_SUFFIX) do
      if prototypes.entity[kind .. suffix] then names[#names + 1] = kind .. suffix end
    end
  end
  return names
end

local function ensure_switch(player)
  local relative = player.gui.relative
  local frame = relative[SWITCH_FRAME]
  if not frame then
    frame = relative.add({
      type    = "frame",
      name    = SWITCH_FRAME,
      caption = {"armor-adventure.personal-beacon-power"},
      anchor  = {gui = defines.relative_gui_type.beacon_gui,
                 position = defines.relative_gui_position.right,
                 names = hidden_beacon_names()},
    })
    frame.add({
      type = "switch", name = SWITCH,
      left_label_caption  = {"armor-adventure.personal-beacon-off"},
      right_label_caption = {"armor-adventure.personal-beacon-on"},
    })
  end
  frame[SWITCH].switch_state = is_off(player) and "left" or "right"
end

function M.on_gui_switch_state_changed(event)
  local element = event.element
  if not (element and element.valid and element.name == SWITCH) then return end
  local player = game.get_player(event.player_index)
  if not player then return end
  storage.personal_beacon_off = storage.personal_beacon_off or {}
  storage.personal_beacon_off[player.index] = (element.switch_state == "left") or nil
  local beacon = storage.personal_beacons[player.index]
  if beacon and beacon.valid then beacon.disabled_by_script = is_off(player) end
end

-- Right-clicking the personal beacon in the armor grid opens the hidden beacon's GUI,
-- creating the beacon first if it doesn't exist (it only lives while it isn't inert).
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
    ensure_switch(player)
    player.opened = beacon
  end
end

-- Closing the beacon's GUI: removed if empty, parked if switched off.
function M.on_gui_closed(player, entity)
  local beacon = storage.personal_beacons[player.index]
  if not (beacon and beacon.valid and beacon == entity) then return end
  if is_empty(beacon) then
    destroy_personal_beacon(player)
  elseif is_off(player) then
    park(player)
  end
end

return M
