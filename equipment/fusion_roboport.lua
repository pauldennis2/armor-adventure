-- Personal Fusion Roboport (Vesta) — runtime. Prototypes and design: prototypes/fusion_roboport.lua.
--
-- While the equipment is worn, the player gets BOT_COUNT of our fusion bots only while
-- there is construction work to do. Once a second (M.on_tick_60, called from control.lua):
--   * Work in the player's construction area (ghosts, deconstruction or upgrade marks,
--     item requests): top up to BOT_COUNT, counting bots in the inventory and bots out
--     working, so bots destroyed by enemies come back.
--   * No work, and all our bots are back in the inventory: take them away.
--   * No work, but bots still out: wait for them to come home.
--   * Our bots in the main inventory get their spoil timer reset.
-- Unequip: remove our bots from the inventory and destroy any that are out. Death: destroy
-- the ones that are out; the ones in the inventory go to the corpse and spoil there.
-- Our bot item spoils into nothing SPOIL_TICKS after its last refresh, so bots moved to a
-- chest or a base roboport vanish within 30 s.
--
-- Work is detected the way bots would find it: entities in the construction area of the
-- character's logistic cell. The fusion roboport has no area of its own, so this is the
-- area of the player's other personal roboports; without one there is never any work.
-- Jobs the bots can't do (e.g. a ghost whose item isn't in the inventory) still count, so
-- the bots stay out of the inventory only once the area is clear.
--
-- Cost per wearing player, once a second: up to three count_entities_filtered calls with
-- limit = 1 over the construction area (they stop at the first hit), and one pass over the
-- main inventory. Nothing for players who don't wear it.

local M = {}

local EQUIP       = "personal-fusion-roboport-equipment"
local BOT         = "personal-fusion-construction-robot"
local BOT_COUNT   = 5
local SPOIL_TICKS = 30 * 60   -- must match BOT_SPOIL_TICKS in prototypes/fusion_roboport.lua

local ACTIVE = script.active_mods["skewer_planet_vesta"] ~= nil

-- Entity types that are themselves a construction job.
local JOB_TYPES = {"entity-ghost", "tile-ghost", "item-request-proxy", "deconstructible-tile-proxy"}

local function wearing(player)
    if not player.character then return false end
    local inv = player.get_inventory(defines.inventory.character_armor)
    local armor = inv and inv[1]
    if not (armor and armor.valid_for_read and armor.grid) then return false end
    for _, eq in pairs(armor.grid.equipment) do
        if eq.name == EQUIP then return true end
    end
    return false
end

local function wearers()
    storage.fusion_bot_wearers = storage.fusion_bot_wearers or {}
    return storage.fusion_bot_wearers
end

-- Our bots currently flying for this player's personal network.
local function deployed_bots(player)
    local list = {}
    local net = player.character and player.character.logistic_network
    if net then
        for _, bot in pairs(net.construction_robots) do
            if bot.valid and bot.name == BOT then list[#list + 1] = bot end
        end
    end
    return list
end

-- Is there construction work in the player's personal construction area?
local function has_work(player)
    local character = player.character
    local cell = character and character.logistic_cell
    if not cell then return false end
    local r = cell.construction_radius
    if not r or r <= 0 then return false end
    local p = character.position
    local area = {{p.x - r, p.y - r}, {p.x + r, p.y + r}}
    local surface = character.surface
    local force = player.force
    return surface.count_entities_filtered({area = area, force = force, type = JOB_TYPES, limit = 1}) > 0
        or surface.count_entities_filtered({area = area, to_be_deconstructed = true, limit = 1}) > 0
        or surface.count_entities_filtered({area = area, force = force, to_be_upgraded = true, limit = 1}) > 0
end

local function refresh_spoil(player)
    local inv = player.get_main_inventory()
    if not inv then return end
    local fresh_until = game.tick + SPOIL_TICKS
    for i = 1, #inv do
        local stack = inv[i]
        if stack.valid_for_read and stack.name == BOT then
            stack.spoil_tick = fresh_until
        end
    end
end

-- Our bot item has no quality variants that we create, so a plain-name count is enough.
local function remove_inventory_bots(player)
    local inv = player.get_main_inventory()
    if not inv then return end
    local n = inv.get_item_count(BOT)
    if n > 0 then inv.remove({name = BOT, count = n}) end
end

local function take_away(player)
    for _, bot in ipairs(deployed_bots(player)) do bot.destroy() end
    remove_inventory_bots(player)
end

local function update(player)
    local out = #deployed_bots(player)
    if has_work(player) then
        local inv = player.get_main_inventory()
        local have = out + (inv and inv.get_item_count(BOT) or 0)
        if inv and have < BOT_COUNT then inv.insert({name = BOT, count = BOT_COUNT - have}) end
        refresh_spoil(player)
    elseif out == 0 then
        remove_inventory_bots(player)
    else
        refresh_spoil(player)
    end
end

-- Equip / unequip / respawn / surface change.
function M.sync(player)
    if not ACTIVE or not (player and player.valid) then return end
    if wearing(player) then
        wearers()[player.index] = true
        update(player)
    elseif wearers()[player.index] then
        wearers()[player.index] = nil
        take_away(player)
    end
end

function M.on_tick_60()
    local w = storage.fusion_bot_wearers
    if not w or not next(w) then return end
    for player_index in pairs(w) do
        local player = game.get_player(player_index)
        if player and wearing(player) then
            update(player)
        else
            w[player_index] = nil
            if player then take_away(player) end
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
            for _, bot in ipairs(deployed_bots(player)) do bot.destroy() end
        end
    end)
end

return M
