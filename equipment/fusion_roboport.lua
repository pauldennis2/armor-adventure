-- Personal Fusion Roboport (Vesta) — runtime. Prototypes and design: prototypes/fusion_roboport.lua.
--
-- While the equipment is worn, the player gets as many of our fusion bots as its robot capacity (by quality) only while
-- there is construction work to do. Once a second (M.on_tick_60, called from control.lua):
--   * Work in the player's construction area (ghosts, deconstruction or upgrade marks,
--     item requests): top up to the target, counting bots in the inventory and bots out
--     working, so bots destroyed by enemies come back.
--   * No work, and all our bots are back in the inventory: take them away.
--   * No work, but bots still out: wait for them to come home.
--   * Our bots in the main inventory get their spoil timer reset.
-- Unequip: remove our bots from the inventory and destroy any that are out. Death: destroy
-- the ones that are out; the ones in the inventory go to the corpse and spoil there.
-- Our bot item spoils into nothing 30 s (prototype BOT_SPOIL_TICKS) after its last refresh, so bots moved to a
-- chest or a base roboport vanish within 30 s.
--
-- A Promethium Spidertron with the equipment in its grid works the same way, with the
-- spider's trunk as the inventory (storage.fusion_bot_spiders, unit_number -> entity).
-- A mined spider's trunk goes to the player's inventory, where the bots spoil unless that
-- player wears a fusion roboport; a destroyed spider's bots spoil wherever they land.
--
-- Work is detected the way bots would find it: entities in the construction area of the
-- host's logistic cell. The fusion roboport has no area of its own, so this is the
-- area of the host's other personal roboports; without one there is never any work.
-- Jobs the bots can't do (e.g. a ghost whose item isn't in the inventory) still count, so
-- the bots stay out of the inventory only once the area is clear.
--
-- Cost per host, once a second: up to three count_entities_filtered calls with limit = 1
-- over the construction area (they stop at the first hit), and one pass over the
-- inventory. Nothing for players or spiders without it.

local armor = require("lib.armor")

local M = {}

local EQUIP       = "personal-fusion-roboport-equipment"
local EQUIP_INTENSIFIED = EQUIP .. "-intensified"  -- swapped in by a worn Promethium Core
local BOT         = "personal-fusion-construction-robot"

local ACTIVE = script.active_mods["skewer_planet_vesta"] ~= nil

-- Entity types that are themselves a construction job.
local JOB_TYPES = {"entity-ghost", "tile-ghost", "item-request-proxy", "deconstructible-tile-proxy"}

-- The fusion roboport in the grid (normal or intensified), else nil.
local function grid_state(grid)
    if not grid then return nil end
    for _, eq in pairs(grid.equipment) do
        if eq.name == EQUIP or eq.name == EQUIP_INTENSIFIED then return eq end
    end
    return nil
end

-- How many bots this roboport hands out: exactly the robot capacity its tooltip shows.
-- The engine scales robot_limit by quality as floor(limit * (1 + 0.3 * level)), so base 4
-- gives 4/5/6/7/10 and the intensified copy (base 8) 8/10/12/15/20. Checked headless.
local function bot_target(eq)
    local base = eq.prototype.logistic_parameters.robot_limit
    return math.floor(base * (1 + 0.3 * eq.quality.level) + 1e-6)
end

-- A host is what carries the roboport: {entity = character or spider, inv = the
-- inventory the bots live in, grid = the grid the equipment sits in}.
local function player_host(player)
    local character = player.character
    if not (character and character.valid) then return nil end
    return {entity = character, inv = player.get_main_inventory(), grid = armor.worn_grid(player)}
end

local function spider_host(spider)
    if not (spider and spider.valid) then return nil end
    return {entity = spider, inv = spider.get_inventory(defines.inventory.spider_trunk), grid = spider.grid}
end

local function wearers()
    storage.fusion_bot_wearers = storage.fusion_bot_wearers or {}
    return storage.fusion_bot_wearers
end

local function spiders()
    storage.fusion_bot_spiders = storage.fusion_bot_spiders or {}
    return storage.fusion_bot_spiders
end

