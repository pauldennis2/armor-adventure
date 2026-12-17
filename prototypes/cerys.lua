-- Cerys (Moon of Fulgora) content: the Personal Radiative Heater (runtime:
-- equipment/radiative_heater.lua).
--
-- Like the personal beacon, the equipment itself is inert: a hidden entity follows the
-- player and does the work. Here that entity is a hidden reactor with a native
-- heating_radius (the engine's freezing/heating mechanic, also what Cerys's own radiative
-- towers use under the hood). It runs on a void energy source: no fuel, no power.
--
-- One reactor per quality, plus an "-intensified" copy per quality with a 30% larger
-- radius for when a Promethium Core is worn. Heating areas are squares, not circles.
-- All values are placeholders.

if not (mods["Cerys-Moon-of-Fulgora"] and require("__armor-adventure__.features").radiative_heater) then return end

local MK2_CATEGORY = {"armor-adventure-mk2"}
local EQUIP        = "personal-radiative-heater-equipment"
local ICON         = "__Cerys-Moon-of-Fulgora__/graphics/icons/radiative-heater.png"

-- Placeholder radius: BASE_RADIUS + RADIUS_PER_LEVEL per quality level.
local BASE_RADIUS        = 6
local RADIUS_PER_LEVEL   = 2
local INTENSIFIED_FACTOR = 1.3

local function heater_reactor(name, radius)
  return {
    type                = "reactor",
    name                = name,
    localised_name      = {"equipment-name." .. EQUIP},
    icon                = ICON,
    icon_size           = 64,
    hidden              = true,
    hidden_in_factoriopedia = true,
    flags               = {"not-on-map", "placeable-off-grid", "placeable-neutral", "not-blueprintable",
                           "not-deconstructable"},
    collision_mask      = {layers = {}},
    collision_box       = {{0, 0}, {0, 0}},
    selection_box       = {{0, 0}, {0, 0}},
    selectable_in_game  = false,
    is_military_target  = false,
    picture             = {filename = "__core__/graphics/empty.png", priority = "extra-high", width = 1, height = 1},
    consumption         = "500MW",
    energy_source       = {type = "void"},
    heating_radius      = radius,
    -- Same heat buffer as Cerys's hidden tower reactors, which are known to heat this way.
    heat_buffer = {
      max_temperature = 40,
      specific_heat   = "1MJ",
      max_transfer    = "500MW",
      connections = {
        {position = {0, 0}, direction = defines.direction.north},
        {position = {0, 0}, direction = defines.direction.east},
        {position = {0, 0}, direction = defines.direction.south},
        {position = {0, 0}, direction = defines.direction.west},
      },
    },
  }
end

for qname, quality in pairs(data.raw.quality) do
  if qname ~= "quality-unknown" then
    local radius = BASE_RADIUS + RADIUS_PER_LEVEL * (quality.level or 0)
    data:extend({
      heater_reactor("personal-radiative-heater-" .. qname, radius),
      heater_reactor("personal-radiative-heater-" .. qname .. "-intensified", math.floor(radius * INTENSIFIED_FACTOR + 0.5)),
    })
  end
end

data:extend({
  {
    type        = "electric-energy-interface-equipment",  -- inert: all behaviour is in script
    name        = EQUIP,
    take_result = EQUIP,
    sprite      = {filename = ICON, width = 64, height = 64, scale = 1},  -- 2×2 cells × 32 px
    shape       = {width = 2, height = 2, type = "full"},
    categories  = MK2_CATEGORY,
    energy_source = {type = "electric", usage_priority = "tertiary", buffer_capacity = "0J"},
    show_power_production_in_tooltip = false,  -- nothing to show: produces and uses nothing
    show_power_usage_in_tooltip     = false,
    show_stored_energy_in_tooltip   = false,
  },
  {
    type                      = "item",
    name                      = EQUIP,
    icon                      = ICON,
    place_as_equipment_result = EQUIP,
    subgroup                  = "armor-adventure-equipment",
    order                     = "f[personal-radiative-heater-equipment]",
    stack_size                = 1,
  },
  {
    type            = "recipe",
    name            = EQUIP,
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {  -- placeholder cost
      {type = "item", name = "cerys-radiative-heater", amount = 1},
      {type = "item", name = "plutonium-239",          amount = 100},
      {type = "item", name = "processing-unit",        amount = 50},
    },
    results             = {{type = "item", name = EQUIP, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  {
    type          = "technology",
    name          = "personal-radiative-heater",
    icon          = "__Cerys-Moon-of-Fulgora__/graphics/technology/radiative-heaters.png",
    icon_size     = 400,
    prerequisites = {"forge-promethium-armor", "cerys-radiative-heaters"},
    unit = {  -- placeholder cost
      count = 10000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"electromagnetic-science-pack", 1},
        {"cryogenic-science-pack",       1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {{type = "unlock-recipe", recipe = EQUIP}},
  },
})
