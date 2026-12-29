-- Matrix Laser Defense: nine Personal Laser Defenses' worth of firepower in a 4×4 piece.
--
-- A plain active-defense-equipment, so the engine fires it with no script: a copy of the
-- vanilla laser firing 3× as fast for 3× the damage, with a thicker purple beam. The buffer
-- matches nine lasers, but a shot costs more than theirs would (SHOT_ENERGY). Laser
-- damage and shooting-speed research applies (ammo category "laser"). Unlike nine separate
-- lasers it hits one target at a time, not up to nine.
--
-- Fits Promethium Armor and the Promethium Spidertron / Warpotron grids (the spider
-- whitelist in prototypes/promethium_spider.lua). One per grid (equipment/rules.lua).

local EQUIP = "matrix-laser-defense-equipment"
local TINT  = {r = 0.75, g = 0.35, b = 1, a = 1}
local MULT  = 9  -- lasers' worth of damage per second
local RATE  = 3  -- fire rate vs a personal laser; damage per shot is MULT / RATE
local SHOT_ENERGY = "350kJ"  -- three laser shots' worth of damage would be 150kJ
local BEAM_TINT = {r = 0.8, g = 0.4, b = 1, a = 1}

local base = data.raw["active-defense-equipment"]["personal-laser-defense-equipment"]
local eq = table.deepcopy(base)
eq.name        = EQUIP
eq.take_result = EQUIP
eq.shape       = {width = 4, height = 4, type = "full"}
eq.categories  = {"armor-adventure-mk2"}
eq.sprite      = table.deepcopy(base.sprite)
eq.sprite.scale = (eq.sprite.scale or 1) * 2  -- 4×4 cells
eq.sprite.tint  = TINT
eq.energy_source.buffer_capacity = (220 * MULT) .. "kJ"

-- Thicker, purple beam: a copy of the vanilla laser beam with every sprite layer scaled
-- up (shifts too, so layers stay aligned). Light layers keep their colour.
local BEAM       = "matrix-laser-beam"
local BEAM_SCALE = 1.75
local beam = table.deepcopy(data.raw["beam"]["laser-beam"])
beam.name = BEAM
local function thicken(t)
  if t.filename or t.filenames then
    t.scale = (t.scale or 1) * BEAM_SCALE
    if t.shift then t.shift = {t.shift[1] * BEAM_SCALE, t.shift[2] * BEAM_SCALE} end
    if not t.draw_as_light then t.tint = BEAM_TINT end
  end
  for _, v in pairs(t) do
    if type(v) == "table" then thicken(v) end
  end
end
thicken(beam.graphics_set)
data:extend({beam})

-- 3× damage at 3× the rate: nine lasers' damage per second, with less overkill than
-- one 9× shot. The laser beam deals its damage once per shot, so the rate counts.
local params = eq.attack_parameters
params.cooldown        = params.cooldown / RATE
params.damage_modifier = (params.damage_modifier or 1) * (MULT / RATE)
params.ammo_type.energy_consumption = SHOT_ENERGY
local delivery = params.ammo_type.action.action_delivery
delivery.beam     = BEAM
delivery.duration = math.ceil(params.cooldown)  -- one shot's worth: beams don't pile up

data:extend({
  eq,
  {
    type                      = "item",
    name                      = EQUIP,
    icons                     = {{icon = "__base__/graphics/icons/personal-laser-defense-equipment.png", tint = TINT}},
    place_as_equipment_result = EQUIP,
    subgroup                  = "armor-adventure-equipment",
    order                     = "f[matrix-laser-defense-equipment]",
    stack_size                = 1,
  },
  {
    type            = "recipe",
    name            = EQUIP,
    enabled         = false,
    energy_required = 30,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "personal-laser-defense-equipment", amount = 9},
      {type = "item", name = "quantum-processor",                amount = 25},
      {type = "item", name = "supercapacitor",                   amount = 25},
    },
    results             = {{type = "item", name = EQUIP, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  {
    type          = "technology",
    name          = EQUIP,
    icons         = {{icon = "__base__/graphics/technology/personal-laser-defense-equipment.png", icon_size = 256, tint = TINT}},
    prerequisites = {"forge-promethium-armor"},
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
