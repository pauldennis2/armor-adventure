-- Quest system dispatcher.
-- on_nth_tick(59) is registered dynamically via M.refresh(), called whenever
-- the relevant game state changes (surface change, research, mod load).
--
-- Split-party rule: if any two players are simultaneously on different quest
-- surfaces, all quest handlers are disabled. Quests are cooperative — one
-- planet at a time.

local HAS_CASTRA   = script.active_mods["castra-prime"]    ~= nil
local HAS_MOSHINE  = script.active_mods["Moshine"]         ~= nil
local HAS_PANGLIA  = script.active_mods["panglia_planet"]  ~= nil
local HAS_RABBASCA = script.active_mods["planet-rabbasca"] ~= nil and require("features").rabbasca
local HAS_TENEBRIS = script.active_mods["tenebris-prime"]  ~= nil

local aquilo   = require("quests.aquilo")
local fulgora  = require("quests.fulgora")
local gleba    = require("quests.gleba")
local nauvis   = require("quests.nauvis")
local vulcanus = require("quests.vulcanus")
local castra   = HAS_CASTRA   and require("quests.castra")   or nil
local moshine  = HAS_MOSHINE  and require("quests.moshine")  or nil
local panglia  = HAS_PANGLIA  and require("quests.panglia")  or nil
local rabbasca = HAS_RABBASCA and require("quests.rabbasca") or nil
local tenebris = HAS_TENEBRIS and require("quests.tenebris") or nil
local promethium_spider = require("equipment.promethium_spider")
local promethium_warpotron = require("equipment.promethium_warpotron")
local void_exposure     = require("equipment.void_exposure")

local M = {}

-- Always-on handler: call every quest module's tick-59 function unconditionally.
-- Each module guards its own work with early-return when nothing is active, so
-- this is safe and cheap when quests are idle.
--
-- Previously the handler was registered dynamically only when a player was present
-- on the relevant planet surface (UPS-friendly, see git history). That approach
-- breaks when surface-change events are suppressed (e.g. bunnyhop engine), so we
-- run all modules unconditionally until a more robust trigger is available.
local function make_always_handler()
    return function()
        aquilo.on_tick_59()
        nauvis.on_tick_59()
        gleba.on_tick_59()
        if castra  then castra.on_tick_59()  end
        if panglia then panglia.on_tick_59() end
        if tenebris then tenebris.on_tick_59() end
    end
end

-- Called from control.lua whenever state that affects quest activation changes.
local function refresh()
    script.on_nth_tick(59, make_always_handler())
    storage.active_quest_surface = "active"
    gleba.rescan_harvesters()
end

function M.refresh()
    refresh()
end

-- ─── Hooks called from control.lua (which owns these events) ─────────────────

-- Entity GUI opened. Returns true if a quest module handled it.
function M.on_gui_opened(player, entity)
    if entity.name == "massive-lightning-collector" then
        fulgora.on_opened(player, entity)
        return true
    end
    if aquilo.on_gui_opened(player, entity) then return true end
    return rabbasca ~= nil and rabbasca.on_gui_opened(player, entity)
end

function M.on_gui_click(player, element_name)
    aquilo.on_gui_click(player, element_name)
    if rabbasca then rabbasca.on_gui_click(player, element_name) end
end

function M.on_gui_closed(event)
    local element = event.element
    if element then
        -- Our one-button frames: destroy on E/Esc.
        local n = element.name
        if aquilo.GUI_FRAMES[n] or (rabbasca and rabbasca.GUI_FRAMES[n]) then
            if element.valid then element.destroy() end
        end
        return
    end
    if event.gui_type ~= defines.gui_type.entity or not event.entity then return end
    local entity = event.entity
    if not entity.valid then return end
    local player = game.get_player(event.player_index)
    if entity.name == "massive-lightning-funnel-crafter" then
        fulgora.on_gui_closed(player, entity)
    else
        aquilo.on_entity_gui_closed(player, entity)
    end
end

