-- Tenebris Prime: Shadow Goggles and Shadow Gems (prototypes: prototypes/tenebris.lua).
--
-- * Mining centipede remains while wearing Shadow Goggles adds a Shadow Gem to the loot.
--   The first one completes the scripted "shadow-gem" research trigger.
-- * While a player wears the goggles on Tenebris, centipede heads and remains near them get
--   an extra light that only that player sees, so they stand out through the goggles'
--   darkening. Refreshed once a second from quests.lua's tick-59 handler.
--   Cost: two narrow find_entities_filtered calls (radius LIGHT_RADIUS) per second, per
--   player who is on Tenebris wearing the goggles; nothing otherwise.

local GOGGLES_EQUIP = "shadow-goggles-equipment"
local GEM           = "shadow-gem"
local GEM_TECH      = "shadow-gem"
local CORPSE        = "centipede-corpse"
local SURFACE       = "tenebris"

local LIGHT_RADIUS  = 48
local LIGHT_COLOR   = {r = 0.3, g = 1, b = 0.85}
local HEAD_LIGHT    = {scale = 8, intensity = 0.9}
local CORPSE_LIGHT  = {scale = 4, intensity = 0.7}

local tenebris = {}

local function wearing_goggles(player)
    local inv   = player.get_inventory(defines.inventory.character_armor)
    local armor = inv and inv[1]
    if not (armor and armor.valid_for_read and armor.grid) then return false end
    return armor.grid.find(GOGGLES_EQUIP) ~= nil
end

-- Mined event for centipede-corpse (dispatched from quests.lua). Robot and script removals
-- carry no player and no loot buffer.
function tenebris.on_corpse_mined(event)
    if not (event.player_index and event.buffer) then return end
    local player = game.get_player(event.player_index)
    if not (player and wearing_goggles(player)) then return end

    event.buffer.insert({name = GEM, count = 1})

    local tech = player.force.technologies[GEM_TECH]
    if tech and not tech.researched then
        player.force.script_trigger_research(GEM_TECH)
        player.print({"armor-adventure.shadow-gem-found"})
    end
end

local function clear_lights(player_index)
    local lights = storage.shadow_lights and storage.shadow_lights[player_index]
    if not lights then return end
    for _, light in pairs(lights) do
        if light.valid then light.destroy() end
    end
    storage.shadow_lights[player_index] = nil
end

local function add_light(lights, player, entity, params)
    lights[#lights + 1] = rendering.draw_light({
        sprite    = "utility/light_medium",
        target    = entity,
        surface   = entity.surface,
        scale     = params.scale,
        intensity = params.intensity,
        color     = LIGHT_COLOR,
        players   = {player},
    })
end

function tenebris.on_tick_59()
    storage.shadow_lights = storage.shadow_lights or {}
    for _, player in pairs(game.players) do
        clear_lights(player.index)
        local character = player.character
        if not (character and character.valid and character.surface.name == SURFACE
                and wearing_goggles(player)) then
            goto continue
        end

        local lights  = {}
        local surface = character.surface
        local pos     = character.position
        for _, corpse in pairs(surface.find_entities_filtered({position = pos, radius = LIGHT_RADIUS, name = CORPSE})) do
            add_light(lights, player, corpse, CORPSE_LIGHT)
        end
        for _, unit in pairs(surface.find_entities_filtered({position = pos, radius = LIGHT_RADIUS, type = "segmented-unit"})) do
            if unit.name:find("^centipede%-head%-") then
                add_light(lights, player, unit, HEAD_LIGHT)
            end
        end
        storage.shadow_lights[player.index] = lights

        ::continue::
    end
end

return tenebris
