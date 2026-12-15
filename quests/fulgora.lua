-- Quest: Massive Lightning Funnel (Fulgora)
--
-- The funnel (massive-lightning-collector) is a visible lightning attractor paired with a
-- hidden assembling machine (massive-lightning-funnel-crafter) on the same tiles (see
-- prototypes/entity.lua). When the funnel's buffer fills, a lightning-charge-token is
-- inserted into the crafter, which crafts a gem into its output slot with normal
-- module/beacon quality rolls. Clicking the funnel opens the crafter's GUI, with a
-- stored-charge panel beside it.

local fulgora = {}

local FUNNEL_NAME      = "massive-lightning-collector"
local CRAFTER_NAME     = "massive-lightning-funnel-crafter"
local TOKEN_NAME       = "lightning-charge-token"
-- Trigger at 99% of the 777 GJ buffer (prototypes/entity.lua), not exactly 777 GJ. Strikes
-- arrive in chunks of 1000 MJ x efficiency (0.77, higher with quality) and we drain ~33 MJ/tick,
-- so natural charging can plateau just short of the exact cap while the GUI shows it as full.
local BUFFER_SIZE      = 777e9
local THRESHOLD        = 0.99 * BUFFER_SIZE
local DRAIN_RATE       = 2e9
local DRAIN_PER_TICK   = DRAIN_RATE / 60

-- storage.funnels: keyed by funnel unit_number -> {funnel=, crafter=}.
-- nil until the first scan (new game, or a save from before this tracking): one full
-- scan, then funnels arrive only via fulgora.register() from the built events.

-- ─── Pairing ─────────────────────────────────────────────────────────────────

-- Moves every stack from inventory `from` into `to`; whatever doesn't fit is spilled at `pos`.
local function move_inventory(from, to, surface, pos)
    if not from then return end
    for i = 1, #from do
        local stack = from[i]
        if stack.valid_for_read then
            local moved = to and to.insert(stack) or 0
            if moved < stack.count then
                stack.count = stack.count - moved
                surface.spill_item_stack{position = pos, stack = stack, enable_looted = true}
            end
            stack.clear()
        end
    end
end

