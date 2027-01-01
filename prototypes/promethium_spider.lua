-- Promethium Spidertron (runtime: equipment/promethium_spider.lua).
--
-- A larger spidertron built with base's create_spidertron(). Its grid takes only the
-- "armor-adventure-spider" category: our equipment on the whitelist below gets it here,
-- and data-final-fixes.lua gives it to every "armor" equipment (vanilla and other mods').
-- Everything else of ours is script-driven around the wearer and stays out until it has a
-- spider version.
--
-- Loaded after every file that defines whitelisted equipment.

local NAME     = "promethium-spidertron"
local GRID     = NAME .. "-equipment-grid"
local CATEGORY = "armor-adventure-spider"

-- Equipment allowed in the spider. The core itself isn't allowed, but its
-- "-intensified" copies are: a core worn by the Warpotron's driver swaps them in. (The
-- plating's copy gets the category with the plating's, in data-final-fixes.lua.)
local WHITELIST = {
  "regenerative-plating",
  "personal-tesla-turret",
  "personal-tesla-turret-intensified",
  "personal-combat-roboport",
  "personal-combat-roboport-distractor",
  "personal-combat-roboport-destroyer",
  "personal-fusion-roboport-equipment",  -- Vesta only
  "personal-fusion-roboport-equipment-intensified",
  "resistance-field-generator-equipment",
  "matrix-laser-defense-equipment",
  "shield-matrix-equipment",
  "phase-mirror-equipment",
  "kinetic-reservoir-equipment",
  "point-laser-defense-equipment",
}
for _, element in ipairs(require("__armor-adventure__.lib.prismatic").ELEMENTS) do
  WHITELIST[#WHITELIST + 1] = element.name  -- Planet Crucible only
end

data:extend({
  {type = "equipment-category", name = CATEGORY},
  {
    type                 = "equipment-grid",
    name                 = GRID,
    width                = 12,
    height               = 10,
    equipment_categories = {CATEGORY},
  },
})

local equipment_types = {}
for type_name in pairs(defines.prototypes.equipment) do equipment_types[#equipment_types + 1] = type_name end
for _, eq_name in ipairs(WHITELIST) do
  for _, type_name in ipairs(equipment_types) do
    local eq = data.raw[type_name] and data.raw[type_name][eq_name]
    if eq then
      -- Copy first: our equipment files share one categories table between many pieces.
      eq.categories = table.deepcopy(eq.categories or {})
      table.insert(eq.categories, CATEGORY)
      break
    end
  end
end

create_spidertron({
  name               = NAME,
  scale              = 1.5,
  leg_scale          = 1,   -- relative to scale
  leg_thickness      = 1,   -- relative to leg_scale
  leg_movement_speed = 1,
})
local spider = data.raw["spider-vehicle"][NAME]
spider.equipment_grid = GRID
spider.max_health     = 6000  -- vanilla 3000
spider.inventory_size = 120   -- vanilla 80
spider.healing_per_tick = 5 / 60  -- auto-repair: 5 HP/s, always on (vanilla none)

-- Tougher against small arms: laser 0/70% -> 10/70%, physical 15/60% -> 20/65%.
local RESIST = {laser = {10, 70}, physical = {20, 65}}
spider.resistances = table.deepcopy(spider.resistances or {})
for _, r in ipairs(spider.resistances) do
  local v = RESIST[r.type]
  if v then r.decrease, r.percent = v[1], v[2]; RESIST[r.type] = nil end
end
for type_name, v in pairs(RESIST) do
  table.insert(spider.resistances, {type = type_name, decrease = v[1], percent = v[2]})
end

-- Reddish legs. Tints every plain sprite layer, leaving out shadows, water reflections,
-- lights and the player-colour mask (apply_runtime_tint). Copied first so nothing shared
-- with the vanilla spidertron is touched.
local LEG_TINT = {r = 1, g = 0.45, b = 0.4, a = 1}
local function tint_sprites(t)
  if t.draw_as_shadow or t.draw_as_water_reflection or t.draw_as_light or t.draw_as_glow
     or t.apply_runtime_tint then return end
  if t.filename or t.filenames then t.tint = LEG_TINT end
  for k, v in pairs(t) do
    if type(v) == "table" and not (type(k) == "string" and (k:find("shadow") or k:find("reflection"))) then
      tint_sprites(v)
    end
  end
end
for _, leg_spec in ipairs(spider.spider_engine.legs) do
  local leg = data.raw["spider-leg"][leg_spec.leg]
  leg.graphics_set = table.deepcopy(leg.graphics_set)
  tint_sprites(leg.graphics_set)
end

-- Same red tint on the icon, to tell it apart from a vanilla spidertron.
local function tinted_icons(proto)
  if proto.icons then
    local icons = table.deepcopy(proto.icons)
    for _, layer in ipairs(icons) do layer.tint = LEG_TINT end
    return icons
  end
  return {{icon = proto.icon, icon_size = proto.icon_size, tint = LEG_TINT}}
end
spider.icons = tinted_icons(spider)
spider.icon  = nil

-- Bigger, dark red map icon (vanilla 0.5), like the Promethium Warpotron's.
local MAP_TINT = {r = 0.6, g = 0.1, b = 0.08, a = 1}
for _, key in ipairs({"minimap_representation", "selected_minimap_representation"}) do
  local rep = table.deepcopy(spider[key])
  if rep then
    rep.scale = 0.75
    rep.tint  = MAP_TINT
    spider[key] = rep
  end
end

local item = table.deepcopy(data.raw["item-with-entity-data"]["spidertron"])
item.name         = NAME
item.place_result = NAME
item.icons        = tinted_icons(item)
item.icon         = nil
item.subgroup     = "armor-adventure-machines"
item.order        = "s[promethium-spidertron]"

-- Hidden for 0.6.0 (features.lua): everything still exists, nobody can build one.
local HIDDEN = not require("__armor-adventure__.features").promethium_spider
-- The Unobtanium Core and its key stay visible while the Promethium Warpotron needs them.
local features = require("__armor-adventure__.features")
local CORE_HIDDEN = HIDDEN and not (features.promethium_warpotron and mods["rabbasca-underground"])
if HIDDEN then
  spider.hidden, spider.hidden_in_factoriopedia = true, true
  item.hidden,   item.hidden_in_factoriopedia   = true, true
end

data:extend({
  item,
  -- Unobtanium Core: no recipe. Unique: the Aquilo cryovault's card reader makes one for
  -- the Cryovault Unobtanium Key while none exists (equipment/promethium_spider.lua).
  -- Placeholder icons.
  {
    type      = "item",
    name      = "unobtanium-core",
    icons     = {{icon = "__space-age__/graphics/icons/quantum-processor.png", icon_size = 64,
                  tint = {r = 0.75, g = 0.35, b = 1, a = 1}}},
    subgroup  = "armor-adventure-materials",
    order     = "u[unobtanium-core]",
    hidden    = CORE_HIDDEN,
    stack_size = 1,
  },
  {
    type      = "item",
    name      = "cryovault-unobtanium-key",
    icons     = {{icon = "__armor-adventure__/graphics/icons/cryovault-access-card.png", icon_size = 64,
                  tint = {r = 0.75, g = 0.35, b = 1, a = 1}}},
    subgroup  = "armor-adventure-materials",
    order     = "u[unobtanium-core]-k[key]",
    hidden    = CORE_HIDDEN,
    stack_size = 1,
  },
  {
    type            = "recipe",
    name            = NAME,
    hidden          = HIDDEN,
    enabled         = false,
    energy_required = 30,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "spidertron",                   amount = 1},
      {type = "item", name = "promethium-core-equipment",    amount = 1},
      {type = "item", name = "nauvis-armor-piece",           amount = 1},  -- Ablative Chitocarbon Shell
      {type = "item", name = "promethium-armor-electronics", amount = 1},  -- Superconducting Telemetry Core
      {type = "item", name = "unobtanium-core",              amount = 1},
    },
    results             = {{type = "item", name = NAME, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  {
    type          = "technology",
    name          = NAME,
    hidden        = HIDDEN,
    icon          = "__base__/graphics/technology/spidertron.png",
    icon_size     = 256,
    prerequisites = {"forge-promethium-armor", "spidertron"},
    unit = {
      count = 50000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"metallurgic-science-pack",     1},
        {"agricultural-science-pack",    1},
        {"electromagnetic-science-pack", 1},
        {"cryogenic-science-pack",       1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {{type = "unlock-recipe", recipe = NAME}},
  },
})
