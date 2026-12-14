-- Personal Fusion Roboport (Vesta) — runtime. Prototypes and design: prototypes/fusion_roboport.lua.
--
-- While the equipment is worn, the player has BOT_COUNT of our fusion bots, kept in their
-- main inventory like normal personal-roboport bots:
--   * Equip: top up to BOT_COUNT (counting bots in the inventory and bots out working).
--   * Every REFRESH_TICKS: reset the spoil timer of our bots in the main inventory, and top
--     up again (so bots destroyed by enemies come back).
--   * Unequip / death: remove our bots from the inventory and destroy any that are out.
-- Our bot item spoils into nothing after a minute anywhere the script doesn't refresh it,
-- so bots moved to a chest or a base roboport vanish. A player can hold a few extra for up
-- to a minute by stashing bots and letting the top-up replace them; nothing lasts longer.
--
-- Cost: one pass over each wearing player's main inventory every REFRESH_TICKS.

local M = {}

local EQUIP         = "personal-fusion-roboport-equipment"
local BOT           = "personal-fusion-construction-robot"
local BOT_COUNT     = 5
local SPOIL_TICKS   = 60 * 60   -- must match BOT_SPOIL_TICKS in prototypes/fusion_roboport.lua
local REFRESH_TICKS = 600       -- 10 s: well inside the 1-minute spoil time

local ACTIVE = script.active_mods["skewer_planet_vesta"] ~= nil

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

-- Our bot item has no quality variants that we create, so a plain-name count is enough.
local function inventory_bots(player)
    local inv = player.get_main_inventory()
    return inv and inv.get_item_count(BOT) or 0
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

local function top_up(player)
    local have = inventory_bots(player) + #deployed_bots(player)
    if have < BOT_COUNT then
        local inv = player.get_main_inventory()
        if inv then inv.insert({name = BOT, count = BOT_COUNT - have}) end
    end
    refresh_spoil(player)
end

local function take_away(player)
    for _, bot in ipairs(deployed_bots(player)) do bot.destroy() end
    local inv = player.get_main_inventory()
    if inv then
        local n = inv.get_item_count(BOT)
        if n > 0 then inv.remove({name = BOT, count = n}) end
    end
end

function M.sync(player)
    if not ACTIVE or not (player and player.valid) then return end
    local was = wearers()[player.index]
    local now = wearing(player)
    if now then
        wearers()[player.index] = true
        top_up(player)
    elseif was then
        wearers()[player.index] = nil
        take_away(player)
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

    script.on_nth_tick(REFRESH_TICKS, function()
        local w = storage.fusion_bot_wearers
        if not w or not next(w) then return end
        for player_index in pairs(w) do
            local player = game.get_player(player_index)
            if player and wearing(player) then
                top_up(player)
            else
                w[player_index] = nil
                if player then take_away(player) end
            end
        end
    end)
end

return M
