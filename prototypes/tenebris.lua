-- Tenebris Prime content (runtime: quests/tenebris.lua; personal beacon code in control.lua).
--
--   Shadow Goggles (tech, after the personal beacon): "anti night vision". Inert equipment
--   that can't be worn with night vision (control.lua), so the wearer stays in the real dark;
--   centipedes and their remains get wearer-only lights (quests/tenebris.lua).
--   Shadow Gem: mining centipede remains while wearing the goggles yields one. The first
--   one completes the scripted "shadow-gem" trigger tech.
--   Personal Biobeacon (tech, after the gem): the personal beacon, but with the effects of
--   Tenebris's biobeacon (productivity; quality if Tenebris allows it). One personal beacon
--   of either kind per armor.
--
-- First pass. The gem and goggles icons are placeholders.

if not mods["tenebris-prime"] then return end

local MK2_CATEGORY = {"armor-adventure-mk2"}
local SHADOW_TINT  = {r = 0.5, g = 0.35, b = 0.8, a = 1}

local TENEBRIS_PACKS = {
  {"automation-science-pack",     1},
  {"logistic-science-pack",       1},
  {"chemical-science-pack",       1},
  {"production-science-pack",     1},
  {"utility-science-pack",        1},
  {"space-science-pack",          1},
  {"promethium-science-pack",     1},
  {"bioluminescent-science-pack", 1},
}

-- Shadow Gem ----------------------------------------------------------------------------

local shadow_gem = {
  type       = "item",
  name       = "shadow-gem",
  icons      = {{icon = "__tenebris-prime__/graphics/icons/bioluminescent-crystal.png", icon_size = 64, tint = SHADOW_TINT}},
  subgroup   = "armor-adventure-materials",
  order      = "z[shadow-gem]",
  stack_size = 50,
}

-- Shadow Goggles ------------------------------------------------------------------------

-- Inert on purpose. Any night-vision-equipment makes the engine drop darkness and lighting
-- altogether (then apply its colour lookup), so goggles of that type can only make Tenebris
-- brighter. The point is the opposite: keep night vision out (uniqueness group in
-- control.lua) so the player is in the real dark, where the shadow gems show.
local night_vision = data.raw["night-vision-equipment"]["night-vision-equipment"]
local goggles_eq = {
  type                 = "electric-energy-interface-equipment",  -- inert: all behaviour is in script
  name                 = "shadow-goggles-equipment",
  take_result          = "shadow-goggles",
  sprite               = table.deepcopy(night_vision.sprite),
  shape                = table.deepcopy(night_vision.shape),
  categories           = MK2_CATEGORY,
  energy_source = {type = "electric", usage_priority = "tertiary", buffer_capacity = "0J"},
  show_power_production_in_tooltip = false,  -- nothing to show: produces and uses nothing
  show_power_usage_in_tooltip     = false,
  show_stored_energy_in_tooltip   = false,
}
goggles_eq.sprite.tint = SHADOW_TINT

local goggles_item = {
  type                      = "item",
  name                      = "shadow-goggles",
  icons                     = {{icon = "__base__/graphics/icons/night-vision-equipment.png", icon_size = 64, tint = SHADOW_TINT}},
  place_as_equipment_result = "shadow-goggles-equipment",
  subgroup                  = "armor-adventure-equipment",
  order                     = "f[shadow-goggles]",
  stack_size                = 1,
}

local goggles_recipe = {
  type            = "recipe",
  name            = "shadow-goggles",
  enabled         = false,
  energy_required = 10,
  categories      = {"armor-forging"},
  ingredients = {  -- placeholder cost
    {type = "item", name = "night-vision-equipment", amount = 1},
    {type = "item", name = "bioluminescent-crystal", amount = 20},
    {type = "item", name = "luciferin",              amount = 50},
    {type = "item", name = "advanced-circuit",       amount = 25},
  },
  results             = {{type = "item", name = "shadow-goggles", amount = 1}},
  castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
}

-- Personal Biobeacon ----------------------------------------------------------------------

local BIOBEACON_ICON = "__tenebris-prime__/graphics/icons/biobeacon.png"

local biobeacon_eq = table.deepcopy(data.raw["electric-energy-interface-equipment"]["personal-beacon-equipment"])
biobeacon_eq.name        = "personal-biobeacon-equipment"
biobeacon_eq.take_result = "personal-biobeacon-equipment"
biobeacon_eq.sprite      = {filename = BIOBEACON_ICON, width = 64, height = 64, scale = 1}  -- 2×2 cells × 32 px

local biobeacon_item = {
  type                      = "item",
  name                      = "personal-biobeacon-equipment",
  icon                      = BIOBEACON_ICON,
  icon_size                 = 64,
  place_as_equipment_result = "personal-biobeacon-equipment",
  subgroup                  = "armor-adventure-equipment",
  order                     = "f[personal-beacon-equipment-b]",
  stack_size                = 1,
}

local biobeacon_recipe = {
  type            = "recipe",
  name            = "personal-biobeacon-equipment",
  enabled         = false,
  energy_required = 10,
  categories      = {"armor-forging"},
  ingredients = {
    {type = "item", name = "personal-beacon-equipment", amount = 1},
    {type = "item", name = "shadow-gem",                amount = 3},
    {type = "item", name = "biobeacon",                 amount = 1},
    {type = "item", name = "bioluminescent-crystal",    amount = 25},
  },
  results             = {{type = "item", name = "personal-biobeacon-equipment", amount = 1}},
  castra_prime_ignore = true,
}

-- Technologies ----------------------------------------------------------------------------

local goggles_tech = {
  type          = "technology",
  name          = "shadow-goggles",
  icons         = {{icon = "__base__/graphics/technology/night-vision-equipment.png", icon_size = 256, tint = SHADOW_TINT}},
  prerequisites = {"personal-beacon", "bioluminescent-science-pack"},
  unit          = {count = 10000, ingredients = TENEBRIS_PACKS, time = 60},
  effects       = {{type = "unlock-recipe", recipe = "shadow-goggles"}},
}

-- Completed by script (quests/tenebris.lua) when a player first gets a shadow gem.
local gem_tech = {
  type             = "technology",
  name             = "shadow-gem",
  icons            = shadow_gem.icons,
  prerequisites    = {"shadow-goggles"},
  research_trigger = {
    type                = "scripted",
    icons               = shadow_gem.icons,  -- shown with the description under "Researched by"
    trigger_description = {"armor-adventure.shadow-gem-trigger"},
  },
  effects          = {},
}

local biobeacon_tech = {
  type          = "technology",
  name          = "personal-biobeacon",
  icon          = "__tenebris-prime__/graphics/technology/biobeacon.png",
  icon_size     = 256,
  prerequisites = {"shadow-gem"},
  unit          = {count = 10000, ingredients = table.deepcopy(TENEBRIS_PACKS), time = 60},
  effects       = {{type = "unlock-recipe", recipe = "personal-biobeacon-equipment"}},
}

data:extend({
  shadow_gem,
  goggles_eq, goggles_item, goggles_recipe,
  biobeacon_eq, biobeacon_item, biobeacon_recipe,
  goggles_tech, gem_tech, biobeacon_tech,
})
