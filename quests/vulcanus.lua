-- Quest: Vulcanus (Big Demolisher Hunt)
-- Killing a big demolisher with a player character nearby leaves minable remains.
-- Mining them gives the Demolisher Heart and completes the big-demolisher-hunt
-- research trigger (mine-entity, no runtime code needed).

local common = require("quests.common")

local vulcanus = {}

local HEART_DROP_RANGE = 150  -- tiles from the dying head; the body is long, fights happen at range

function vulcanus.on_big_demolisher_died(entity)
    local nearby = entity.surface.find_entities_filtered({
        type     = "character",
        position = entity.position,
        radius   = HEART_DROP_RANGE,
        limit    = 1,
    })
    if #nearby == 0 then return end
    common.spawn_quest_remains{
        surface      = entity.surface,
        name         = "big-demolisher-remains",
        position     = entity.position,
        label        = "Extract the heart",
        label_offset = 3,
        color        = {r = 1, g = 0.6, b = 0, a = 1},
    }
    game.print("[color=yellow]Big Demolisher slain! Mine its remains to extract the Demolisher Heart.[/color]")
end

return vulcanus
