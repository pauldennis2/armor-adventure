-- Shield Matrix: nine energy shields in a 4x4 piece, the shield counterpart of the Matrix
-- Laser Defense. A plain energy-shield-equipment, so the engine runs it with no script.
--
-- Built from the best shield around: Castra Prime's MK3, or the MK2 without Castra. Its
-- numbers are nine times that shield's, so it recharges as fast and costs as much power as
-- nine of them would. They are set in data-final-fixes.lua: the MK3 is retuned after this file runs.
--
-- The name must not contain "energy-shield": data-final-fixes.lua sizes the Regenerative
-- Plating from the best equipment with that in its name.
--
-- Fits Promethium Armor and the Promethium Spidertron / Warpotron grids (the spider
-- whitelist in prototypes/promethium_spider.lua). One per grid (equipment/rules.lua).
-- Hidden for now (features.lua). Icons are placeholders.

local HIDDEN = not require("__armor-adventure__.features").shield_matrix
local EQUIP  = "shield-matrix-equipment"
local TINT   = {r = 0.75, g = 0.35, b = 1, a = 1}
local MULT   = 9

local shields = data.raw["energy-shield-equipment"]
local MK3, MK2 = "energy-shield-mk3-equipment", "energy-shield-mk2-equipment"
local SHIELD = shields[MK3] and MK3 or MK2

local base = shields[SHIELD]
local eq = table.deepcopy(base)
eq.name             = EQUIP
eq.take_result      = EQUIP
eq.shape            = {width = 4, height = 4, type = "full"}
eq.categories       = {"armor-adventure-mk2"}
eq.sprite.scale     = (eq.sprite.scale or 1) * 2  -- 4x4 cells
eq.sprite.tint      = TINT

local prerequisites = {"forge-promethium-armor"}
if data.raw["technology"][SHIELD] then table.insert(prerequisites, SHIELD) end

data:extend({
  eq,
  {
    type                      = "item",
    name                      = EQUIP,
    hidden                    = HIDDEN,
    icons                     = {{icon = "__base__/graphics/icons/energy-shield-mk2-equipment.png", tint = TINT}},
    place_as_equipment_result = EQUIP,
    subgroup                  = "armor-adventure-equipment",
    order                     = "f[shield-matrix-equipment]",
    stack_size                = 1,
  },
  {
    type            = "recipe",
    name            = EQUIP,
    hidden          = HIDDEN,
    enabled         = false,
    energy_required = 30,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = SHIELD,              amount = MULT},
      {type = "item", name = "quantum-processor", amount = 25},
      {type = "item", name = "supercapacitor",    amount = 25},
    },
    results             = {{type = "item", name = EQUIP, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  {
    type          = "technology",
    name          = EQUIP,
    hidden        = HIDDEN,
    icons         = {{icon = "__base__/graphics/technology/energy-shield-mk2-equipment.png", icon_size = 256, tint = TINT}},
    prerequisites = prerequisites,
    unit = {
      count = 10000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"electromagnetic-science-pack", 1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {{type = "unlock-recipe", recipe = EQUIP}},
  },
})
