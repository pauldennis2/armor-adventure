-- Moshine quest: train-direction data collection.
--
-- Detects whether trains on the Moshine surface are circling clockwise (deosil)
-- or counterclockwise (widdershins).
--
-- Sampling strategy: on_tick_3 fires 20x/sec. A new history point is only
-- recorded when the train's front_stock has moved >= MIN_SAMPLE_DISTANCE tiles
-- from the last recorded position. This makes the history angular-position-based
-- rather than time-based, so it stays valid across a wide speed range.
--
-- With MIN_SAMPLE_DISTANCE=10 on a 15-tile-radius loop (~94 tile circumference),
-- each sample step is ~38 degrees of arc. HISTORY_SIZE=8 covers ~266 degrees,
-- giving a stable circumcenter and a cross-sum with consistent sign.
--
-- Detection:
--   cross_sum: sum of 2D cross-products across all consecutive triplets in history.
--              Straight segments contribute ~0; corners accumulate a sign that
--              reflects rotation direction (positive = CW = deosil, Y-down coords).
--   fit_circle: circumscribed circle through h[1], h[4], h[8] gives loop center
--               and radius. Used to check that the data-processor is INSIDE the
--               loop (distance from center < radius * INSIDE_FACTOR).
--
-- Known limitation: if the train laps the loop within MIN_SAMPLE_DISTANCE tiles
-- of travel (i.e. circumference < MIN_SAMPLE_DISTANCE), the fit degenerates.
-- This won't happen on any reasonable Factorio loop.

local M = {}

local SURFACE_NAME        = "moshine"
local PROCESSOR_NAME      = "data-processor"
local SPEED_MIN           = 2.0    -- tiles/tick (~432 kph); ignore slow trains
local MIN_SAMPLE_DISTANCE = 10     -- tiles; min travel before recording a new sample
local HISTORY_SIZE        = 8      -- position samples kept per train
local CROSS_THRESHOLD     = 0.5    -- minimum |cross sum| to commit to a direction
local MIN_RADIUS          = 8      -- fitted circle must be at least this many tiles
local INSIDE_FACTOR       = 0.6    -- data-proc must be within this fraction of radius from center
local DEOSIL_TOKEN        = "deosil-scan-token"
local WIDDERSHINS_TOKEN   = "widdershins-scan-token"
local CORE_ITEM           = "unstable-magnetized-data-core"

-- Returns the quality name of the highest-quality agitated core on the train,
-- or nil if none is present. Quality level is 0-indexed (normal=0 … legendary=4).
local function train_core_quality(train)
    local best_level = -1
    local best_name  = nil
    for _, wagon in ipairs(train.cargo_wagons) do
        local inv = wagon.get_inventory(defines.inventory.cargo_wagon)
        if inv then
            for i = 1, #inv do
                local stack = inv[i]
                if stack.valid_for_read and stack.name == CORE_ITEM then
                    local level = stack.quality and stack.quality.level or 0
                    if level > best_level then
                        best_level = level
                        best_name  = stack.quality and stack.quality.name or "normal"
                    end
                end
            end
        end
    end
    return best_name
end

-- Sum cross-products across all consecutive triplets in the position history.
-- Straight segments contribute ~0; corners accumulate a consistent-sign value.
-- In Factorio (Y increases downward): positive total = clockwise = deosil.
local function cross_sum(h)
    local total = 0
    for i = 1, #h - 2 do
        local ax = h[i+1].x - h[i].x
        local ay = h[i+1].y - h[i].y
        local bx = h[i+2].x - h[i+1].x
        local by = h[i+2].y - h[i+1].y
        total = total + (ax * by - ay * bx)
    end
    return total
end

-- Fit the unique circumscribed circle to three points.
-- Returns cx, cy, radius, or nil if the points are (near-)collinear.
local function fit_circle(p1, p2, p3)
    local ax, ay = p1.x, p1.y
    local bx, by = p2.x, p2.y
    local cx, cy = p3.x, p3.y
    local D = 2 * (ax*(by-cy) + bx*(cy-ay) + cx*(ay-by))
    if math.abs(D) < 1e-4 then return nil end
    local a2 = ax*ax + ay*ay
    local b2 = bx*bx + by*by
    local c2 = cx*cx + cy*cy
    local ux = (a2*(by-cy) + b2*(cy-ay) + c2*(ay-by)) / D
    local uy = (a2*(cx-bx) + b2*(ax-cx) + c2*(bx-ax)) / D
    local r  = math.sqrt((ax-ux)^2 + (ay-uy)^2)
    return ux, uy, r
end

