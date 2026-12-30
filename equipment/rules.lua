-- Rules for what may go into an armor grid: one per uniqueness group, the quality gate
-- (equipment no better than the armor), the AFS research gate, and the hint shown when
-- Promethium-only equipment is held over a grid that can't take it.

local armor = require("lib.armor")
local promethium_core = require("equipment.promethium_core")

local M = {}

local QUALITY_GATE_ENABLED = settings.startup["armor-adventure-quality-gate"].value
local HAS_RABBASCA = script.active_mods["planet-rabbasca"] ~= nil and require("features").rabbasca

local AFS_EQUIP                 = "armor-forging-station-equipment"
local PERSONAL_BEACON_EQUIP     = "personal-beacon-equipment"
local PERSONAL_WARP_PYLON_EQUIP = "personal-warp-pylon-equipment"

-- Maps equipment name to a uniqueness group. Only one item per group may be equipped.
local UNIQUE_EQUIPMENT = {
  ["regenerative-plating"]                = "regenerative-plating",
  ["personal-combat-roboport"]            = "combat-roboport",
  ["personal-combat-roboport-distractor"] = "combat-roboport",
  ["personal-combat-roboport-destroyer"]  = "combat-roboport",
  [PERSONAL_BEACON_EQUIP]                 = PERSONAL_BEACON_EQUIP,
  ["personal-biobeacon-equipment"]        = PERSONAL_BEACON_EQUIP,  -- Tenebris Prime only
  ["shadow-goggles-equipment"]            = "vision",               -- Tenebris Prime only
  ["night-vision-equipment"]              = "vision",
  ["night-vision-equipment-disabled"]     = "vision",  -- another mod's toggled-off night vision
  ["pocket-dimension-generator"]          = "pocket-dimension-generator",
  ["personal-tesla-turret"]               = "personal-tesla-turret",
  ["personal-time-stopper"]               = "personal-time-stopper",
  ["quantum-coil-equipment"]              = "quantum-coil",
  [AFS_EQUIP]                             = AFS_EQUIP,
  ["dimensional-safety-hatch-equipment"]  = "dimensional-safety-hatch",
  ["personal-fusion-roboport-equipment"]  = "personal-fusion-roboport",
  ["promethium-core-equipment"]           = "promethium-core",
  ["resistance-field-generator-equipment"] = "resistance-field-generator",
  ["matrix-laser-defense-equipment"]      = "matrix-laser-defense",
  ["shield-matrix-equipment"]             = "shield-matrix",
  ["phase-mirror-equipment"]              = "phase-mirror",
  ["kinetic-reservoir-equipment"]         = "kinetic-reservoir",
  ["point-laser-defense-equipment"]       = "point-laser-defense",
  ["personal-radiative-heater-equipment"] = "personal-radiative-heater",  -- Cerys only
  -- Promethium Core's swapped-in copies count as the equipment they replace.
  ["personal-tesla-turret-intensified"]              = "personal-tesla-turret",
  ["regenerative-plating-intensified"]               = "regenerative-plating",
  ["personal-fusion-roboport-equipment-intensified"] = "personal-fusion-roboport",
  ["personal-time-stopper-intensified"]              = "personal-time-stopper",
  ["pocket-dimension-generator-intensified"]         = "pocket-dimension-generator",
}
for name in pairs(require("lib.prismatic").INDEX) do  -- Planet Crucible only
  UNIQUE_EQUIPMENT[name] = "matrix-laser-defense"
end
if HAS_RABBASCA then
  UNIQUE_EQUIPMENT[PERSONAL_WARP_PYLON_EQUIP] = "personal-warp-pylon"
end

-- Display name used in the rejection message, keyed by group.
local UNIQUE_GROUP_LABEL = {
  ["regenerative-plating"]        = {"item-name.regenerative-plating"},
  ["combat-roboport"]             = {"armor-adventure.group-combat-roboport"},
  [PERSONAL_BEACON_EQUIP]         = {"armor-adventure.group-personal-beacon"},
  ["vision"]                      = {"armor-adventure.group-vision"},
  ["pocket-dimension-generator"]  = {"item-name.pocket-dimension-generator"},
  ["personal-tesla-turret"]       = {"item-name.personal-tesla-turret"},
  ["personal-time-stopper"]       = {"item-name.personal-time-stopper"},
  ["personal-warp-pylon"]         = {"item-name." .. PERSONAL_WARP_PYLON_EQUIP},
  ["quantum-coil"]                = {"item-name.quantum-coil"},
  [AFS_EQUIP]                     = {"item-name.armor-forging-station"},
  ["dimensional-safety-hatch"]    = {"item-name.dimensional-safety-hatch"},
  ["personal-fusion-roboport"]    = {"item-name.personal-fusion-roboport"},
  ["promethium-core"]             = {"item-name.promethium-core-equipment"},
  ["resistance-field-generator"]  = {"item-name.resistance-field-generator-equipment"},
  ["matrix-laser-defense"]        = {"armor-adventure.group-matrix-laser"},
  ["shield-matrix"]               = {"item-name.shield-matrix-equipment"},
  ["phase-mirror"]                = {"item-name.phase-mirror-equipment"},
  ["kinetic-reservoir"]           = {"item-name.kinetic-reservoir-equipment"},
  ["point-laser-defense"]         = {"item-name.point-laser-defense-equipment"},
  ["personal-radiative-heater"]   = {"item-name.personal-radiative-heater-equipment"},
}

