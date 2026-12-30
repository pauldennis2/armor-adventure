-- Phase Mirror and Kinetic Reservoir (runtime: equipment/battle_kit.lua), and at the end the
-- Point Laser Defense: all behaviour is in
-- script. The Reservoir is inert. The Mirror needs a full buffer to work and script empties
-- it on use; the engine then refills it from the grid, 240 MJ over 3 seconds
-- (quality charges faster). Both fit the Promethium Armor and, through the whitelist in
-- prototypes/promethium_spider.lua, the Promethium Warpotron. Icons are placeholders.
-- Loaded before prototypes/promethium_spider.lua. The images: prototypes/mirror_images.lua.

local PACKS = {
  {"automation-science-pack",      1},
  {"logistic-science-pack",        1},
  {"chemical-science-pack",        1},
  {"military-science-pack",        1},
  {"production-science-pack",      1},
  {"utility-science-pack",         1},
  {"space-science-pack",           1},
  {"electromagnetic-science-pack", 1},
  {"promethium-science-pack",      1},
}

-- Switched off in features.lua: everything still exists and works, but the technology, recipe
-- and item are hidden, so nobody can research or craft it.
local features = require("__armor-adventure__.features")
local HIDDEN = {
  ["phase-mirror-equipment"]        = not features.phase_mirror,
  ["point-laser-defense-equipment"] = not features.point_laser_defense,
}

-- energy_source: nil for equipment that uses no power. extra_pack: one more science pack.
local function add(name, base_icon, tint, prerequisites, ingredients, energy_source, extra_pack)
  local packs = table.deepcopy(PACKS)
  if extra_pack then table.insert(packs, {extra_pack, 1}) end
  data:extend({
    {
      type        = "electric-energy-interface-equipment",
      name        = name,
      take_result = name,
      sprite      = {filename = "__base__/graphics/icons/" .. base_icon .. ".png",
                     width = 64, height = 64, priority = "medium", tint = tint},  -- 2×2 cells × 32 px
      shape       = {width = 2, height = 2, type = "full"},
      categories  = {"armor-adventure-mk2"},
      energy_source = energy_source
        or {type = "electric", usage_priority = "tertiary", buffer_capacity = "0J"},
      show_power_production_in_tooltip = false,
      show_power_usage_in_tooltip     = false,
      show_stored_energy_in_tooltip   = energy_source ~= nil,
    },
    {
      type                      = "item",
      name                      = name,
      hidden                    = HIDDEN[name],
      icons                     = {{icon = "__base__/graphics/icons/" .. base_icon .. ".png", tint = tint}},
      place_as_equipment_result = name,
      subgroup                  = "armor-adventure-equipment",
      order                     = "f[" .. name .. "]",
      stack_size                = 1,
    },
    {
      type                = "recipe",
      name                = name,
      hidden              = HIDDEN[name],
      enabled             = false,
      energy_required     = 30,
      categories          = {"armor-forging"},
      ingredients         = ingredients,
      results             = {{type = "item", name = name, amount = 1}},
      castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
    },
    {
      type          = "technology",
      name          = name,
      hidden        = HIDDEN[name],
      icons         = {{icon = "__base__/graphics/technology/" .. base_icon .. ".png", icon_size = 256, tint = tint}},
      prerequisites = prerequisites,
      unit          = {count = 20000, ingredients = packs, time = 60},
      effects       = {{type = "unlock-recipe", recipe = name}},
    },
  })
end

add("phase-mirror-equipment", "energy-shield-mk2-equipment", {r = 0.4, g = 0.85, b = 1, a = 1},
  {"forge-promethium-armor"}, {
    {type = "item", name = "promethium-dust",             amount = 100},
    {type = "item", name = "quantum-processor",           amount = 50},
    {type = "item", name = "energy-shield-mk2-equipment", amount = 4},
  },
  {type = "electric", usage_priority = "secondary-input", buffer_capacity = "240MJ", input_flow_limit = "80MW"})

add("kinetic-reservoir-equipment", "discharge-defense-equipment", {r = 0.75, g = 0.4, b = 1, a = 1},
  {"forge-promethium-armor"}, {
    {type = "item", name = "demolisher-heart",            amount = 1},
    {type = "item", name = "supercapacitor",              amount = 50},
    {type = "item", name = "discharge-defense-equipment", amount = 2},
  }, nil, "metallurgic-science-pack")

-- Point Laser Defense (runtime: equipment/point_defense.lua): 1 MJ per projectile shot down.
-- Hidden for now: to be tied to our planet-lumos mod (features.lua).
add("point-laser-defense-equipment", "personal-laser-defense-equipment", {r = 0.5, g = 1, b = 0.6, a = 1},
  {"forge-promethium-armor"}, {
    {type = "item", name = "promethium-dust",                  amount = 50},
    {type = "item", name = "quantum-processor",                amount = 50},
    {type = "item", name = "personal-laser-defense-equipment", amount = 4},
  },
  {type = "electric", usage_priority = "secondary-input", buffer_capacity = "10MJ", input_flow_limit = "10MW"})
