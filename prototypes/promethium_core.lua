-- Promethium Core, "the Intensifier" (runtime: equipment/promethium_core.lua).
--
-- Inert equipment that boosts other equipment in the same armor while worn, if that
-- equipment is of the core's quality or lower:
--   * Personal Tesla Turret: 50% faster firing. Native turret stats can't change at
--     runtime, so the turret is swapped for the "-intensified" copy defined below.
--   * Regenerative Plating: triple regen rate. Swapped for "regenerative-plating-intensified"
--     (data-final-fixes.lua, after the plating's own stats are computed).
--   * Personal Radiative Heater (Cerys): 30% larger heating radius (prototypes/cerys.lua).
--   * Personal Combat Roboport: 50% more drones (script).
--   * Personal Fusion Roboport (Vesta): twice the bots. Script hands out the bots; the
--     "-intensified" copy below doubles the robot limit so they can all fly.
-- The intensified copies take out as the normal item, so the swap never shows in inventory.
-- Costs are placeholders.

local MK2_CATEGORY = {"armor-adventure-mk2"}
local EQUIP        = "promethium-core-equipment"
local ICON         = "__armor-adventure__/graphics/icons/promethium-core-256.png"

-- Tesla turret firing rate +50%: cooldown / 1.5.
local TESLA_RATE_FACTOR = 1.5
local tesla = data.raw["active-defense-equipment"]["personal-tesla-turret"]
if tesla then
  local fast = table.deepcopy(tesla)
  fast.name                    = "personal-tesla-turret-intensified"
  fast.localised_name          = {"equipment-name.personal-tesla-turret"}
  fast.take_result             = "personal-tesla-turret"
  fast.hidden_in_factoriopedia = true
  fast.attack_parameters.cooldown = tesla.attack_parameters.cooldown / TESLA_RATE_FACTOR
  data:extend({fast})
end

-- Fusion roboport: twice the bots, so twice the robot limit (script hands out the bots).
local pfr = data.raw["roboport-equipment"]["personal-fusion-roboport-equipment"]
if pfr then
  local big = table.deepcopy(pfr)
  big.name                    = "personal-fusion-roboport-equipment-intensified"
  big.localised_name          = {"equipment-name.personal-fusion-roboport-equipment"}
  big.hidden_in_factoriopedia = true
  big.robot_limit             = pfr.robot_limit * 2
  data:extend({big})
end

data:extend({
  {
    type        = "inventory-bonus-equipment",  -- inert: all behaviour is in script
    name        = EQUIP,
    take_result = EQUIP,
    sprite      = {filename = ICON, width = 256, height = 256, scale = 0.25},  -- 2×2 cells × 32 px
    shape       = {width = 2, height = 2, type = "full"},
    categories  = MK2_CATEGORY,
    inventory_size_bonus = 0,
  },
  {
    type                      = "item",
    name                      = EQUIP,
    icon                      = ICON,
    icon_size                 = 256,
    place_as_equipment_result = EQUIP,
    subgroup                  = "armor-adventure-equipment",
    order                     = "f[promethium-core-equipment]",
    stack_size                = 1,
  },
  {
    type            = "recipe",
    name            = EQUIP,
    enabled         = false,
    energy_required = 30,
    categories      = {"armor-forging"},
    ingredients = {  -- placeholder cost
      {type = "item", name = "promethium-asteroid-chunk", amount = 100},
      {type = "item", name = "quantum-processor",         amount = 50},
      {type = "item", name = "fusion-power-cell",         amount = 20},
    },
    results             = {{type = "item", name = EQUIP, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  {
    type          = "technology",
    name          = "promethium-core",
    icon          = ICON,
    icon_size     = 256,
    prerequisites = {"forge-promethium-armor"},
    unit = {  -- placeholder cost: 10k of every Space Age science pack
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
