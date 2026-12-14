-- Personal Warp Pylon (Rabbasca integration): a hidden warp pylon entity that follows
-- the player and joins Rabbasca's warp network.

local armor = require("lib.armor")

local M = {}

M.ACTIVE = script.active_mods["planet-rabbasca"] ~= nil and require("features").rabbasca
M.EQUIP  = "personal-warp-pylon-equipment"
local PYLON_ENTITY = "armor-adventure-personal-warp-pylon"

local function destroy_pylon(player)
  local pylon = storage.personal_warp_pylons[player.index]
  storage.personal_warp_pylons[player.index]    = nil
  storage.personal_warp_pylon_pos[player.index] = nil
  if not pylon or not pylon.valid then return end
  pylon.destroy()  -- Rabbasca unregisters it via on_object_destroyed
end

-- Our pylon entity is listed in Rabbasca's "rabbasca-warpers" mod-data (data-final-fixes.lua),
-- so raise_built is all it takes for Rabbasca to register it in its warp network.
local function create(player)
  local pylon = player.physical_surface.create_entity({
    name       = PYLON_ENTITY,
    position   = player.physical_position,
    force      = player.force,
    raise_built = true,
  })
  if not (pylon and pylon.valid) then return end
  storage.personal_warp_pylons[player.index]    = pylon
  storage.personal_warp_pylon_pos[player.index] = {x = pylon.position.x, y = pylon.position.y}
end

function M.sync(player)
  if not M.ACTIVE then return end
  if not player or not player.valid then return end
  local has_eq    = player.character and armor.find_equipment(player, M.EQUIP) ~= nil
  local pylon     = storage.personal_warp_pylons[player.index]
  local has_pylon = pylon and pylon.valid
  -- Player changed surface: the pylon only follows within a surface, so rebuild it here.
  if has_eq and has_pylon and pylon.surface ~= player.physical_surface then
    destroy_pylon(player)
    has_pylon = false
  end
  if has_eq and not has_pylon then
    create(player)
  elseif not has_eq and has_pylon then
    destroy_pylon(player)
  end
end

function M.follow(player)
  if not M.ACTIVE then return end
  local pylon = storage.personal_warp_pylons[player.index]
  if pylon and pylon.valid and pylon.surface == player.physical_surface then
    local pp = player.physical_position
    local wp = pylon.position
    if (pp.x - wp.x)^2 + (pp.y - wp.y)^2 > 1 then
      pylon.teleport({x = pp.x, y = pp.y})
    end
  end
end

-- The pylon follows the player via plain teleports (no event), so Rabbasca's chunk
-- coverage goes stale. Once it has moved > 10 tiles, raise script_raised_teleported,
-- which makes Rabbasca re-register it at the new position. At most once per second.
function M.on_tick_60()
  if not (M.ACTIVE and storage.personal_warp_pylons) then return end
  for _, player in pairs(game.players) do
    local pylon = storage.personal_warp_pylons[player.index]
    if pylon and pylon.valid then
      local last = storage.personal_warp_pylon_pos and storage.personal_warp_pylon_pos[player.index]
      local pp = pylon.position
      if not last or (pp.x - last.x)^2 + (pp.y - last.y)^2 > 100 then
        script.raise_script_teleported{
          entity            = pylon,
          old_surface_index = pylon.surface_index,
          old_position      = last or pp,
        }
        storage.personal_warp_pylon_pos[player.index] = {x = pp.x, y = pp.y}
      end
    end
  end
end

return M