function M.on_configuration_changed()
    -- Migrate puzzle state and initial signals for existing depot surfaces.
    if game.surfaces["aquilo-fulgoran-depot"] then
        aquilo.migrate_depot_puzzles()
        aquilo.place_unobtanium_key()  -- depots made before the key existed
    end
end

function M.on_player_changed_surface(player)
    if player.surface.name == "aquilo-fulgoran-depot" then
        aquilo.rebuild_depot_renders()
    end
end

-- Vault shield drain for players inside the Rabbasca tunnel surface.
function M.on_tick_60()
    if rabbasca then rabbasca.on_tick_60() end
end

function M.on_chunk_generated(event)
    if rabbasca then rabbasca.on_chunk_generated(event) end
end

-- Clicks on a Massive Lightning Funnel. Lightning attractors have no GUI, so no
-- on_gui_opened fires for them; these inputs stand in for the hidden crafter instead.
--   left-click: insert held modules, else open the crafter's GUI
--   ctrl-click: insert held modules, else (empty hand) take the gems
local function funnel_clicked(event, open_gui)
    local sel = event.selected_prototype
    if not (sel and sel.name == "massive-lightning-collector") then return end
    local player = game.get_player(event.player_index)
    if not player then return end
    local entity = player.selected
    if not (entity and entity.valid and entity.name == "massive-lightning-collector") then return end
    if not player.can_reach_entity(entity) then return end
    if fulgora.insert_cursor_modules(player, entity) then return end
    if open_gui then fulgora.on_opened(player, entity) else fulgora.take_output(player, entity) end
end

script.on_event("armor-adventure-open-gui",      function(event) funnel_clicked(event, true)  end)
script.on_event("armor-adventure-fast-transfer", function(event) funnel_clicked(event, false) end)

-- Re-register tick 59 on every game load (game is nil here; closures are valid).
script.on_load(function()
    script.on_nth_tick(59, make_always_handler())
end)

-- Lightning funnels: drain every tick (funnels are registered via the built events below).
-- Nauvis emitter: charge every 60 ticks, attract biters every 300 ticks.
-- NOTE: each interval has one combined handler — on_nth_tick(N, fn) replaces the
-- previous registration for that N, so all callers for a given interval are merged here.
script.on_nth_tick(1, function()
    fulgora.on_tick_1()
    if castra then castra.on_tick_smf() end
end)
script.on_nth_tick(20, function()
    gleba.on_tick_follow()
    fulgora.on_tick_gui()
    if castra then castra.on_tick_laser() end
end)
-- on_nth_tick(60) is owned by control.lua, which calls M.on_tick_60().
if castra then
    script.on_nth_tick(3600, function() castra.on_tick_3600() end)
end

-- Train-rotation detection for Moshine motion-data recipes (every 3 ticks = 20/s).
-- High frequency needed because the target train completes multiple laps per second;
-- combined with distance-adaptive sampling in moshine.lua this stays cheap.
-- on_nth_tick(3) is owned by control.lua, which calls this.
function M.on_tick_3()
    if moshine then moshine.on_tick_3() end
end

-- Script trigger effects (mind control hit, tesla turret damage).
script.on_event(defines.events.on_script_trigger_effect, function(event)
    gleba.on_script_trigger_effect(event)
    if panglia then panglia.on_script_trigger_effect(event) end
end)


-- NOTE: script.on_event replaces the previous handler for the same event id, so
-- all built/mined handlers MUST be merged into a single registration per event type
-- (the same rule that applies to on_nth_tick). One combined filter + dispatch here.
local BUILT_FILTER = {
    {filter = "name", name = "harvester"},
    {filter = "name", name = "pheromone-emitter"},
    {filter = "name", name = "aquilo-elevator-shaft"},
    {filter = "name", name = "massive-lightning-collector"},
}
for _, name in ipairs(promethium_spider.NAMES) do  -- not a quest: equipment registry
    table.insert(BUILT_FILTER, {filter = "name", name = name})
end
if HAS_RABBASCA then
    table.insert(BUILT_FILTER, {filter = "name", name = "vault-entry-portal"})
