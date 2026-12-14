-- Shared helpers for reading the player's worn armor and its equipment grid.

local M = {}

M.ARMOR_NAME = "mech-armor-mk2"

function M.has_tech(player, tech_name)
  local tech = player.force.technologies[tech_name]
  return tech ~= nil and tech.researched
end

-- Grid of the armor the player is wearing (the grid belongs to the armor item, not the
-- character entity). Reads the player's armor inventory, which in remote view is the
-- remote controller's (empty) one: features that must work in remote view read the
-- character's inventory instead.
function M.worn_grid(player)
  local inv = player.get_inventory(defines.inventory.character_armor)
  local armor = inv and inv[1]
  return armor and armor.valid_for_read and armor.grid or nil
end

function M.is_wearing_mk2(player)
  local inv = player.get_inventory(defines.inventory.character_armor)
  if not inv then return false end
  local slot = inv[1]
  return slot and slot.valid_for_read and slot.name == M.ARMOR_NAME
end

-- First piece of equipment with this name in the worn armor's grid, or nil.
-- Scans instead of grid.find: a bare name may only match normal quality.
function M.find_equipment(player, eq_name)
  local grid = M.worn_grid(player)
  if not grid then return nil end
  for _, eq in pairs(grid.equipment) do
    if eq.name == eq_name then return eq end
  end
  return nil
end

-- The player wearing the armor this grid belongs to, or nil.
function M.find_player_for_grid(grid)
  for _, player in pairs(game.players) do
    local armor_inv = player.get_inventory(defines.inventory.character_armor)
    if armor_inv then
      local armor = armor_inv[1]
      if armor and armor.valid_for_read and armor.grid == grid then
        return player
      end
    end
  end
end

return M
