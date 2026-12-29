-- Personal Fusion Roboport (Vesta) — runtime. Prototypes and design: prototypes/fusion_roboport.lua.
--
-- While the equipment is worn, the player gets as many of our fusion bots as its robot capacity (by quality) only while
-- there is construction work to do. Once a second (M.on_tick_60, called from control.lua):
--   * Work in the player's construction area (ghosts, deconstruction or upgrade marks,
--     item requests): top up to the target, counting bots in the inventory and bots out
--     working, so bots destroyed by enemies come back.
--   * No work, and all our bots are back in the inventory: take them away.
--   * No work, but bots still out: wait for them to come home, at most 20 s.
--   * A bot that strayed too far from its host (outrun by a Warpotron) is recalled:
--     destroyed, its cargo handed to the host. See live_bots.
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
-- Only jobs the bots can do count: a ghost, upgrade or item request whose item isn't in
-- the inventory is ignored, so bots don't sit in the inventory waiting for it.
--
-- Cost per host, once a second: count_entities_filtered calls with limit = 1 over the
-- construction area (two, plus one per item quality carried that could build something), up
-- to three find_entities_filtered calls of at most MAX_CHECKED entities each (they stop at the
-- first doable job), one pass over the inventory, and a distance check per bot out (at most
-- 20). Players without it: one look through the worn armor's grid.

local M = {}

local EQUIP       = "personal-fusion-roboport-equipment"
local EQUIP_INTENSIFIED = EQUIP .. "-intensified"  -- swapped in by a worn Promethium Core
local BOT         = "personal-fusion-construction-robot"

local ACTIVE = script.active_mods["skewer_planet_vesta"] ~= nil

-- Tile ghosts, upgrades and item requests checked per kind, per second, before giving up.
-- (Entity ghosts have no such cap: see has_buildable_ghost.)
local MAX_CHECKED = 200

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
-- Everything is read from the character, not the player: in remote view (the map included)
-- the player's own inventories are the remote controller's empty ones, which looked like
-- the armor had been taken off.
local function player_host(player)
    local character = player.character
    if not (character and character.valid) then return nil end
    local armor_inv = character.get_inventory(defines.inventory.character_armor)
    local worn = armor_inv and armor_inv[1]
    return {
        entity = character,
        inv    = character.get_main_inventory(),
        grid   = worn and worn.valid_for_read and worn.grid or nil,
    }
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

-- Does the inventory hold what the bots would build `proto` (entity or tile) with, at
-- `quality`? Bots use the first item in items_to_place_this.
local function can_place(inv, proto, quality)
    local items = proto and proto.items_to_place_this
    local first = items and items[1]
    return first ~= nil and inv.get_item_count({name = first.name, quality = quality}) >= (first.count or 1)
end

local function tile_ghost_doable(inv, ghost)
    return can_place(inv, ghost.ghost_prototype, ghost.quality.name)
end

