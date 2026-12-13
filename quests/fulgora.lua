-- Quest: Massive Lightning Funnel (Fulgora)
--
-- Mk 1 (massive-lightning-collector): a lightning attractor; when its buffer fills, a
-- gem is spilled on the ground.
-- Mk 2 (massive-lightning-funnel-mk2): an invisible assembling machine paired with a
-- hidden attractor on the same tiles (see prototypes/entity.lua). When the attractor's
-- buffer fills, a lightning-charge-token is inserted into the machine, which crafts the
-- gem into its output slot with normal module/beacon quality rolls.

local fulgora = {}

local MLC_NAME           = "massive-lightning-collector"
local MLF2_NAME          = "massive-lightning-funnel-mk2"
local MLF2_ATTRACTOR     = "massive-lightning-funnel-mk2-attractor"
local TOKEN_NAME         = "lightning-charge-token"
-- Trigger at 99% of the 1000 GJ buffer, not exactly 1000 GJ. Strikes arrive in 400 MJ
-- chunks (1000 MJ lightning x 0.4 efficiency) and we drain ~83 MJ/tick, so natural
-- charging can plateau just short of the exact cap while the GUI still shows "1 TJ".
local MLC_THRESHOLD      = 990e9
local MLC_DRAIN_RATE     = 5e9
local MLC_DRAIN_PER_TICK = MLC_DRAIN_RATE / 60

-- storage.mlc_entities: Mk 1 attractors, keyed by unit_number.
-- storage.mlf2_pairs:   Mk 2, keyed by machine unit_number -> {machine=, attractor=}.
-- Both are nil until the first scan (new game, or a save from before this tracking):
-- one full scan, then entities arrive only via register_*() from the built events.

local function attach_attractor(machine)
    local surface = machine.surface
    -- Reuse an attractor already on this spot (e.g. after a rescan) before creating one.
    local existing = surface.find_entities_filtered{name = MLF2_ATTRACTOR, position = machine.position, radius = 0.5}
    local attractor = existing[1] or surface.create_entity{
        name     = MLF2_ATTRACTOR,
        position = machine.position,
        force    = machine.force,
        quality  = machine.quality,
    }
    if attractor then attractor.destructible = false end
    return attractor
end

local function scan_all()
    storage.mlc_entities = storage.mlc_entities or {}
    storage.mlf2_pairs   = storage.mlf2_pairs or {}
    storage.mlc_entity   = nil  -- legacy single-entity field
    for _, surface in pairs(game.surfaces) do
        for _, e in pairs(surface.find_entities_filtered({name = MLC_NAME})) do
            storage.mlc_entities[e.unit_number] = e
        end
        for _, m in pairs(surface.find_entities_filtered({name = MLF2_NAME})) do
            storage.mlf2_pairs[m.unit_number] = {machine = m, attractor = attach_attractor(m)}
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

function fulgora.register_mlf2(machine)
    ensure_init()
    storage.mlf2_pairs[machine.unit_number] = {machine = machine, attractor = attach_attractor(machine)}
end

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
    local attractor = pair.attractor
    if attractor.energy >= MLC_THRESHOLD then
        local input = pair.machine.get_inventory(defines.inventory.crafter_input)
        -- Only one token at a time: if the last one hasn't been consumed yet (machine
        -- busy or output full), keep draining and try again on the next fill.
        if input and input.get_item_count(TOKEN_NAME) == 0
           and input.insert({name = TOKEN_NAME, count = 1}) == 1 then
            attractor.energy = 0
            return
        end
    end
    drain(attractor)
end

function fulgora.on_tick_1()
    ensure_init()
    for id, entity in pairs(storage.mlc_entities) do
        if entity.valid then tick_mk1(entity) else storage.mlc_entities[id] = nil end
    end
    for id, pair in pairs(storage.mlf2_pairs) do
        if not pair.machine.valid then
            -- Machine mined/destroyed: its attractor goes with it.
            if pair.attractor and pair.attractor.valid then pair.attractor.destroy() end
            storage.mlf2_pairs[id] = nil
        else
            if not (pair.attractor and pair.attractor.valid) then
                pair.attractor = attach_attractor(pair.machine)
            end
            if pair.attractor then tick_mk2(pair) end
        end
    end
end

return fulgora
