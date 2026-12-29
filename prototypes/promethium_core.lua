-- Promethium Core, "the Intensifier" (runtime: equipment/promethium_core.lua).
--
-- Equipment that draws a constant 1 MW and boosts other equipment in the same armor while worn, if that
-- equipment is of the core's quality or lower:
--   * Personal Tesla Turret: 50% faster firing. Native turret stats can't change at
--     runtime, so the turret is swapped for the "-intensified" copy defined below.
--   * Regenerative Plating: triple regen rate. Swapped for "regenerative-plating-intensified"
--     (data-final-fixes.lua, after the plating's own stats are computed).
--   * Personal Radiative Heater (Cerys): 30% larger heating radius (prototypes/cerys.lua).
--   * Personal Combat Roboport: 50% more drones (script).
--   * Personal Fusion Roboport (Vesta): twice the bots. Script hands out the bots; the
--     "-intensified" copy below doubles the robot limit so they can all fly.
--   * Personal Time Stopper: battery holds twice as much (copy below).
--   * Pocket Dimension Generator: 50% more power ("pocket-dimension-generator-intensified",
--     data-final-fixes.lua, after the generator's own power is computed).
-- The intensified copies take out as the normal item, so the swap never shows in inventory.
--
-- Crafting chain: promethium chunk -> promethium dust (crusher) -> superheated promethium
-- slurry (foundry, with lava) -> core (forging station, with chunks and a cryo core).

local MK2_CATEGORY = {"armor-adventure-mk2"}
local EQUIP        = "promethium-core-equipment"
local ICON         = "__armor-adventure__/graphics/icons/promethium-core-256.png"
local SLURRY       = "superheated-promethium-slurry"
local SLURRY_TINT  = {r = 0.75, g = 0.45, b = 1, a = 1}  -- placeholder: purple lava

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

-- Personal Time Stopper: its battery holds twice as much.
local pts = data.raw["battery-equipment"]["personal-time-stopper"]
if pts then
  local deep = table.deepcopy(pts)
  deep.name                    = "personal-time-stopper-intensified"
  deep.localised_name          = {"equipment-name.personal-time-stopper"}
  deep.take_result             = "personal-time-stopper"
  deep.hidden_in_factoriopedia = true
  deep.energy_source.buffer_capacity = "2GJ"  -- normal: 1GJ (prototypes/equipment.lua)
  data:extend({deep})
end

data:extend({
  {
    type             = "fluid",
    name             = SLURRY,
    icons            = {{icon = "__space-age__/graphics/icons/fluid/lava.png", tint = SLURRY_TINT}},
    subgroup         = "armor-adventure-materials",
    order            = "z[superheated-promethium-slurry]",
    default_temperature = 1500,
    base_color       = {r = 0.55, g = 0.2, b = 0.8},
    flow_color       = {r = 0.85, g = 0.55, b = 1},
    auto_barrel      = false,  -- like molten metals: made and used where the lava is
  },
  {
    type               = "recipe",
    name               = SLURRY,
    enabled            = false,
    energy_required    = 5,
    categories         = {"metallurgy"},  -- foundry
    subgroup           = "armor-adventure-materials",
    order              = "z[superheated-promethium-slurry]",
    allow_productivity = true,
    allow_quality      = false,  -- fluid-only result: quality means nothing (vanilla does the same)
    ingredients = {
      {type = "item",  name = "promethium-dust", amount = 5},
      {type = "fluid", name = "lava",            amount = 500},
    },
    results             = {{type = "fluid", name = SLURRY, amount = 50}},
    castra_prime_ignore = true,
  },
  {
    type        = "electric-energy-interface-equipment",  -- the boosts are in script
    name        = EQUIP,
    take_result = EQUIP,
    sprite      = {filename = ICON, width = 256, height = 256, scale = 0.25},  -- 2×2 cells × 32 px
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
    ingredients = {
      {type = "item",  name = "promethium-asteroid-chunk", amount = 10},
      {type = "item",  name = "cryo-core",                 amount = 1},
      {type = "fluid", name = SLURRY,                      amount = 250},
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
    unit = {  -- 25k of every Space Age science pack
      count = 25000,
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
    effects = {
      {type = "unlock-recipe", recipe = "promethium-dust"},
      {type = "unlock-recipe", recipe = SLURRY},
      {type = "unlock-recipe", recipe = EQUIP},
    },
  },
})
