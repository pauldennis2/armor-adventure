-- Visual effects for the battle equipment (runtime: equipment/battle_kit.lua). They only
-- show: the damage is dealt in script.

-- Rings of small tinted puffs racing outward, built like the atomic bomb's ring. A projectile
-- sets the direction and speed, and the explosion it leaves after its first tile keeps moving
-- that way for max_movement_distance, then coasts on while it fades out. That distance is
-- fixed per prototype, so there is one projectile per radius, its distance shortened by the
-- coasting so the ring fades out at the rim.
local FADE_TICKS = 14

-- scale: of the atomic bomb's puffs.
local function make_puff(name, scale, tint)
  local puff = table.deepcopy(data.raw["explosion"]["atomic-nuke-shockwave"])
  puff.name               = name
  puff.scale              = scale
  puff.scale_initial      = scale * 0.3
  puff.scale_end          = scale * 0.7
  puff.scale_deviation    = scale * 0.2
  puff.scale_in_duration  = 5
  puff.scale_out_duration = 12
  puff.fade_out_duration  = FADE_TICKS
  for _, animation in ipairs(puff.animations) do
    animation.tint            = tint
    animation.animation_speed = 1  -- 32 frames, half as long as the bomb's
  end
  data:extend({puff})
end

-- radius and ticks: as in battle_kit.lua, which launches it at radius / ticks.
local function make_ring(name, puff_name, radius, ticks)
  data:extend({{
    type         = "projectile",
    name         = name,
    flags        = {"not-on-map"},
    hidden       = true,
    acceleration = 0,
    action = {
      type = "direct",
      action_delivery = {
        type = "instant",
        target_effects = {
          type                  = "create-explosion",
          entity_name           = puff_name,
          max_movement_distance = radius * (1 - FADE_TICKS / ticks) - 1,
          inherit_movement_distance_from_projectile = true,
          cycle_while_moving    = true,
        },
      },
    },
  }})
end

-- Kinetic Reservoir: the shockwave, purple, one ring per radius (wave_radius).
make_puff("kinetic-shockwave-puff", 0.4, {r = 0.6, g = 0.3, b = 0.9, a = 0.6})
for radius = 10, 18, 2 do
  make_ring("kinetic-shockwave-" .. radius, "kinetic-shockwave-puff", radius, 36)
end
data:extend({{
  type     = "sound",
  name     = "kinetic-shockwave",
  category = "weapon",
  variations = {
    {filename = "__base__/sound/fight/large-explosion-1.ogg", volume = 0.6},
    {filename = "__base__/sound/fight/large-explosion-2.ogg", volume = 0.6},
  },
}})

-- Phase Mirror: a small burst of cyan mist, on slipping out of phase and on coming back.
make_puff("phase-mirror-puff", 0.25, {r = 0.3, g = 0.8, b = 1, a = 0.5})
make_ring("phase-mirror-burst", "phase-mirror-puff", 4, 24)

-- The mirror images' weapon: the combat robots' cyan electric beam, without its damage.
local beam = table.deepcopy(data.raw["beam"]["electric-beam"])
beam.name   = "mirror-image-beam"
beam.action = nil
data:extend({beam})

-- Point Laser Defense: the vanilla laser beam in white, without its damage. Its sprites are
-- red, which no tint can turn white, so these are copies with the colour taken out.
local laser = table.deepcopy(data.raw["beam"]["laser-beam"])
laser.name   = "point-laser-beam"
laser.action = nil
local WHITE = "__armor-adventure__/graphics/entity/white-laser/"
local function whiten(t)
  if t.filename then
    local file = t.filename:match("^__base__/graphics/entity/laser%-turret/(laser%-[be][^/]*)$")
    if file then t.filename = WHITE .. file end
    if t.tint then t.tint = {0.35, 0.35, 0.35} end  -- the glow on the ground
  end
  for _, v in pairs(t) do
    if type(v) == "table" then whiten(v) end
  end
end
whiten(laser.graphics_set)
data:extend({laser})