-- The crafter matches the funnel's quality so its GUI shows the funnel's quality. (Its
-- only gameplay effect is crafting speed, which doesn't matter: one 1 s craft per fill.)
local function attach_crafter(funnel)
    local surface = funnel.surface
    -- Reuse a crafter already on this spot (e.g. after a rescan) before creating one.
    local existing = surface.find_entities_filtered{name = CRAFTER_NAME, position = funnel.position, radius = 0.5}[1]
    if existing and existing.quality.name == funnel.quality.name then return existing end
    local crafter = surface.create_entity{
        name     = CRAFTER_NAME,
        position = funnel.position,
        force    = funnel.force,
        quality  = funnel.quality,
    }
    if not crafter then return existing end
    crafter.destructible = false
    -- A crafter of the wrong quality: carry modules, token and gems over.
    if existing then
        for _, inv_id in pairs({defines.inventory.crafter_modules, defines.inventory.crafter_input,
                                defines.inventory.crafter_output}) do
            move_inventory(existing.get_inventory(inv_id), crafter.get_inventory(inv_id), surface, funnel.position)
        end
        existing.destroy()
    end
    return crafter
end

-- Moves the crafter's modules and gems into `buffer` (a mining result inventory) if
-- given; anything that doesn't fit, or everything when there is no buffer, is spilled.
local function empty_crafter(crafter, buffer)
    move_inventory(crafter.get_module_inventory(), buffer, crafter.surface, crafter.position)
    move_inventory(crafter.get_inventory(defines.inventory.crafter_output), buffer, crafter.surface, crafter.position)
end

local function scan_all()
    storage.funnels = {}
    for _, surface in pairs(game.surfaces) do
        for _, f in pairs(surface.find_entities_filtered({name = FUNNEL_NAME})) do
            storage.funnels[f.unit_number] = {funnel = f, crafter = attach_crafter(f)}
        end
    end
end

local function ensure_init()
    if not storage.funnels then scan_all() end
end

function fulgora.register(funnel)
    ensure_init()
    storage.funnels[funnel.unit_number] = {funnel = funnel, crafter = attach_crafter(funnel)}
end

local function get_pair(funnel)
    ensure_init()
    local pair = storage.funnels[funnel.unit_number]
    if not pair then
        fulgora.register(funnel)
        pair = storage.funnels[funnel.unit_number]
    elseif not (pair.crafter and pair.crafter.valid)
           or pair.crafter.quality.name ~= funnel.quality.name then
        pair.crafter = attach_crafter(funnel)
    end
    return pair
end

-- Called when a funnel is mined (player/robot, with event.buffer) or removed by script
-- (no buffer): hand back the crafter's modules and gems, then remove it.
function fulgora.on_removed(event)
    if not storage.funnels then return end
    local funnel = event.entity
    local pair = storage.funnels[funnel.unit_number]
    if not pair then return end
    if pair.crafter and pair.crafter.valid then
        empty_crafter(pair.crafter, event.buffer)
        pair.crafter.destroy()
    end
    storage.funnels[funnel.unit_number] = nil
end

-- ─── Click shortcuts ─────────────────────────────────────────────────────────
-- The crafter can't be selected, so the game can't insert into / take from it itself.

-- Clicking or ctrl-clicking a funnel while holding modules puts them into the crafter's
-- module slots. Returns true if any were inserted.
function fulgora.insert_cursor_modules(player, funnel)
    local cursor = player.cursor_stack
    if not (cursor and cursor.valid_for_read and cursor.type == "module") then return false end
    local crafter = get_pair(funnel).crafter
    if not (crafter and crafter.valid) then return false end
    local inserted = crafter.get_module_inventory().insert(cursor)
    if inserted == 0 then return false end
    if inserted >= cursor.count then cursor.clear() else cursor.count = cursor.count - inserted end
    return true
end

-- Ctrl-clicking a funnel with an empty hand moves its gems into the player's inventory.
function fulgora.take_output(player, funnel)
    local cursor = player.cursor_stack
    if cursor and cursor.valid_for_read then return end
    local crafter = get_pair(funnel).crafter
    if not (crafter and crafter.valid) then return end
    local output = crafter.get_inventory(defines.inventory.crafter_output)
    for i = 1, #output do
        local stack = output[i]
        if stack.valid_for_read then
            local moved = player.insert(stack)
            if moved >= stack.count then stack.clear()
            elseif moved > 0 then stack.count = stack.count - moved end
        end
    end
end

-- ─── GUI ─────────────────────────────────────────────────────────────────────
-- Hovering a funnel shows the lightning attractor: tooltip, quality-scaled range.
-- Clicking it redirects to the hidden crafter's native assembling-machine GUI (module
-- slots, quality/speed readout, output, progress). Since that window doesn't show the
-- funnel's stored energy, a small "Stored charge" panel is anchored to it (the
-- assembling_machine_gui anchor, filtered to the crafter's name), refreshed every 20
-- ticks only while a player has it open.

local CHARGE_PANEL = "aa_funnel_charge"

local function ensure_charge_panel(player)
    local relative = player.gui.relative
    local frame = relative[CHARGE_PANEL]
    if frame and frame.valid then return frame end
    frame = relative.add{
        type      = "frame",
        name      = CHARGE_PANEL,
        caption   = {"armor-adventure.funnel-charge-title"},
        direction = "vertical",
        anchor    = {gui = defines.relative_gui_type.assembling_machine_gui,
                     position = defines.relative_gui_position.right, name = CRAFTER_NAME},
    }
    -- Child names must not collide with LuaGuiElement properties (e.g. "value"), or add() errors.
    local inner = frame.add{type = "frame", name = "aa_inner", style = "inside_shallow_frame_with_padding", direction = "vertical"}
    inner.add{type = "label", name = "aa_quality"}
    inner.add{type = "progressbar", name = "aa_bar", value = 0}
    inner.add{type = "label", name = "aa_amount"}
    inner.add{type = "label", name = "aa_hint", caption = {"armor-adventure.funnel-charge-hint"}}
    return frame
