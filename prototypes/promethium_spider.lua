-- Promethium Spidertron (runtime: equipment/promethium_spider.lua).
--
-- A larger spidertron built with base's create_spidertron(). Its grid takes vanilla armor
-- equipment plus our equipment on the whitelist below: each whitelisted piece gets the
-- "armor-adventure-spider" category. Everything else of ours is script-driven around the
-- wearer and stays out until it has a spider version.
--
-- Loaded after every file that defines whitelisted equipment. Recipe, grid size and tech
-- cost are placeholders.

local NAME     = "promethium-spidertron"
local GRID     = NAME .. "-equipment-grid"
local CATEGORY = "armor-adventure-spider"

-- Equipment allowed in the spider. The Promethium Core's "-intensified" copies are left
-- out: the core itself isn't allowed, so they never appear in this grid.
local WHITELIST = {
  "regenerative-plating",
  "personal-tesla-turret",
  "personal-combat-roboport",
  "personal-combat-roboport-distractor",
  "personal-combat-roboport-destroyer",
  "personal-fusion-roboport-equipment",  -- Vesta only
}

data:extend({
  {type = "equipment-category", name = CATEGORY},
  {
    type                 = "equipment-grid",
    name                 = GRID,
    width                = 12,
    height               = 8,
    equipment_categories = {"armor", CATEGORY},
  },
})

local equipment_types = {}
for type_name in pairs(defines.prototypes.equipment) do equipment_types[#equipment_types + 1] = type_name end
for _, eq_name in ipairs(WHITELIST) do
  for _, type_name in ipairs(equipment_types) do
    local eq = data.raw[type_name] and data.raw[type_name][eq_name]
    if eq then
      eq.categories = eq.categories or {}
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

local item = table.deepcopy(data.raw["item-with-entity-data"]["spidertron"])
item.name         = NAME
item.place_result = NAME
item.icons        = tinted_icons(item)
item.icon         = nil
item.subgroup     = "armor-adventure-machines"
item.order        = "s[promethium-spidertron]"

data:extend({
  item,
  {
    type            = "recipe",
    name            = NAME,
    enabled         = false,
    energy_required = 30,
    categories      = {"armor-forging"},
    ingredients = {  -- placeholder cost
      {type = "item", name = "spidertron",            amount = 1},
      {type = "item", name = "processing-unit",       amount = 100},
      {type = "item", name = "low-density-structure", amount = 100},
    },
    results             = {{type = "item", name = NAME, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  {
    type          = "technology",
    name          = NAME,
    icon          = "__base__/graphics/technology/spidertron.png",
    icon_size     = 256,
    prerequisites = {"forge-promethium-armor", "spidertron"},
    unit = {  -- placeholder cost
      count = 20000,
      ingredients = {
        {"automation-science-pack",  1},
        {"logistic-science-pack",    1},
        {"chemical-science-pack",    1},
        {"military-science-pack",    1},
        {"production-science-pack",  1},
        {"utility-science-pack",     1},
        {"space-science-pack",       1},
        {"metallurgic-science-pack", 1},
        {"promethium-science-pack",  1},
      },
      time = 60,
    },
    effects = {{type = "unlock-recipe", recipe = NAME}},
  },
})
