-- CC Reducer (runtime: equipment/cc_reducer.lua).
--
-- Weakens crowd-control stickers on the wearer: 10/20/30/40/50% by quality, +20 points
-- with a Promethium Core of the reducer's quality or better. Inert equipment; script
-- swaps each sticker for a weakened copy the moment it lands. Costs are placeholders.
--
-- The CC sticker list and the trigger flags that make stickers raise
-- on_trigger_created_entity are set in data-final-fixes.lua, so other mods' stickers are
-- included.

local MK2_CATEGORY = {"armor-adventure-mk2"}
local EQUIP        = "cc-reducer-equipment"
local TINT         = {r = 1, g = 0.55, b = 0.2, a = 1}

data:extend({
  {
    type        = "inventory-bonus-equipment",  -- inert: all behaviour is in script
    name        = EQUIP,
    take_result = EQUIP,
    sprite      = {filename = "__base__/graphics/equipment/energy-shield-mk2-equipment.png",
                   width = 128, height = 128, scale = 0.5, priority = "medium", tint = TINT},
    shape       = {width = 2, height = 2, type = "full"},
    categories  = MK2_CATEGORY,
    inventory_size_bonus = 0,
  },
  {
    type                      = "item",
    name                      = EQUIP,
    icons                     = {{icon = "__base__/graphics/icons/energy-shield-mk2-equipment.png", tint = TINT}},
    place_as_equipment_result = EQUIP,
    subgroup                  = "armor-adventure-equipment",
    order                     = "f[cc-reducer-equipment]",
    stack_size                = 1,
  },
  {
    type            = "recipe",
    name            = EQUIP,
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {  -- placeholder cost
      {type = "item", name = "energy-shield-mk2-equipment", amount = 1},
      {type = "item", name = "processing-unit",             amount = 50},
      {type = "item", name = "supercapacitor",              amount = 25},
    },
    results             = {{type = "item", name = EQUIP, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  {
    type          = "technology",
    name          = "cc-reducer",
    icons         = {{icon = "__base__/graphics/technology/energy-shield-mk2-equipment.png", icon_size = 256, tint = TINT}},
    prerequisites = {"forge-promethium-armor"},
    unit = {  -- placeholder cost
      count = 10000,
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
    effects = {{type = "unlock-recipe", recipe = EQUIP}},
  },
})