end

local function update_charge_panel(player, funnel)
    local frame = player.gui.relative[CHARGE_PANEL]
    if not (frame and frame.valid) then return end
    local cap = funnel.electric_buffer_size or BUFFER_SIZE
    if cap <= 0 then cap = BUFFER_SIZE end
    local inner = frame.aa_inner
    if not (inner and inner.aa_quality) then frame.destroy(); return end
    local q = funnel.quality
    inner.aa_quality.caption = {"", "[quality=" .. q.name .. "] ", q.localised_name}
    inner.aa_bar.value = math.min(1, funnel.energy / cap)
    inner.aa_amount.caption = string.format("%.1f / %.0f GJ", funnel.energy / 1e9, cap / 1e9)
end

-- Called when a player clicks a funnel: switch the open GUI to the hidden crafter and
-- show the charge panel next to it.
function fulgora.on_opened(player, funnel)
    local pair = get_pair(funnel)
    local crafter = pair.crafter
    if not (crafter and crafter.valid) then return end
    ensure_charge_panel(player)
    local ok = pcall(function() player.opened = crafter end)
    if ok and player.opened == crafter then
        storage.funnel_viewers = storage.funnel_viewers or {}
        storage.funnel_viewers[player.index] = funnel.unit_number
        update_charge_panel(player, funnel)
    end
end

-- Called from control.lua's on_gui_closed for entity GUIs.
function fulgora.on_gui_closed(player, entity)
    if entity.name == CRAFTER_NAME and storage.funnel_viewers then
        storage.funnel_viewers[player.index] = nil
    end
end

-- Every 20 ticks (quests.lua): refresh the charge panel for players viewing a funnel.
function fulgora.on_tick_gui()
    local viewers = storage.funnel_viewers
    if not viewers or next(viewers) == nil then return end
    for player_index, funnel_id in pairs(viewers) do
        local player = game.get_player(player_index)
        local pair = storage.funnels and storage.funnels[funnel_id]
        if player and pair and pair.funnel and pair.funnel.valid
           and player.opened == pair.crafter then
            update_charge_panel(player, pair.funnel)
        else
            viewers[player_index] = nil
        end
    end
end

-- ─── Ticking ─────────────────────────────────────────────────────────────────

local function tick_funnel(pair)
    local funnel = pair.funnel
    if funnel.energy >= THRESHOLD then
        local input = pair.crafter.get_inventory(defines.inventory.crafter_input)
        -- Only one token at a time: if the last one hasn't been consumed yet (crafter
        -- busy or output full), keep draining and try again on the next fill.
        if input and input.get_item_count(TOKEN_NAME) == 0
           and input.insert({name = TOKEN_NAME, count = 1}) == 1 then
            funnel.energy = 0
            return
        end
    end
    funnel.energy = math.max(0, funnel.energy - DRAIN_PER_TICK)
end

function fulgora.on_tick_1()
    ensure_init()
    for id, pair in pairs(storage.funnels) do
        if not (pair.funnel and pair.funnel.valid) then
            -- Funnel destroyed (died, or removed without an event): spill and remove the crafter.
            if pair.crafter and pair.crafter.valid then
                empty_crafter(pair.crafter, nil)
                pair.crafter.destroy()
            end
            storage.funnels[id] = nil
        else
            if not (pair.crafter and pair.crafter.valid) then
                pair.crafter = attach_crafter(pair.funnel)
            end
            if pair.crafter then tick_funnel(pair) end
        end
    end
end

return fulgora