end
-- Not a quest: machines that could make void energy (equipment/void_exposure.lua registry).
for _, f in ipairs(void_exposure.built_filter()) do table.insert(BUILT_FILTER, f) end

local function on_entity_built(event)
    local entity = event.entity or event.destination  -- on_entity_cloned has destination
    if not (entity and entity.valid) then return end
    local name = entity.name
    void_exposure.on_built(entity)
    if     promethium_spider.is_spider_name(name) then promethium_spider.on_grid_changed(entity)
    elseif name == "harvester"             then gleba.register_harvester(event.entity)
    elseif name == "pheromone-emitter"     then nauvis.register_emitter(event.entity, event.player_index)
    elseif name == "aquilo-elevator-shaft" then aquilo.register_elevator(event.entity); refresh()
    elseif name == "massive-lightning-collector" then fulgora.register(event.entity)
    elseif name == "vault-entry-portal" and rabbasca then
        local player = event.player_index and game.players[event.player_index]
        if event.entity.surface.name ~= "rabbasca" then
            -- Wrong surface: refund the item and bail out
            if player then
                player.insert({name = "vault-entry-pass", count = 1, quality = event.entity.quality})
                player.print("[color=#FF6666]The vault portal only functions on Rabbasca.[/color]")
            end
        else
            if player then
                local quality_name = event.entity.quality and event.entity.quality.name or "normal"
                rabbasca.enter_tunnel(player, quality_name, event.entity.surface, event.entity.position)
            end
        end
        if event.entity.valid then event.entity.destroy() end
    end
end
script.on_event(defines.events.on_built_entity,       on_entity_built, BUILT_FILTER)
script.on_event(defines.events.on_robot_built_entity, on_entity_built, BUILT_FILTER)
script.on_event(defines.events.script_raised_built,   on_entity_built, BUILT_FILTER)
-- Only the void-energy registry needs these (platform hub construction, script revives,
-- clones); the quest entities can't be built that way, and on_built ignores everything else.
local VOID_FILTER = void_exposure.built_filter()
if #VOID_FILTER > 0 then
    script.on_event(defines.events.on_space_platform_built_entity, on_entity_built, VOID_FILTER)
    script.on_event(defines.events.script_raised_revive,           on_entity_built, VOID_FILTER)
    script.on_event(defines.events.on_entity_cloned,               on_entity_built, VOID_FILTER)
end

local MINED_FILTER = {
    {filter = "name", name = "harvester"},
    {filter = "name", name = "pheromone-emitter"},
    {filter = "name", name = "aquilo-elevator-shaft"},
    {filter = "name", name = "massive-lightning-collector"},
    {filter = "name", name = "gigantoid-remains"},
}
if HAS_CASTRA then
    table.insert(MINED_FILTER, {filter = "name", name = "simulac-core-remains"})
end
if HAS_RABBASCA then
    table.insert(MINED_FILTER, {filter = "name", name = "ancient-rabbits-foote"})
end
if HAS_TENEBRIS then
    table.insert(MINED_FILTER, {filter = "name", name = "centipede-corpse"})
