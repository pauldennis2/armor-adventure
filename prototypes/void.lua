-- Pocket Dimension Generator materials (runtime: equipment/void_exposure.lua).
--
--   void energy (chemical plant, no ingredients) -- only on a space platform at least
--     VOID_EXPOSURE_DISTANCE km from the solar system edge toward the Shattered Planet
--   promethium dust + void energy -> void dust (chemical plant)
--   void dust + low density structure + processing unit -> dimensional matrix
--
-- "void-exposure" is a surface property that script sets to 1 on platforms in that stretch
-- (0 everywhere else); the void energy recipe requires it, so the engine stops it, and
-- won't let it be set, anywhere else. Void energy can't be barrelled, so void dust is made
-- on the platform too. Icons, craft times and the void energy yield are placeholders.

local VOID_TINT   = {r = 0.35, g = 0.2, b = 0.6, a = 1}
local MATRIX_TINT = {r = 0.6, g = 0.4, b = 1, a = 1}

data:extend({
  {type = "surface-property", name = "void-exposure", default_value = 0},
  {
    type                = "fluid",
    name                = "void-energy",
    icons               = {{icon = "__space-age__/graphics/icons/fluid/fusion-plasma.png", tint = VOID_TINT}},
    subgroup            = "armor-adventure-materials",
    order               = "z[void-a-energy]",
    default_temperature = 15,
    base_color          = {r = 0.15, g = 0.05, b = 0.3},
    flow_color          = {r = 0.45, g = 0.3, b = 0.8},
    auto_barrel         = false,
  },
  {
    type       = "item",
    name       = "void-dust",
    icons      = {{icon = "__space-age__/graphics/icons/promethium-asteroid-chunk.png", tint = VOID_TINT}},
    subgroup   = "armor-adventure-materials",
    order      = "z[void-b-dust]",
    stack_size = 100,
  },
  {
    type       = "item",
    name       = "dimensional-matrix",
    icons      = {{icon = "__space-age__/graphics/icons/quantum-processor.png", tint = MATRIX_TINT}},
    subgroup   = "armor-adventure-materials",
    order      = "z[void-c-dimensional-matrix]",
    stack_size = 50,
  },
  {
    type               = "recipe",
    name               = "void-energy",
    enabled            = false,
    energy_required    = 5,
    categories         = {"chemistry"},
    subgroup           = "armor-adventure-materials",
    order              = "z[void-a-energy]",
    ingredients        = {},
    results            = {{type = "fluid", name = "void-energy", amount = 50}},
    surface_conditions = {{property = "void-exposure", min = 1}},
    castra_prime_ignore = true,
  },
  {
    type            = "recipe",
    name            = "void-dust",
    enabled         = false,
    energy_required = 5,
    categories      = {"chemistry"},
    ingredients = {
      {type = "item",  name = "promethium-dust", amount = 5},
      {type = "fluid", name = "void-energy",     amount = 50},
    },
    results             = {{type = "item", name = "void-dust", amount = 2}},
    castra_prime_ignore = true,
  },
  {
    type            = "recipe",
    name            = "dimensional-matrix",
    enabled         = false,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "void-dust",             amount = 2},
      {type = "item", name = "low-density-structure", amount = 1},
      {type = "item", name = "processing-unit",       amount = 1},
    },
    results             = {{type = "item", name = "dimensional-matrix", amount = 1}},
    castra_prime_ignore = true,
  },
})
