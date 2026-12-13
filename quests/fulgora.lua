-- Quest: Massive Lightning Funnel (Fulgora)
--
-- Mk 1 (massive-lightning-collector): a lightning attractor; when its buffer fills, a
-- gem is spilled on the ground.
-- Mk 2 (massive-lightning-funnel-mk2): the same visible lightning attractor, paired with
-- a hidden assembling machine (…-mk2-crafter) on the same tiles (see prototypes/entity.lua).
-- When the funnel's buffer fills, a lightning-charge-token is inserted into the crafter,
-- which crafts the gem into its output slot with normal module/beacon quality rolls.
-- The crafter's module and output inventories are shown in a panel attached to the
-- funnel's own GUI.

local fulgora = {}

local MLC_NAME           = "massive-lightning-collector"
local MLF2_NAME          = "massive-lightning-funnel-mk2"
local MLF2_CRAFTER       = "massive-lightning-funnel-mk2-crafter"
local TOKEN_NAME         = "lightning-charge-token"
-- Trigger at 99% of the 1000 GJ buffer, not exactly 1000 GJ. Strikes arrive in 400 MJ
-- chunks (1000 MJ lightning x 0.4 efficiency) and we drain ~83 MJ/tick, so natural
-- charging can plateau just short of the exact cap while the GUI still shows "1 TJ".
local MLC_THRESHOLD      = 990e9
local MLC_DRAIN_RATE     = 5e9
local MLC_DRAIN_PER_TICK = MLC_DRAIN_RATE / 60

-- storage.mlc_entities: Mk 1 funnels, keyed by unit_number.
-- storage.mlf2_pairs:   Mk 2, keyed by funnel unit_number -> {funnel=, crafter=}.
-- Both are nil until the first scan (new game, or a save from before this tracking):
-- one full scan, then entities arrive only via register_*() from the built events.

-- ─── Mk 2 pairing ────────────────────────────────────────────────────────────

local function attach_crafter(funnel)
    local surface = funnel.surface
    -- Reuse a crafter already on this spot (e.g. after a rescan) before creating one.
    local existing = surface.find_entities_filtered{name = MLF2_CRAFTER, position = funnel.position, radius = 0.5}
    local crafter = existing[1] or surface.create_entity{
        name     = MLF2_CRAFTER,
        position = funnel.position,
        force    = funnel.force,
    }
    if crafter then crafter.destructible = false end
    return crafter
end

-- Moves the crafter's modules and gems into `buffer` (a mining result inventory) if
-- given; anything that doesn't fit, or everything when there is no buffer, is spilled.
local function empty_crafter(crafter, buffer)
    local invs = {crafter.get_module_inventory(), crafter.get_inventory(defines.inventory.crafter_output)}
    for _, inv in pairs(invs) do
        if inv then
            for i = 1, #inv do
                local stack = inv[i]
                if stack.valid_for_read then
                    local moved = buffer and buffer.insert(stack) or 0
                    if moved < stack.count then
                        stack.count = stack.count - moved
                        crafter.surface.spill_item_stack{position = crafter.position, stack = stack, enable_looted = true}
                    end
                    stack.clear()
                end
            end
        end
    end
end

local function scan_all()
    storage.mlc_entities = storage.mlc_entities or {}
    storage.mlf2_pairs   = storage.mlf2_pairs or {}
    storage.mlc_entity   = nil  -- legacy single-entity field
    for _, surface in pairs(game.surfaces) do
        for _, e in pairs(surface.find_entities_filtered({name = MLC_NAME})) do
            storage.mlc_entities[e.unit_number] = e
        end
        for _, f in pairs(surface.find_entities_filtered({name = MLF2_NAME})) do
            storage.mlf2_pairs[f.unit_number] = {funnel = f, crafter = attach_crafter(f)}
        end
    end
end

local function ensure_init()
    if not (storage.mlc_entities and storage.mlf2_pairs) then scan_all() end
end

function fulgora.register_mlc(entity)
    ensure_init()
    storage.mlc_entities[entity.unit_number] = entity
end

function fulgora.register_mlf2(funnel)
    ensure_init()
    storage.mlf2_pairs[funnel.unit_number] = {funnel = funnel, crafter = attach_crafter(funnel)}
end

local function get_pair(funnel)
    ensure_init()
    local pair = storage.mlf2_pairs[funnel.unit_number]
    if not pair then
        fulgora.register_mlf2(funnel)
        pair = storage.mlf2_pairs[funnel.unit_number]
    elseif not (pair.crafter and pair.crafter.valid) then
        pair.crafter = attach_crafter(funnel)
    end
    return pair
end

-- Called when a Mk 2 funnel is mined (player/robot, with event.buffer) or removed by
-- script (no buffer): hand back the crafter's modules and gems, then remove it.
function fulgora.on_mlf2_removed(event)
    if not storage.mlf2_pairs then return end
    local funnel = event.entity
    local pair = storage.mlf2_pairs[funnel.unit_number]
    if not pair then return end
    if pair.crafter and pair.crafter.valid then
        empty_crafter(pair.crafter, event.buffer)
        pair.crafter.destroy()
    end
    storage.mlf2_pairs[funnel.unit_number] = nil
