-- Armor Forging Station (AFS): its crafting-speed bonus while equipped, and placing an
-- AFS spilled from a consumed armor's grid as a working building, and the station locator.

local print_location = require("lib.locate")

local M = {}

M.EQUIP = "armor-forging-station-equipment"
local AFS_ITEM           = "armor-forging-station"
local AFS_CRAFTING_BONUS = 1.0

-- Brings the character's crafting-speed modifier in line with the AFS equipment worn.
-- storage.acs_crafting_bonus records how much we have added, so only the difference
-- is applied and other mods' modifiers are left alone.
function M.sync_crafting_bonus(player)
  if not (player and player.valid and player.character and player.character.valid) then return end
  local prev = storage.acs_crafting_bonus[player.index] or 0
  local current = 0
  local inv = player.character.get_inventory(defines.inventory.character_armor)
  local armor = inv and inv[1]
  if armor and armor.valid_for_read and armor.grid then
    for _, eq in pairs(armor.grid.equipment) do
      if eq.name == M.EQUIP then current = current + AFS_CRAFTING_BONUS end
    end
  end
  local delta = current - prev
  if delta ~= 0 then
    player.character.character_crafting_speed_modifier =
      player.character.character_crafting_speed_modifier + delta
    storage.acs_crafting_bonus[player.index] = current
  end
end

-- A new character starts with modifier 0: forget what we added and reapply from the grid.
function M.on_respawned(player)
  storage.acs_crafting_bonus[player.index] = nil
  M.sync_crafting_bonus(player)
end

-- Spilled AFS → building. Handcrafting with an armor ingredient (e.g. Mech Armor →
-- Promethium Armor) empties that armor's grid into the player's inventory, and what
-- doesn't fit is spilled on the ground. An AFS spilled that way is placed as a working
-- building next to the pile instead of lying there as an item.
-- Cost: one small-radius find_entities_filtered, only after a handcraft that consumes
-- an armor (recipe check is cached), so no ongoing UPS cost.
local AFS_SPILL_RADIUS   = 10
local armor_recipe_cache = {}  -- recipe name -> bool (derived from prototypes; deterministic)

local function recipe_consumes_armor(recipe)
  local cached = armor_recipe_cache[recipe.name]
  if cached ~= nil then return cached end
  local result = false
  for _, ing in pairs(recipe.prototype.ingredients) do
    local item = ing.type == "item" and prototypes.item[ing.name]
    if item and item.type == "armor" then result = true break end
  end
  armor_recipe_cache[recipe.name] = result
  return result
end

local function place_spilled_afs(player)
  local character = player.character
  if not (character and character.valid) then return end
  local surface = character.surface
  local drops = surface.find_entities_filtered({
    type = "item-entity", position = character.position, radius = AFS_SPILL_RADIUS,
  })
  for _, drop in pairs(drops) do
    local stack = drop.valid and drop.stack
    if stack and stack.valid_for_read and stack.name == AFS_ITEM then
      local quality  = stack.quality.name
      local center   = drop.position
      local count    = stack.count
      drop.destroy()  -- free its spot before searching for room
      local placed = 0
      for _ = 1, count do
        local pos = surface.find_non_colliding_position(AFS_ITEM, center, AFS_SPILL_RADIUS, 1)
        local built = pos and surface.create_entity({
          name = AFS_ITEM, position = pos, force = player.force, quality = quality,
          raise_built = true,
        })
        if not built then break end
        placed = placed + 1
      end
      -- No room for some: put those back on the ground as items.
      if placed < count then
        surface.spill_item_stack({
          position = center, stack = {name = AFS_ITEM, count = count - placed, quality = quality},
        })
      end
    end
  end
end

-- Registered on both on_pre_player_crafted_item and on_player_crafted_item: which event
-- the spill precedes isn't certain (ingredients leave the inventory when the craft is
-- queued), so check on both; the second check finds nothing and is harmless.
function M.on_armor_handcraft(event)
  if not (event.recipe and recipe_consumes_armor(event.recipe)) then return end
  local player = game.get_player(event.player_index)
  if player then place_spilled_afs(player) end
end

-- Locator (shortcut bar button and its unbound hotkey, wired in control.lua): prints where
-- one placed station is or, if none is placed, one that a logistic network can supply (any
-- quality). Looks on the player's own surface first. Costs nothing unless asked.
local function stored_station(network)
  for quality in pairs(prototypes.quality) do
    local item = {name = AFS_ITEM, quality = quality}
    if network.get_item_count(item) > 0 then
      for _, points in pairs(network.get_supply_points(item)) do
        if points[1] then return points[1].owner end
      end
    end
  end
end

function M.print_location(player)
  local force, here = player.force, player.physical_surface
  local surfaces = {here}
  for _, surface in pairs(game.surfaces) do
    if surface ~= here then surfaces[#surfaces + 1] = surface end
  end
  if force.get_entity_count(AFS_ITEM) > 0 then
    for _, surface in ipairs(surfaces) do
      local found = surface.find_entities_filtered({name = AFS_ITEM, force = force, limit = 1})[1]
      if found then
        print_location(player, found)
        return
      end
    end
  end
  local networks = force.logistic_networks
  for _, surface in ipairs(surfaces) do
    for _, network in ipairs(networks[surface.name] or {}) do
      local holder = stored_station(network)
      if holder then
        player.print({"armor-adventure.forging-station-locator-stored"})
        print_location(player, holder)
        return
      end
    end
  end
  player.print({"armor-adventure.forging-station-locator-none"})
end

return M