end
local function on_entity_mined(event)
    local name = event.entity.name
    if     name == "harvester"             then gleba.unregister_harvester(event.entity)
    elseif name == "pheromone-emitter"     then nauvis.unregister_emitter(event.entity)
    elseif name == "aquilo-elevator-shaft" then aquilo.unregister_elevator(event.entity); refresh()
    elseif name == "massive-lightning-collector" then fulgora.on_removed(event)
    elseif name == "simulac-core-remains" and castra then
        local player      = event.player_index and game.players[event.player_index]
        local core_quality = storage.simulac_pending_core_quality
        storage.simulac_pending_core_quality = nil
        if player and core_quality then
            local inserted = player.insert({name = "simulac-data-tap-filled", quality = core_quality, count = 1})
            if inserted == 0 then
                player.surface.spill_item_stack{position = player.position,
                    stack = {name = "simulac-data-tap-filled", quality = core_quality, count = 1}, enable_looted = true}
            end
            player.print({"armor-adventure.simulac-tap-filled"})
        end
    elseif name == "gigantoid-remains" then
        nauvis.on_remains_mined(event)
    elseif name == "centipede-corpse" and tenebris then
        tenebris.on_corpse_mined(event)
    elseif name == "ancient-rabbits-foote" then
        local player = event.player_index and game.players[event.player_index]
        if player then
            local ret = storage.vault_tunnel_return and storage.vault_tunnel_return[player.index]
            local quality_name = ret and ret.quality or "normal"
            local inserted = player.insert({name = "ancient-rabbits-foote", count = 1, quality = quality_name})
            if inserted == 0 then
                player.surface.spill_item_stack{position = player.position, stack = {name = "ancient-rabbits-foote", count = 1, quality = quality_name}, enable_looted = true}
            end
            player.print("[color=#FFD700]You've claimed the vault's prize. The path to the Warp Pylon is now open.[/color]")
        end
    end
end
script.on_event(defines.events.on_player_mined_entity, on_entity_mined, MINED_FILTER)
script.on_event(defines.events.on_robot_mined_entity,  on_entity_mined, MINED_FILTER)
script.on_event(defines.events.script_raised_destroy,  on_entity_mined, MINED_FILTER)

-- Entity died: dispatch to the module that owns each entity name.
local entity_died_filter = {
    {filter = "name", name = "harvester"},
    {filter = "name", name = "big-demolisher"},
    {filter = "name", name = "pheromone-emitter"},
    {filter = "name", name = "gigantoid-spitter"},
    {filter = "name", name = "aquilo-elevator-shaft"},
}
for _, name in ipairs(promethium_spider.NAMES) do  -- frees the Unobtanium Core slot
    table.insert(entity_died_filter, {filter = "name", name = name})
end
if HAS_CASTRA then
    table.insert(entity_died_filter, {filter = "name", name = "data-collector"})
    table.insert(entity_died_filter, {filter = "name", name = "simulac-commander"})
    table.insert(entity_died_filter, {filter = "name", name = "simulac-mobile-fortress"})
end
if HAS_RABBASCA then
    table.insert(entity_died_filter, {filter = "name", name = "gun-turret"})
    table.insert(entity_died_filter, {filter = "name", name = "vault-laser-turret"})
end

-- Not a quest: the Promethium Warpotron's defense mode hears of the player's losses. The
-- filter is on the dead entity's own force, so enemy deaths don't come through; robots,
-- the commonest losses, are left out too ("and" binds tighter than "or").
if promethium_warpotron.ACTIVE then
    table.insert(entity_died_filter, {filter = "force", force = "player"})
    for _, kind in ipairs({"construction-robot", "logistic-robot", "combat-robot"}) do
        table.insert(entity_died_filter, {filter = "type", type = kind, invert = true, mode = "and"})
    end
end

script.on_event(defines.events.on_entity_died, function(event)
    promethium_warpotron.on_loss(event)
    local name = event.entity.name
    if promethium_spider.is_spider_name(name) then
        promethium_spider.on_spider_died(event.entity)
    elseif name == "harvester" then
        gleba.on_entity_died(event)
    elseif name == "big-demolisher" then
        vulcanus.on_big_demolisher_died(event.entity)
    elseif name == "pheromone-emitter" then
        nauvis.on_emitter_destroyed(event.entity)
    elseif name == "aquilo-elevator-shaft" then
        aquilo.unregister_elevator(event.entity)
        refresh()
    elseif name == "gigantoid-spitter" then
        nauvis.on_gigantoid_died(event.entity)
    elseif castra and (name == "data-collector" or name == "simulac-commander" or name == "simulac-mobile-fortress") then
        castra.on_entity_died(event)
    elseif (name == "gun-turret" or name == "vault-laser-turret") and rabbasca then
        rabbasca.on_turret_died(event.entity)
    end
end, entity_died_filter)

return M