-- item name -> {{name = entity it builds, count = items needed}, ...}. Built once per load,
-- from prototypes only.
local built_from
local function get_built_from()
    if built_from then return built_from end
    built_from = {}
    for name, proto in pairs(prototypes.entity) do
        local items = proto.items_to_place_this
        local first = items and items[1]
        if first then
            local list = built_from[first.name] or {}
            built_from[first.name] = list
            list[#list + 1] = {name = name, count = first.count or 1}
        end
    end
    return built_from
end

-- Is there an entity ghost the inventory holds the items for? Asks the engine for ghosts of exactly
-- what the carried items build, instead of sampling ghosts: with a cap on the sample, a big
-- blueprint whose first ghosts lacked items hid the ones that could be built.
local function has_buildable_ghost(surface, area, force, inv)
    local map = get_built_from()
    local names = {}  -- quality -> ghost names
    for _, item in pairs(inv.get_contents()) do
        for _, built in ipairs(map[item.name] or {}) do
            if item.count >= built.count then
                local list = names[item.quality] or {}
                names[item.quality] = list
                list[#list + 1] = built.name
            end
        end
    end
    if not next(names) then return false end
    local ghosts = {area = area, force = force, type = "entity-ghost", limit = 1}
    if surface.count_entities_filtered(ghosts) == 0 then return false end
    for quality, list in pairs(names) do
        ghosts.ghost_name, ghosts.quality = list, quality
        if surface.count_entities_filtered(ghosts) > 0 then return true end
    end
    return false
end

local function upgrade_doable(inv, entity)
    local target, quality = entity.get_upgrade_target()
    return target ~= nil and can_place(inv, target, quality and quality.name or "normal")
end

local function proxy_doable(inv, proxy)
    if next(proxy.removal_plan or {}) then return true end  -- taking items out always works
    for _, req in pairs(proxy.item_requests or {}) do
        if inv.get_item_count({name = req.name, quality = req.quality}) > 0 then return true end
    end
    return false
end

-- Is any of these entities a job the bots can do?
local function any_doable(surface, filter, inv, doable)
    filter.limit = MAX_CHECKED
    for _, e in pairs(surface.find_entities_filtered(filter)) do
        if e.valid and doable(inv, e) then return true end
    end
    return false
end

-- Is there construction work the bots can actually do in the host's personal construction
-- area? Ghosts, upgrades and item requests only count if the inventory holds the items:
-- otherwise the bots would sit in the inventory with nothing to do (playtest 2026-12-17).
local function has_work(entity, inv)
    if not inv then return false end
    local cell = entity.logistic_cell
    if not cell then return false end
    local r = cell.construction_radius
    if not r or r <= 0 then return false end
    local p = entity.position
    local area = {{p.x - r, p.y - r}, {p.x + r, p.y + r}}
    local surface = entity.surface
    local force = entity.force
    return surface.count_entities_filtered({area = area, to_be_deconstructed = true, limit = 1}) > 0
        or surface.count_entities_filtered({area = area, force = force, type = "deconstructible-tile-proxy", limit = 1}) > 0
        or has_buildable_ghost(surface, area, force, inv)
        or any_doable(surface, {area = area, force = force, type = "tile-ghost"}, inv, tile_ghost_doable)
        or any_doable(surface, {area = area, force = force, to_be_upgraded = true}, inv, upgrade_doable)
        or any_doable(surface, {area = area, force = force, type = "item-request-proxy"}, inv, proxy_doable)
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
    if storage.fusion_bot_idle then storage.fusion_bot_idle[host.entity.unit_number] = nil end
end

-- Bots that can't make it home: the Promethium Warpotron outruns them (26 tiles/s), and
-- they used to keep flying for a minute or more, holding off the cleanup and counting
-- towards the target (playtest 2026-12-23). A bot farther than STRAY_FACTOR × the
-- construction radius from its host is stranded; once there is no work, the host waits
-- at most IDLE_GRACE_TICKS for the rest. Either way the bot is destroyed and what it
-- carries goes to the host's inventory, or onto the ground there if that is full.
local STRAY_FACTOR     = 2
local IDLE_GRACE_TICKS = 20 * 60

local function recall(bot, host)
    local cargo = bot.get_inventory(defines.inventory.robot_cargo)
    if cargo and host.inv then
        for i = 1, #cargo do
            local stack = cargo[i]
            if stack.valid_for_read then
                local inserted = host.inv.insert(stack)
                if inserted < stack.count then
                    host.entity.surface.spill_item_stack({position = host.entity.position,
                        stack = {name = stack.name, count = stack.count - inserted, quality = stack.quality.name},
                        enable_looted = true, allow_belts = false})
                end
            end
        end
    end
    bot.destroy()
end

-- The bots still out after recalling the stranded ones.
local function live_bots(host)
    local bots = deployed_bots(host.entity)
    local cell = host.entity.logistic_cell
    local r = cell and cell.construction_radius
    if not (r and r > 0) then return bots end
    local max_sq = (STRAY_FACTOR * r) ^ 2
    local p, kept = host.entity.position, {}
    for _, bot in ipairs(bots) do
        local b = bot.position
        if (b.x - p.x) ^ 2 + (b.y - p.y) ^ 2 > max_sq then recall(bot, host)
        else kept[#kept + 1] = bot end
    end
    return kept
end

-- Tick the host last had no work while bots were out (unit_number -> tick).
local function idle_since()
    storage.fusion_bot_idle = storage.fusion_bot_idle or {}
    return storage.fusion_bot_idle
end

local function update(host, state)  -- state: the roboport equipment (grid_state)
    local inv = host.inv
    local bots = live_bots(host)
    local out = #bots
    local id = host.entity.unit_number
    local working = has_work(host.entity, inv)
    if working or out == 0 then
        idle_since()[id] = nil
    else
        local since = idle_since()[id]
        if not since then
            idle_since()[id] = game.tick
        elseif game.tick - since >= IDLE_GRACE_TICKS then
            for _, bot in ipairs(bots) do recall(bot, host) end
            idle_since()[id] = nil
            out = 0
        end
    end
    if working then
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
-- No character (riding a cargo pod, for one) says nothing about the armor: the
-- registration stays as it is and on_tick_60 picks the player up once the character is
-- back. Dropping it here lost the player for good on landing (Carnova, 2026-12-19).
function M.sync(player)
    if not ACTIVE or not (player and player.valid) then return end
    local host = player_host(player)
    if not host then return end
    local state = grid_state(host.grid)
    if state then
        wearers()[player.index] = true
        update(host, state)
    elseif wearers()[player.index] then
        wearers()[player.index] = nil
        take_away(host)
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

-- A Promethium Warpotron is about to warp to another surface: its flying bots would stay
-- behind, cut off from their network. Destroy them; the ones in the trunk go along, and
-- the next update tops the count back up if there is work.
function M.before_spider_warp(spider)
    if not ACTIVE or not (spider and spider.valid) then return end
    for _, bot in ipairs(deployed_bots(spider)) do bot.destroy() end
end

function M.on_tick_60()
    -- Every player, not just registered wearers: a character can be swapped without an event
    -- we'd see (leaving a tiny body on Lumos), and a wearer missed once would stay missed.
    if ACTIVE then
        for _, player in pairs(game.connected_players) do M.sync(player) end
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
