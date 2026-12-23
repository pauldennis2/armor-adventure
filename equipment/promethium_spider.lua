-- Promethium Spidertron and Promethium Warpotron (prototypes: prototypes/promethium_spider.lua,
-- prototypes/promethium_warpotron.lua). Both share the "armor-adventure-spider" grid
-- category, so everything here treats them alike; "spider" below means either.
--
-- Registry of placed spiders, so the script-driven equipment allowed in their grids
-- (combat roboports, fusion roboport, tesla turret) can find them without scanning
-- surfaces. storage.promethium_spiders: unit_number -> entity.
-- Filled when a spider is built (quests/quests.lua's built dispatch), when equipment goes
-- into its grid, and by a one-off rescan on configuration change. Mined or destroyed
-- spiders drop out the next time the registry is read.

local fusion_roboport = require("equipment.fusion_roboport")

local M = {}

M.NAME           = "promethium-spidertron"
M.WARPOTRON_NAME = "promethium-warpotron"

-- Every spider name that exists in this load (the Warpotron needs Rabbasca Underground).
M.NAMES = {}
for _, name in ipairs({M.NAME, M.WARPOTRON_NAME}) do
  if prototypes.entity[name] then M.NAMES[#M.NAMES + 1] = name end
end
local IS_SPIDER = {}
for _, name in ipairs(M.NAMES) do IS_SPIDER[name] = true end

function M.is_spider_name(name)
  return IS_SPIDER[name] == true
end

local function registry()
  storage.promethium_spiders = storage.promethium_spiders or {}
  return storage.promethium_spiders
end

function M.register(entity)
  if entity and entity.valid and IS_SPIDER[entity.name] then
    registry()[entity.unit_number] = entity
  end
end

-- The spider that owns this grid, or nil.
function M.owner(grid)
  if not (grid and grid.valid) then return nil end
  local owner = grid.entity_owner
  if owner and owner.valid and IS_SPIDER[owner.name] then return owner end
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

-- Built (its grid may already hold equipment), equipment went in or out of its grid, or
-- it warped to another surface.
function M.on_grid_changed(spider)
  M.register(spider)
  fusion_roboport.sync_spider(spider)
end

-- Once per configuration change: cheap, one filtered search per surface.
function M.rescan()
  storage.promethium_spiders = {}
  if #M.NAMES == 0 then return end
  for _, surface in pairs(game.surfaces) do
    for _, spider in pairs(surface.find_entities_filtered({name = M.NAMES})) do
      M.on_grid_changed(spider)
    end
  end
end

-- Locator (shortcut bar button and its unbound hotkey, wired in control.lua): prints each
-- of the player's force's spiders with a clickable [gps] tag (surface and coordinates).
function M.print_locations(player)
  local found = false
  for _, spider in ipairs(M.all()) do
    if spider.force == player.force then
      found = true
      local p, surface = spider.position, spider.surface
      local where = surface.planet
        and {"", "[planet=" .. surface.planet.name .. "] ", surface.planet.prototype.localised_name}
        or (surface.localised_name or surface.name)
      player.print({"armor-adventure.spider-locator-line", "[entity=" .. spider.name .. "]",
                    spider.localised_name, where,
                    string.format("[gps=%d,%d,%s]", math.floor(p.x), math.floor(p.y), spider.surface.name)})
    end
  end
  if not found then player.print({"armor-adventure.spider-locator-none"}) end
end

-- ─── Unobtanium Core: one at a time ──────────────────────────────────────────
-- Both spiders' recipes take an Unobtanium Core, and only the Aquilo cryovault's card
-- reader makes one (quests/aquilo.lua), for the Cryovault Unobtanium Key, and only while
-- none is "out there". storage.unobtanium_outstanding counts cores the reader made whose
-- core, or the spider built from it, still exists. A core or a mined spider can sit in any
-- inventory, chest, trunk or belt, so it isn't searched for: the count only goes down when
-- a Promethium Spidertron or Warpotron dies (on_entity_died; mining doesn't count).

M.UNOBTANIUM_CORE = "unobtanium-core"
M.UNOBTANIUM_KEY  = "cryovault-unobtanium-key"

function M.can_issue_core()
  return (storage.unobtanium_outstanding or 0) < 1
end

function M.on_core_issued()
  storage.unobtanium_outstanding = (storage.unobtanium_outstanding or 0) + 1
end

function M.on_spider_died(entity)
  if IS_SPIDER[entity.name] then
    storage.unobtanium_outstanding = math.max(0, (storage.unobtanium_outstanding or 0) - 1)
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