-- Insert a quality-matched token into any data-processor inside the fitted loop
-- that has the matching recipe active and does not already hold a token of any quality.
-- Returns true if at least one processor with the matching recipe was inside the loop.
local function grant_token(surface, cx, cy, radius, token_name, recipe_name, quality_name)
    local procs = surface.find_entities_filtered{
        name     = PROCESSOR_NAME,
        position = {x = cx, y = cy},
        radius   = radius * INSIDE_FACTOR,
    }
    local found = false
    for _, proc in ipairs(procs) do
        local recipe = proc.get_recipe()
        if recipe and recipe.name == recipe_name then
            found = true
            local inv = proc.get_inventory(defines.inventory.crafter_input)
            if inv then
                local has_token = false
                for i = 1, #inv do
                    local s = inv[i]
                    if s.valid_for_read and s.name == token_name then
                        has_token = true; break
                    end
                end
                if not has_token then
                    inv.insert{name = token_name, count = 1, quality = quality_name}
                end
            end
        end
    end
    return found
end

-- Hints: every HINT_INTERVAL ticks, a train carrying an agitated core shows a short line
-- over its lead locomotive that nudges the player toward the next missing step, without
-- spelling it out: too slow → not circling → nothing listening at the center of the loop.
-- A train that is already producing data shows nothing.
local HINT_INTERVAL = 360   -- 6 s; must be a multiple of 3 (on_tick_3)
local HINT_RECENT   = 120   -- ticks: how long a circle/grant detection counts as "current"
local HINT_MIN_SPEED = 0.05 -- tiles/tick: a train this slow counts as stopped (no hint)

local function show_hint(train, key)
    local loco = train.front_stock
    if not (loco and loco.valid) then return end
    rendering.draw_text{
        text          = {"armor-adventure." .. key},
        surface       = loco.surface,
        target        = loco,
        target_offset = {0, -3},
        color         = {r = 0.75, g = 0.55, b = 1, a = 1},
        scale         = 1.3,
        alignment     = "center",
        time_to_live  = 300,
    }
end

local function maybe_hint(train, state, tick)
    local speed = math.abs(train.speed)
    if speed < HINT_MIN_SPEED then return end
    if not train_core_quality(train) then return end
    if speed < SPEED_MIN then
        show_hint(train, "moshine-hint-faster")
    elseif tick - (state.circle or -math.huge) > HINT_RECENT then
        show_hint(train, "moshine-hint-circle")
    elseif tick - (state.grant or -math.huge) > HINT_RECENT then
        show_hint(train, "moshine-hint-center")
    end
end

function M.on_tick_3()
    local surface = game.surfaces[SURFACE_NAME]
    if not surface then return end

    storage.moshine_train_positions = storage.moshine_train_positions or {}
    storage.moshine_train_state     = storage.moshine_train_state or {}
    local history     = storage.moshine_train_positions
    local train_state = storage.moshine_train_state
    local seen        = {}
    local tick        = game.tick
    local hint_pass   = tick % HINT_INTERVAL == 0

    -- Moving trains only (everything below ignores stopped ones), from the train manager:
    -- a find_entities_filtered over the whole surface every 3 ticks cost ~2.6 ms/tick on
    -- a large save (profiled 2026-12-17).
    local trains    = game.train_manager.get_trains({surface = surface, is_moving = true})
    local processed = {}
    for _, train in pairs(trains) do
        if not (train.valid and train.front_stock) then goto continue end
        if processed[train.id]         then goto continue end
        processed[train.id] = true

        local state = train_state[train.id] or {}
        train_state[train.id] = state
        if hint_pass then maybe_hint(train, state, tick) end

        if math.abs(train.speed) < SPEED_MIN then goto continue end

        seen[train.id] = true

        -- Distance-adaptive sampling: only record a new point when the train has
        -- moved MIN_SAMPLE_DISTANCE tiles from the last recorded position. This
        -- keeps history entries spaced in arc-length rather than wall-clock time.
        local pos = train.front_stock.position
        local h   = history[train.id] or {}
        if #h > 0 then
            local last = h[#h]
            local dx   = pos.x - last.x
            local dy   = pos.y - last.y
            if dx*dx + dy*dy < MIN_SAMPLE_DISTANCE * MIN_SAMPLE_DISTANCE then
                goto continue
            end
        end
        h[#h + 1] = {x = pos.x, y = pos.y}
        if #h > HISTORY_SIZE then table.remove(h, 1) end
        history[train.id] = h

        if #h < HISTORY_SIZE then goto continue end

        local core_quality = train_core_quality(train)
        if not core_quality then goto continue end

        local cross = cross_sum(h)

        if math.abs(cross) <= CROSS_THRESHOLD then goto continue end

        local cx, cy, radius = fit_circle(h[1], h[4], h[8])
        if not cx or radius < MIN_RADIUS then goto continue end
        state.circle = tick

        local token, recipe
        if cross > 0 then
            token, recipe = DEOSIL_TOKEN,      "deosil-motion-data"
        else
            token, recipe = WIDDERSHINS_TOKEN, "widdershins-motion-data"
        end

        if grant_token(surface, cx, cy, radius, token, recipe, core_quality) then
            state.grant = tick
        end

        ::continue::
    end

    for id in pairs(history) do
        if not seen[id] then
            history[id] = nil
        end
    end
    for id in pairs(train_state) do
        if not processed[id] then
            train_state[id] = nil
        end
    end
end

return M
