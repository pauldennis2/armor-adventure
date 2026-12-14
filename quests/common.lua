-- Helpers shared by several quest modules.

local common = {}

local LABEL_GOLD = {r = 1, g = 0.8, b = 0, a = 1}

-- Spawn a minable quest-remains entity near `position` with a "★ <label>" marker above it.
-- The marker follows the entity, so it disappears when the remains are mined.
-- opts: surface, name, position, label (required)
--       quality, search_radius (5), label_offset (2.5), color (gold), time_to_live (3600)
-- Returns the remains entity, or nil if it could not be created.
function common.spawn_quest_remains(opts)
    local surface = opts.surface
    local pos = surface.find_non_colliding_position(opts.name, opts.position, opts.search_radius or 5, 0.5)
        or opts.position
    local remains = surface.create_entity({
        name     = opts.name,
        position = pos,
        force    = "neutral",
        quality  = opts.quality,
    })
    if not (remains and remains.valid) then return nil end
    rendering.draw_text{
        text          = "★ " .. opts.label,
        surface       = surface,
        target        = remains,
        target_offset = {0, -(opts.label_offset or 2.5)},
        color         = opts.color or LABEL_GOLD,
        scale         = 1.5,
        alignment     = "center",
        time_to_live  = opts.time_to_live or 3600,
    }
    return remains
end

return common
