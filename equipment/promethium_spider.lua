-- Promethium Spidertron (prototypes: prototypes/promethium_spider.lua).
--
-- Registry of placed Promethium Spidertrons, so the script-driven equipment allowed in
-- its grid (combat roboports, fusion roboport, tesla turret) can find them without
-- scanning surfaces. storage.promethium_spiders: unit_number -> entity.
-- Filled when a spider is built (quests/quests.lua's built dispatch), when equipment goes
-- into its grid, and by a one-off rescan on configuration change. Mined or destroyed
-- spiders drop out the next time the registry is read.

local fusion_roboport = require("equipment.fusion_roboport")

local M = {}

M.NAME = "promethium-spidertron"

local function registry()
  storage.promethium_spiders = storage.promethium_spiders or {}
  return storage.promethium_spiders
end

function M.register(entity)
  if entity and entity.valid and entity.name == M.NAME then
    registry()[entity.unit_number] = entity
  end
end

-- The Promethium Spidertron that owns this grid, or nil.
function M.owner(grid)
  if not (grid and grid.valid) then return nil end
  local owner = grid.entity_owner
  if owner and owner.valid and owner.name == M.NAME then return owner end
  return nil
end

-- Valid registered spiders; invalid entries are dropped.
function M.all()
  local list = {}
  local reg = storage.promethium_spiders
  if not reg then return list end
  for id, spider in pairs(reg) do
    if spider.valid then list[#list + 1] = spider else reg[id] = nil end
  end
  return list
end

-- Built (its grid may already hold equipment), or equipment went in or out of its grid.
function M.on_grid_changed(spider)
  M.register(spider)
  fusion_roboport.sync_spider(spider)
end

-- Once per configuration change: cheap, one filtered search per surface.
function M.rescan()
  storage.promethium_spiders = {}
  for _, surface in pairs(game.surfaces) do
    for _, spider in pairs(surface.find_entities_filtered({name = M.NAME})) do
      M.on_grid_changed(spider)
    end
  end
end

-- First piece of equipment in the spider's grid whose name is a key of `names`.
function M.find_equipment(spider, names)
  local grid = spider.grid
  if not grid then return nil end
  for _, eq in pairs(grid.equipment) do
    if names[eq.name] then return eq end
  end
  return nil
end

return M
