-- Resistance Field Generator, "the Juggernaut" (runtime: equipment/resistance_field_generator.lua).
--
-- Weakens crowd-control stickers on the wearer: 10/20/30/40/50% by quality, +20 points
-- with a Promethium Core of the generator's quality or better. Draws a constant 1 MW; script
-- swaps each sticker for a weakened copy the moment it lands.
--
-- The CC sticker list and the trigger flags that make stickers raise
-- on_trigger_created_entity are set in data-final-fixes.lua, so other mods' stickers are
-- included.

local MK2_CATEGORY = {"armor-adventure-mk2"}
local EQUIP        = "resistance-field-generator-equipment"
local TINT         = {r = 1, g = 0.55, b = 0.2, a = 1}

data:extend({
  {
    type        = "electric-energy-interface-equipment",  -- the effect is in script
    name        = EQUIP,
    take_result = EQUIP,
    sprite      = {filename = "__base__/graphics/equipment/energy-shield-mk2-equipment.png",
                   width = 128, height = 128, scale = 0.5, priority = "medium", tint = TINT},
    shape       = {width = 2, height = 2, type = "full"},
    categories  = MK2_CATEGORY,
    -- A constant 1 MW, busy or not. Only a drain: it works without power too.
    energy_source = {type = "electric", usage_priority = "secondary-input", buffer_capacity = "100kJ"},
    energy_usage  = "1MW",
    show_power_production_in_tooltip = false,
    show_stored_energy_in_tooltip   = false,
  },
  {
    type                      = "item",
    name                      = EQUIP,
    icons                     = {{icon = "__base__/graphics/icons/energy-shield-mk2-equipment.png", tint = TINT}},
    place_as_equipment_result = EQUIP,
    subgroup                  = "armor-adventure-equipment",
    order                     = "f[resistance-field-generator-equipment]",
    stack_size                = 1,
  },
  {
    type            = "recipe",
    name            = EQUIP,
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "demolisher-heart",            amount = 1},
      {type = "item", name = "processing-unit",             amount = 50},
      {type = "item", name = "speed-module-3",              amount = 5},
      {type = "item", name = "efficiency-module-3",         amount = 5},
      {type = "item", name = "energy-shield-mk2-equipment", amount = 2},
    },
    results             = {{type = "item", name = EQUIP, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  -- Rebuild a heart from fragments, so a legendary heart can come from legendary fragments.
  -- Quality modules are allowed; productivity is not. auto_recycle = false keeps the
  -- recycler from reversing this into fragments: the heart instead gets the default
  -- self-recycling (25% heart), so splitting stays the way to get fragments.
  {
    type               = "recipe",
    name               = "reconstruct-demolisher-heart",
    enabled            = false,
    energy_required    = 30,
    allow_productivity = false,
    auto_recycle       = false,
    ingredients = {
      {type = "item", name = "demolisher-heart-fragment-large", amount = 6},
      {type = "item", name = "demolisher-heart-fragment-small", amount = 12},
    },
    results             = {{type = "item", name = "demolisher-heart", amount = 1}},
    castra_prime_ignore = true,
  },
  {
    type          = "technology",
    name          = "resistance-field-generator",
    icons         = {{icon = "__base__/graphics/technology/energy-shield-mk2-equipment.png", icon_size = 256, tint = TINT}},
    prerequisites = {"forge-promethium-armor"},
    unit = {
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
    effects = {
      {type = "unlock-recipe", recipe = "reconstruct-demolisher-heart"},
      {type = "unlock-recipe", recipe = EQUIP},
    },
  },
})