-- Equipment that is only in a uniqueness group (to keep it out alongside ours), not ours:
-- the equipment quality gate doesn't apply to it.
local QUALITY_GATE_EXEMPT = {
  ["night-vision-equipment"]          = true,
  ["night-vision-equipment-disabled"] = true,
}
local function quality_gated(eq_name)
  return UNIQUE_EQUIPMENT[eq_name] ~= nil and not QUALITY_GATE_EXEMPT[eq_name]
end

-- Take the equipment back out of the grid and hand it to the player wearing it.
-- A grid nobody wears (a Promethium Spidertron's, armor in a chest or the main inventory)
-- gives it back to the entity holding the grid, or spills it there: never deleted.
local function reject(equipment, grid, player, message)
  local quality = equipment.quality
  local taken   = grid.take({equipment = equipment})
  if not taken then return end
  local stack = {name = taken.name, count = 1, quality = quality.name}
  if player then
    player.insert(stack)
    player.print(message)
    return
  end
  local owner = grid.entity_owner
  if not (owner and owner.valid) then return end
  if owner.insert(stack) == 0 then
    owner.surface.spill_item_stack({position = owner.position, stack = stack})
  end
  local to = owner.type == "character" and owner.player or owner.last_user
  if to and to.valid and to.connected then to.print(message) end
end

-- The Dimensional Safety Hatch only goes into a grid that holds a Pocket Dimension
-- Generator, and comes out again when the generator does.
local HATCH_EQUIP = "dimensional-safety-hatch-equipment"
local PDG_EQUIP   = "pocket-dimension-generator"

-- First equipment in the grid whose name, ignoring the Promethium Core's "-intensified"
-- copies, is `name`.
local function find_in_grid(grid, name)
  for _, eq in pairs(grid.equipment) do
    if promethium_core.base_name(eq.name) == name then return eq end
  end
  return nil
end

-- Equipment removed: taking out the generator takes the hatch out with it. The core
-- swapping the generator for its boosted copy (or back) is not a removal.
function M.check_removed(event)
  if promethium_core.swapping then return end
  local eq = event.equipment
  local name = promethium_core.base_name(type(eq) == "string" and eq or eq.name)
  local grid = event.grid
  if name ~= PDG_EQUIP or not (grid and grid.valid) or find_in_grid(grid, PDG_EQUIP) then return end
  local hatch = find_in_grid(grid, HATCH_EQUIP)
  if hatch then
    reject(hatch, grid, armor.find_player_for_grid(grid), {"armor-adventure.hatch-needs-generator"})
  end
end

-- Returns true if the inserted equipment broke a rule and was taken back out.
function M.check_inserted(event)
  local eq_name = event.equipment.name
  local grid    = event.grid or event.equipment.grid

  if eq_name == HATCH_EQUIP and not find_in_grid(grid, PDG_EQUIP) then
    reject(event.equipment, grid, armor.find_player_for_grid(grid), {"armor-adventure.hatch-needs-generator"})
    return true
  end

  -- Tech gate: the AFS requires packable-forge research before it can be equipped.
  if eq_name == AFS_EQUIP then
    local player = armor.find_player_for_grid(grid)
    local tech   = player and player.force.technologies["packable-forge"]
    if not (tech and tech.researched) then
      reject(event.equipment, grid, player, {"armor-adventure.acs-pack-locked"})
      return true
    end
  end

  -- Uniqueness group
  local group = UNIQUE_EQUIPMENT[eq_name]
  if group then
    local count = 0
    for _, eq in pairs(grid.equipment) do
      if UNIQUE_EQUIPMENT[eq.name] == group then count = count + 1 end
    end
    if count > 1 then
      reject(event.equipment, grid, armor.find_player_for_grid(grid),
        {"armor-adventure.unique-equipment-limit", UNIQUE_GROUP_LABEL[group]})
      return true
    end
  end

  -- Quality gate: our equipment's quality cannot exceed the armor's.
  if QUALITY_GATE_ENABLED and quality_gated(eq_name) then
    local player = armor.find_player_for_grid(grid)
    if player and player.character then
      local armor_inv = player.character.get_inventory(defines.inventory.character_armor)
      local armor_stack = armor_inv and armor_inv[1]
      if armor_stack and armor_stack.valid_for_read and event.equipment.quality.level > armor_stack.quality.level then
        reject(event.equipment, grid, player, {"armor-adventure.quality-gate-rejection", event.equipment.prototype.localised_name})
        return true
      end
    end
  end

  return false
end

-- Re-check every player's worn armor against the quality gate (e.g. after the setting or
-- the mod set changed).
function M.enforce_quality_gates_all_players()
  if not QUALITY_GATE_ENABLED then return end
  for _, player in pairs(game.players) do
    if not (player.character and player.character.valid) then goto continue end
    local armor_inv = player.character.get_inventory(defines.inventory.character_armor)
    if not armor_inv then goto continue end
    local armor_stack = armor_inv[1]
    if not (armor_stack and armor_stack.valid_for_read) then goto continue end
    local armor_level = armor_stack.quality.level
    local grid = armor_stack.grid
    if not grid then goto continue end
    local to_remove = {}
    for _, eq in pairs(grid.equipment) do
      if quality_gated(eq.name) and eq.quality.level > armor_level then
        to_remove[#to_remove + 1] = {quality = eq.quality.name, eq = eq}
      end
    end
    for _, entry in ipairs(to_remove) do
      if entry.eq.valid then
        -- The item it takes out as: swapped-in copies have no item of their own.
        local taken = grid.take({equipment = entry.eq})
        if taken then player.insert({name = taken.name, count = 1, quality = entry.quality}) end
      end
    end
    ::continue::
  end
end

-- Promethium-only equipment hint. Grids that don't accept the item's categories (e.g. the
-- regular mech armor) refuse this equipment at the engine level, and Factorio raises no
-- event for a refused placement. So instead: when a player picks up equipment that only
-- fits our grids while a grid that refuses it is on screen, print a (throttled) hint.
-- Our categories: armor-adventure-mk2 (Promethium Armor) and armor-adventure-spider
-- (the Promethium Spidertron's grid: our whitelisted pieces, plus every "armor" equipment
-- via data-final-fixes.lua; those also carry "armor", so they never count as ours-only).
local MK2_EQUIP_CATEGORY    = "armor-adventure-mk2"
local SPIDER_EQUIP_CATEGORY = "armor-adventure-spider"
local SPIDER_SHIPPED = require("features").promethium_spider  -- hidden: don't mention it
local EQUIP_HINT_COOLDOWN   = 30 * 60   -- ticks between hints per player
local our_only_item_cache   = {}        -- item name -> categories table or false (deterministic)

-- The equipment's categories as a set, if all of them are ours; otherwise false.
local function our_only_categories(item_name)
  local cached = our_only_item_cache[item_name]
  if cached ~= nil then return cached end
  local result = false
  local item = prototypes.item[item_name]
  local eq   = item and item.place_as_equipment_result
  if eq then
    local cats, has_mk2, has_other = {}, false, false
    for _, cat in pairs(eq.equipment_categories) do
      cats[cat] = true
      if cat == MK2_EQUIP_CATEGORY then has_mk2 = true
      elseif cat ~= SPIDER_EQUIP_CATEGORY then has_other = true end
    end
    if has_mk2 and not has_other then result = cats end
  end
  our_only_item_cache[item_name] = result
  return result
end

-- The equipment grid the player is most likely looking at, if any GUI is open: the grid
-- of the opened thing (armor item, vehicle, …) when it has one, otherwise the worn
-- armor's grid (shown alongside the character inventory).
local function get_visible_grid(player)
  local gui = player.opened_gui_type
  if not gui or gui == defines.gui_type.none then return nil end
  local opened = player.opened
  if opened then
    local ok, grid = pcall(function() return opened.grid end)
    if ok and grid then return grid end
  end
  return armor.worn_grid(player)
end

local function grid_accepts_any(grid, cats)
  for _, cat in pairs(grid.prototype.equipment_categories) do
    if cats[cat] then return true end
  end
  return false
end

function M.on_cursor_stack_changed(event)
  local player = game.get_player(event.player_index)
  if not player then return end
  local stack = player.cursor_stack
  local cats = stack and stack.valid_for_read and our_only_categories(stack.name)
  if not cats then return end
  local grid = get_visible_grid(player)
  if not grid or grid_accepts_any(grid, cats) then return end
  storage.equip_hint_tick = storage.equip_hint_tick or {}
  local last = storage.equip_hint_tick[player.index]
  if last and game.tick - last < EQUIP_HINT_COOLDOWN then return end
  storage.equip_hint_tick[player.index] = game.tick
  local key = SPIDER_SHIPPED and cats[SPIDER_EQUIP_CATEGORY] and "armor-adventure.promethium-or-spider-equipment"
                                           or "armor-adventure.promethium-only-equipment"
  player.print({key, "[item=" .. stack.name .. "]", stack.prototype.localised_name})
end

return M
