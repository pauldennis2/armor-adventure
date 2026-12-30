-- Planet Rabbasca's warp smoke, the glow its warp pylons show. Used by the Promethium
-- Warpotron and the pocket dimension.

local M = {}

local SMOKE  = "rabbasca-warp-smoke"
local FRAMES = 16  -- the animation's

M.AVAILABLE = helpers.is_valid_animation_path(SMOKE)  -- false without Rabbasca

-- target: an entity to follow, a position, or {entity =, offset =}. speed: frames per tick;
-- it starts on the first frame, as Rabbasca's pylons do. Does nothing without Rabbasca.
function M.play(surface, target, ticks, scale, speed)
  if not M.AVAILABLE then return end
  speed = speed or 1
  rendering.draw_animation({animation = SMOKE, surface = surface, target = target,
    x_scale = scale, y_scale = scale, animation_speed = speed,
    animation_offset = -(game.tick * speed) % FRAMES,
    render_layer = "air-object", time_to_live = ticks})
end

-- Same, played through exactly once over `ticks`.
function M.play_once(surface, target, ticks, scale)
  M.play(surface, target, ticks, scale, FRAMES / ticks)
end

return M
