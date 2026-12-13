-- Pocket dimension tiles.

-- Floor: a copy of lab-dark-2 with a custom 8×8-tile texture (512 px at 64 px per tile).
-- Not minable, like the lab tile it's copied from.
local floor = table.deepcopy(data.raw["tile"]["lab-dark-2"])
floor.name      = "pocket-dimension-floor"
floor.order     = "z[other]-b[lab]-z[pocket-dimension-floor]"
floor.map_color = {r = 0.16, g = 0.17, b = 0.19}
floor.variants  = {
  main = {
    {picture = "__base__/graphics/terrain/lab-tiles/lab-dark-2.png", count = 1, size = 1},
  },
  material_background = {
    picture = "__armor-adventure__/graphics/terrain/pocket-dimension-floor.png",
    count   = 1,
    scale   = 0.5,
  },
  empty_transitions = true,
}

-- Void: looks like Space Age's empty space (starfield), but collides exactly like
-- out-of-map, so nothing can be walked on, built on, or placed as a tile over it.
-- No default_cover_tile and no autoplace, unlike empty-space.
local void = table.deepcopy(data.raw["tile"]["empty-space"])
void.name               = "pocket-dimension-void"
void.order              = "z[other]-b[pocket-dimension-void]"
void.collision_mask     = table.deepcopy(data.raw["tile"]["out-of-map"].collision_mask)
void.default_cover_tile = nil
void.autoplace          = nil
void.hidden             = true

data:extend({floor, void})
