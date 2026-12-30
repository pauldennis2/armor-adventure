-- Prismatic Lance (Planet Crucible only; runtime: equipment/prismatic_laser.lua): the
-- Matrix Laser Defense's successor. Nine of Crucible's mark 2 personal lasers in a 4x4 piece:
-- three times the fire rate and three times the damage per shot, all of it in one damage
-- type the wearer chooses.
--
-- One active-defense-equipment per damage type (lib/prismatic.lua), all taken out as the
-- same item; script swaps them when the wearer picks another. The engine does the firing.
-- Every type counts as "laser" ammo, so laser damage and shooting speed research applies.
--
-- Fits Promethium Armor and the Promethium Spidertron / Warpotron grids (the spider
-- whitelist in prototypes/promethium_spider.lua). One per grid, and not alongside a Matrix
-- Laser Defense (equipment/rules.lua).
-- Icons are placeholders.

if not mods["planet-crucible"] then return end

local prismatic = require("__armor-adventure__.lib.prismatic")

local EQUIP       = prismatic.EQUIP
local LASER       = "planet-crucible-personal-laser-mk2"
local CRUCIBLE_BEAM = "planet-crucible-laser-beam-"  -- .. number
local TINT        = {r = 1, g = 0.7, b = 1, a = 1}
local MULT        = 9  -- mark 2 lasers' worth of damage per second
local RATE        = 3  -- fire rate vs a mark 2 laser; damage per shot is MULT / RATE
local SHOT_ENERGY = "3500kJ"  -- three mark 2 shots' worth of damage would be 1500kJ
local BEAM_SCALE  = 1.75

-- Scales every sprite layer up, shifts too, so the layers stay aligned.
local function thicken(t)
  if t.filename or t.filenames then
    t.scale = (t.scale or 1) * BEAM_SCALE
    if t.shift then
      t.shift = {(t.shift[1] or t.shift.x) * BEAM_SCALE, (t.shift[2] or t.shift.y) * BEAM_SCALE}
    end
  end
  for _, v in pairs(t) do
    if type(v) == "table" then thicken(v) end
  end
end

-- A mark 2 shot's damage; the damage modifier below multiplies it.
local base_damage = data.raw["beam"][CRUCIBLE_BEAM .. "1"].action.action_delivery.target_effects[1].damage.amount
local base = data.raw["active-defense-equipment"][LASER]

for i, element in ipairs(prismatic.ELEMENTS) do
  local beam = table.deepcopy(data.raw["beam"][CRUCIBLE_BEAM .. element.beam]
                              or data.raw["beam"][CRUCIBLE_BEAM .. "1"])
  beam.name = "prismatic-beam-" .. element.type
  thicken(beam.graphics_set)
  beam.action.action_delivery.target_effects = {
    {type = "damage", damage = {amount = base_damage, type = element.type}},
  }

  local eq = table.deepcopy(base)
  eq.name           = element.name
  eq.localised_name = {"armor-adventure.prismatic-with-element", {"item-name." .. EQUIP},
                       {"damage-type-name." .. element.type}}
  eq.take_result    = EQUIP
  eq.hidden_in_factoriopedia = i > 1 or nil
  eq.shape          = {width = 4, height = 4, type = "full"}
  eq.categories     = {"armor-adventure-mk2"}
  eq.sprite.scale   = (eq.sprite.scale or 1) * 2  -- 4x4 cells
  eq.sprite.tint    = TINT
  eq.energy_source.buffer_capacity = (2200 * MULT) .. "kJ"

  local params = eq.attack_parameters
  params.cooldown        = params.cooldown / RATE
  params.damage_modifier = (params.damage_modifier or 1) * (MULT / RATE)
  params.ammo_type.energy_consumption = SHOT_ENERGY
  local delivery = params.ammo_type.action.action_delivery
  delivery.beam     = beam.name
  delivery.duration = math.ceil(params.cooldown)  -- one shot's worth: beams don't pile up

  data:extend({beam, eq})
end

local ingredients = {
  {type = "item", name = "matrix-laser-defense-equipment", amount = 1},
  {type = "item", name = LASER,                            amount = MULT},
}
local prerequisites = {"matrix-laser-defense-equipment", LASER}
for i, suffix in ipairs({"one", "two", "three", "four", "five"}) do
  table.insert(ingredients, {type = "item", name = "planet-crucible-lens-" .. i, amount = 1})
  table.insert(prerequisites, "planet-crucible-lens-" .. suffix)
end

local item_icon = data.raw["item"][LASER]

data:extend({
  {
    type                      = "item",
    name                      = EQUIP,
    icons                     = {{icon = item_icon.icon, icon_size = item_icon.icon_size, tint = TINT}},
    place_as_equipment_result = EQUIP,
    subgroup                  = "armor-adventure-equipment",
    order                     = "f[matrix-laser-defense-equipment]-b[prismatic]",
    stack_size                = 1,
  },
  {
    type                = "recipe",
    name                = EQUIP,
    enabled             = false,
    energy_required     = 30,
    categories          = {"armor-forging"},
    ingredients         = ingredients,
    results             = {{type = "item", name = EQUIP, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
    -- Crucible hides recipes that use up its lenses (or other metallic hydrogen items), so
    -- players can't destroy them cheaply. This is its own opt-out flag for a recipe.
    planet_crucible_allow_metallic_h_voiding = true,
  },
  {
    type          = "technology",
    name          = EQUIP,
    icons         = {{icon = "__base__/graphics/technology/personal-laser-defense-equipment.png", icon_size = 256, tint = TINT}},
    prerequisites = prerequisites,
    unit = {
      count = 20000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"electromagnetic-science-pack", 1},
        {"cryogenic-science-pack",       1},
        {"planet-crucible-science-pack", 1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {{type = "unlock-recipe", recipe = EQUIP}},
  },
})