-- Our bots currently flying for this host's personal network.
local function deployed_bots(entity)
    local list = {}
    local net = entity and entity.valid and entity.logistic_network
    if net then
        for _, bot in pairs(net.construction_robots) do
            if bot.valid and bot.name == BOT then list[#list + 1] = bot end
        end
    end
    return list
end

-- Is there construction work in the host's personal construction area?
local function has_work(entity)
    local cell = entity.logistic_cell
    if not cell then return false end
    local r = cell.construction_radius
    if not r or r <= 0 then return false end
    local p = entity.position
    local area = {{p.x - r, p.y - r}, {p.x + r, p.y + r}}
    local surface = entity.surface
    local force = entity.force
    return surface.count_entities_filtered({area = area, force = force, type = JOB_TYPES, limit = 1}) > 0
        or surface.count_entities_filtered({area = area, to_be_deconstructed = true, limit = 1}) > 0
        or surface.count_entities_filtered({area = area, force = force, to_be_upgraded = true, limit = 1}) > 0
end

local function refresh_spoil(inv)
    if not inv then return end
    for i = 1, #inv do
        local stack = inv[i]
        if stack.valid_for_read and stack.name == BOT then
            -- Fresh. Not spoil_tick = tick + SPOIL_TICKS: the map's spoil-time setting can
            -- make that longer than allowed, which errors.
            stack.spoil_percent = 0
        end
    end
end

-- Our bot item has no quality variants that we create, so a plain-name count is enough.
local function remove_inventory_bots(inv)
    if not inv then return end
    local n = inv.get_item_count(BOT)
    if n > 0 then inv.remove({name = BOT, count = n}) end
end

local function take_away(host)
    for _, bot in ipairs(deployed_bots(host.entity)) do bot.destroy() end
    remove_inventory_bots(host.inv)
end

local function update(host, state)  -- state: the roboport equipment (grid_state)
    local inv = host.inv
    local out = #deployed_bots(host.entity)
    if has_work(host.entity) then
        local in_inv = inv and inv.get_item_count(BOT) or 0
        local have = out + in_inv
        -- A Promethium Core of this roboport's quality or better swaps in the intensified
        -- copy (double robot limit): give it double the bots.
        local target = bot_target(state)
        if inv and have < target then
            inv.insert({name = BOT, count = target - have})
        elseif inv and have > target and in_inv > 0 then
            -- Core removed: take back the extra bots that are home.
            inv.remove({name = BOT, count = math.min(in_inv, have - target)})
        end
        refresh_spoil(inv)
    elseif out == 0 then
        remove_inventory_bots(inv)
    else
        refresh_spoil(inv)
    end
end

-- Equip / unequip / respawn / surface change.
function M.sync(player)
    if not ACTIVE or not (player and player.valid) then return end
    local host = player_host(player)
    local state = host and grid_state(host.grid)
    if state then
        wearers()[player.index] = true
        update(host, state)
    elseif wearers()[player.index] then
        wearers()[player.index] = nil
        if host then take_away(host) end
    end
end

-- Equipment went in or out of a Promethium Spidertron's grid, or one was built.
function M.sync_spider(spider)
    if not ACTIVE or not (spider and spider.valid) then return end
    local host = spider_host(spider)
    local state = grid_state(host.grid)
    if state then
        spiders()[spider.unit_number] = spider
        update(host, state)
    elseif spiders()[spider.unit_number] then
        spiders()[spider.unit_number] = nil
        take_away(host)
    end
end

function M.on_tick_60()
    local w = storage.fusion_bot_wearers
    if w and next(w) then
        for player_index in pairs(w) do
            local player = game.get_player(player_index)
            local host = player and player_host(player)
            local state = host and grid_state(host.grid)
            if state then
                update(host, state)
            else
                w[player_index] = nil
                if host then take_away(host) end
            end
        end
    end

    local s = storage.fusion_bot_spiders
    if s and next(s) then
        for id, spider in pairs(s) do
            local host = spider_host(spider)
            local state = host and grid_state(host.grid)
            if state then
                update(host, state)
            else
                s[id] = nil
                if host then take_away(host) end
            end
        end
    end
end

if ACTIVE then
    -- On death the bots in the inventory go to the corpse and spoil there. The flying ones
    -- are destroyed here, while the character (and so its network) still exists.
    script.on_event(defines.events.on_pre_player_died, function(event)
        local player = game.get_player(event.player_index)
        if player and wearers()[player.index] then
            wearers()[player.index] = nil
            for _, bot in ipairs(deployed_bots(player.character)) do bot.destroy() end
        end
    end)
end

return M
