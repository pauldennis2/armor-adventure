-- Gadget Belt (runtime: equipment/gadget_belt.lua).
--
-- Belt immunity plus 1.5× a toolbelt's inventory bonus, in a toolbelt-sized slot, with no
-- power draw. An equipment prototype has only one native effect type, so the belt is a
-- belt-immunity equipment and script adds the inventory slots to the character.
-- (Night vision was wanted too, but neither it nor belt immunity can be applied by script,
-- so only one of them can be native.) Costs are placeholders.

local MK2_CATEGORY = {"armor-adventure-mk2"}
local EQUIP        = "gadget-belt-equipment"
local TINT         = {r = 0.75, g = 0.6, b = 1, a = 1}

data:extend({
  {
    type               = "belt-immunity-equipment",
    name               = EQUIP,
    take_result        = EQUIP,
    sprite             = {filename = "__space-age__/graphics/equipment/toolbelt-equipment.png",
                          width = 192, height = 64, scale = 0.5, priority = "medium", tint = TINT},
    shape              = {width = 3, height = 1, type = "full"},  -- same as the toolbelt
    categories         = MK2_CATEGORY,
    -- "No power": the engine requires a draw > 0, so it draws 1 W from a 1 GJ buffer that
    -- script fills when the belt is equipped (~30 years of charge). The 1 W input limit
    -- keeps it from ever pulling meaningful power from the grid.
    energy_source      = {type = "electric", usage_priority = "secondary-input",
                          buffer_capacity = "1GJ", input_flow_limit = "1W"},
    energy_consumption = "1W",
  },
  {
    type                      = "item",
    name                      = EQUIP,
    icons                     = {{icon = "__space-age__/graphics/icons/toolbelt-equipment.png", tint = TINT}},
    place_as_equipment_result = EQUIP,
    subgroup                  = "armor-adventure-equipment",
    order                     = "f[gadget-belt-equipment]",
    stack_size                = 1,
  },
  {
    type            = "recipe",
    name            = EQUIP,
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {  -- placeholder cost
      {type = "item", name = "toolbelt-equipment",      amount = 1},
      {type = "item", name = "belt-immunity-equipment", amount = 1},
      {type = "item", name = "processing-unit",         amount = 25},
    },
    results             = {{type = "item", name = EQUIP, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  {
    type          = "technology",
    name          = "gadget-belt",
    icons         = {{icon = "__space-age__/graphics/technology/toolbelt-equipment.png", icon_size = 256, tint = TINT}},
    prerequisites = {"forge-promethium-armor", "toolbelt-equipment"},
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
