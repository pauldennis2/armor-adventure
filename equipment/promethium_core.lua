-- Promethium Core, "the Intensifier" (prototypes: prototypes/promethium_core.lua).
--
-- While a core is in the worn armor's grid, it boosts equipment of its own quality or
-- lower (a rare core boosts normal, uncommon and rare equipment, not epic or legendary):
--   * Equipment whose boost is a native stat (tesla turret fire rate, regen plating
--     regen, fusion roboport robot limit) is swapped for its "-intensified" copy, and
--     swapped back when the core leaves or no longer qualifies. The copies take out as
--     the normal item.
--   * Script-driven equipment asks M.boosts(player, quality) (combat roboport drone count,
--     radiative heater size), or checks for the intensified copy (fusion roboport bots).
-- Swaps happen on equipment/armor events only (control.lua), never on a tick.
--
-- A Promethium Warpotron's grid can't hold a core, but whoever sits at its controls lends it
-- theirs: the core in the driver's worn armor boosts the Warpotron's equipment by the same
-- rules, and the armor's own as always. Not a passenger's, nor a remote driver's. The grid is
-- synced when the driver gets in or out, when their armor or its core changes, and when a
-- Warpotron is placed or warps. (An occupied one can't be mined.)

local armor = require("lib.armor")

local M = {}

M.EQUIP = "promethium-core-equipment"

-- normal equipment name -> intensified copy
local INTENSIFIED = {
  ["personal-tesla-turret"] = "personal-tesla-turret-intensified",
  ["regenerative-plating"]  = "regenerative-plating-intensified",
  ["personal-fusion-roboport-equipment"] = "personal-fusion-roboport-equipment-intensified",
  ["personal-time-stopper"]      = "personal-time-stopper-intensified",       -- 2x battery
  ["pocket-dimension-generator"] = "pocket-dimension-generator-intensified",  -- +50% power
}
local NORMAL = {}
for normal, boosted in pairs(INTENSIFIED) do NORMAL[boosted] = normal end

-- Name without the "-intensified" suffix, for code that looks equipment up by name.
function M.base_name(eq_name)
  return NORMAL[eq_name] or eq_name
end

-- True while swap() has taken a piece out and not yet put its copy in: the equipment
-- removed event from that take is not a real removal (rules.lua ignores it).
M.swapping = false

-- Equipment whose state follows the core: the core itself and everything it swaps.
function M.is_related(eq_name)
  return eq_name == M.EQUIP or INTENSIFIED[eq_name] ~= nil or NORMAL[eq_name] ~= nil
end

local WARPOTRON = "promethium-warpotron"
local core_level

-- Quality level of the core the driver lends this entity, or nil. Everything is read from the
-- character in the seat: in remote view the player's own inventories are the remote
-- controller's, and a remote driver's character sits elsewhere.
function M.lent_level(entity)
  if not (entity and entity.valid and entity.name == WARPOTRON) then return nil end
  local driver = entity.get_driver()
  if driver and driver.object_name == "LuaPlayer" then driver = driver.character end
  if not (driver and driver.valid and driver.type == "character" and driver.vehicle == entity) then return nil end
  local inv  = driver.get_inventory(defines.inventory.character_armor)
  local worn = inv and inv[1]
  local grid = worn and worn.valid_for_read and worn.grid
  return grid and core_level(grid) or nil
end

-- Does the driver's core boost equipment of this quality in the vehicle's grid?
function M.driver_boosts(entity, quality)
  local level = M.lent_level(entity)
  return level ~= nil and quality.level <= level
end

-- Quality level of the best core in the grid (or lent to it), or nil if there is none.
function core_level(grid)
  local best = M.lent_level(grid.entity_owner)
  for _, eq in pairs(grid.equipment) do
    if eq.name == M.EQUIP and (not best or eq.quality.level > best) then
      best = eq.quality.level
    end
  end
  return best
end

-- Does the player's worn core boost equipment of this quality (LuaQualityPrototype)?
function M.boosts(player, quality)
  local grid = armor.worn_grid(player)
  local level = grid and core_level(grid)
  return level ~= nil and quality.level <= level
end

-- Replace `eq` with the same equipment under another prototype name, keeping position,
-- quality, stored energy and shield. Script puts/takes don't raise player events.
local function swap(grid, eq, new_name)
  if not prototypes.equipment[new_name] then return end
  local position, quality = eq.position, eq.quality.name
  local energy, shield = eq.energy, eq.shield
  M.swapping = true
  grid.take({equipment = eq})
  local new = grid.put({name = new_name, position = position, quality = quality})
  M.swapping = false
  if not new then return end
  new.energy = math.min(energy, new.max_energy)
  if new.max_shield > 0 then new.shield = math.min(shield, new.max_shield) end
end

-- Bring every swappable piece of equipment in `grid` in line with the core it holds.
function M.sync_grid(grid)
  if not (grid and grid.valid) then return end
  local level = core_level(grid)
  -- Collect first: swapping while iterating grid.equipment would skip entries.
  local todo = {}
  for _, eq in pairs(grid.equipment) do
    local boosted = level ~= nil and eq.quality.level <= level
    if boosted and INTENSIFIED[eq.name] then
      todo[#todo + 1] = {eq = eq, name = INTENSIFIED[eq.name]}
    elseif not boosted and NORMAL[eq.name] then
      todo[#todo + 1] = {eq = eq, name = NORMAL[eq.name]}
    end
  end
  for _, job in ipairs(todo) do
    if job.eq.valid then swap(grid, job.eq, job.name) end
  end
end

-- The Warpotron the player sits in, if any: it follows the core they wear.
function M.sync_ridden(player)
  M.sync_vehicle(player.physical_vehicle)
end

-- Someone got in or out of this vehicle.
function M.sync_vehicle(vehicle)
  if vehicle and vehicle.valid and vehicle.name == WARPOTRON then M.sync_grid(vehicle.grid) end
end

function M.sync(player)
  M.sync_grid(armor.worn_grid(player))
  M.sync_ridden(player)
end

return M