end

-- ─── Mk 2 GUI panel ──────────────────────────────────────────────────────────
-- The panel is a relative GUI anchored to the funnel's own entity window and filtered
-- to the Mk 2 entity name. Which relative_gui_type a lightning attractor's window uses
-- isn't documented, so one panel is anchored to each plausible type; only the matching
-- one is ever displayed.

local PANEL_PREFIX = "aa_mlf2_panel_"
local ANCHOR_GUIS = {
    "accumulator_gui",
    "entity_with_energy_source_gui",
    "electric_energy_interface_gui",
    "generic_on_off_entity_gui",
}

local function add_inventory_widget(parent, name)
    return parent.add{
        type                        = "inventory",
        name                        = name,
        slots_per_row               = 4,
        handle_cursor_transfer      = true,
        handle_cursor_split         = true,
        handle_open_item            = false,
        handle_send_stack_to_trash  = false,
        handle_send_stacks_to_trash = false,
    }
end

local function ensure_panels(player)
    local relative = player.gui.relative
    for _, gui_name in pairs(ANCHOR_GUIS) do
        local gui_type = defines.relative_gui_type[gui_name]
        local frame_name = PANEL_PREFIX .. gui_name
        if gui_type and not relative[frame_name] then
            local frame = relative.add{
                type      = "frame",
                name      = frame_name,
                caption   = {"armor-adventure.mlf2-panel-title"},
                direction = "vertical",
                anchor    = {gui = gui_type, position = defines.relative_gui_position.right, name = MLF2_NAME},
            }
            local inner = frame.add{type = "frame", name = "inner", style = "inside_shallow_frame_with_padding", direction = "vertical"}
            inner.add{type = "label", caption = {"armor-adventure.mlf2-panel-modules"}, style = "caption_label"}
            add_inventory_widget(inner, "modules")
            inner.add{type = "label", caption = {"armor-adventure.mlf2-panel-output"}, style = "caption_label"}
            add_inventory_widget(inner, "output")
        end
    end
end

-- Called from control.lua's on_gui_opened when a player opens a Mk 2 funnel: point the
-- panel's inventory widgets at this funnel's crafter.
function fulgora.on_mlf2_opened(player, funnel)
    local pair = get_pair(funnel)
    local crafter = pair.crafter
    if not (crafter and crafter.valid) then return end
    ensure_panels(player)
    local modules = crafter.get_module_inventory()
    local output  = crafter.get_inventory(defines.inventory.crafter_output)
    for _, gui_name in pairs(ANCHOR_GUIS) do
        local frame = player.gui.relative[PANEL_PREFIX .. gui_name]
        if frame and frame.valid then
            frame.inner.modules.inventory = modules
            frame.inner.output.inventory  = output
        end
    end
end

-- ─── Ticking ─────────────────────────────────────────────────────────────────

local function drain(entity)
    entity.energy = math.max(0, entity.energy - MLC_DRAIN_PER_TICK)
end

local function tick_mk1(entity)
    if entity.energy >= MLC_THRESHOLD then
        local pos = entity.position
        entity.surface.spill_item_stack{
            position      = {
                x = pos.x + math.random(-4, 4),
                y = pos.y + math.random(-4, 4),
            },
            stack         = {name = "charged-lightning-gem", count = 1},
            enable_looted = true,
        }
        entity.energy = 0
        return
    end
    drain(entity)
end

local function tick_mk2(pair)
    local funnel = pair.funnel
    if funnel.energy >= MLC_THRESHOLD then
        local input = pair.crafter.get_inventory(defines.inventory.crafter_input)
        -- Only one token at a time: if the last one hasn't been consumed yet (crafter
        -- busy or output full), keep draining and try again on the next fill.
        if input and input.get_item_count(TOKEN_NAME) == 0
           and input.insert({name = TOKEN_NAME, count = 1}) == 1 then
            funnel.energy = 0
            return
        end
    end
    drain(funnel)
end

function fulgora.on_tick_1()
    ensure_init()
    for id, entity in pairs(storage.mlc_entities) do
        if entity.valid then tick_mk1(entity) else storage.mlc_entities[id] = nil end
    end
    for id, pair in pairs(storage.mlf2_pairs) do
        if not (pair.funnel and pair.funnel.valid) then
            -- Funnel destroyed (died, or removed without an event): spill and remove the crafter.
            if pair.crafter and pair.crafter.valid then
                empty_crafter(pair.crafter, nil)
                pair.crafter.destroy()
            end
            storage.mlf2_pairs[id] = nil
        else
            if not (pair.crafter and pair.crafter.valid) then
                pair.crafter = attach_crafter(pair.funnel)
            end
            if pair.crafter then tick_mk2(pair) end
        end
    end
end

return fulgora
