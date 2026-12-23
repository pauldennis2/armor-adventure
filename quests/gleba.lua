-- Quest: Gleba (Mind Control, Harvester, Personal Tesla Turret)

local promethium_spider = require("equipment.promethium_spider")

local gleba = {}

local HARVESTER_RANGE  = 10
local HP_PER_PART      = 1000

local DART_QUALITY_MULTIPLIER = {
    normal    = 1,
    uncommon  = 2,
    rare      = 3,
    epic      = 4,
    legendary = 5,
}

local TESLA_PRIMARY_DAMAGE = {
    normal    = 25,
    uncommon  = 75,
    rare      = 150,
    epic      = 225,
    legendary = 400,
}
local TESLA_CHAIN_DAMAGE = {
    normal    = 2,
    uncommon  = 5,
    rare      = 15,
    epic      = 25,
    legendary = 75,
}

local TESLA_TURRETS = {
    ["personal-tesla-turret"]             = true,
    ["personal-tesla-turret-intensified"] = true,
}

local function grid_tesla_quality(grid)
    if not grid then return nil end
    for _, eq in ipairs(grid.equipment) do
        if TESLA_TURRETS[eq.name] then return eq.quality.name end
    end
end

-- Who fired the turret: returns the force, the entity credited with the damage (a
-- character or a Promethium Spidertron) and the turret's quality, or nil. Only shooters
-- on the target's surface count: damage() refuses a cause on another surface (crash on
-- Vesta, 2026-12-17: a spider fired while its owner stood on Nauvis).
local function get_tesla_source(event, surface)
    local function check_player(player)
        local character = player and player.character
        if not (character and character.valid and character.surface == surface) then return end
        local inv = player.get_inventory(defines.inventory.character_armor)
        local item = inv and inv[1]
        if not (item and item.valid_for_read) then return end
        local q = grid_tesla_quality(item.grid)
        if q then return player.force, character, q end
    end
    local function check_spider(spider)
        if not (spider and spider.valid and spider.surface == surface) then return end
        local q = grid_tesla_quality(spider.grid)
        if q then return spider.force, spider, q end
    end
    local function check_entity(entity)
        if not (entity and entity.valid) then return end
        if entity.type == "character" then return check_player(entity.player) end
        if promethium_spider.is_spider_name(entity.name) then return check_spider(entity) end
    end
    local f, c, q = check_entity(event.cause)
    if f then return f, c, q end
    f, c, q = check_entity(event.source_entity)
    if f then return f, c, q end
    -- The event didn't say (chain hits): a wearer or Promethium Spidertron on this surface.
    for _, player in pairs(game.connected_players) do
        f, c, q = check_player(player)
        if f then return f, c, q end
    end
    for _, spider in ipairs(promethium_spider.all()) do
        f, c, q = check_spider(spider)
        if f then return f, c, q end
    end
end

function gleba.on_script_trigger_effect(event)
    local id = event.effect_id

    if id == "mind-control-hit" then
        local target = event.target_entity
        if not target or not target.valid then return end
        if target.surface.name ~= "gleba" then return end
        if target.type ~= "unit" and target.type ~= "spider-unit" then return end
        if target.force.name ~= "enemy" then return end
        target.force = "neutral"
        if target.commandable then
            target.commandable.set_command{type = defines.command.wander, distraction = defines.distraction.none}
        end
        target.surface.create_entity({
            name     = "mind-control-haste-sticker",
            position = target.position,
            target   = target,
        })
        storage.mind_controlled = storage.mind_controlled or {}
        storage.mind_controlled[target.unit_number] = target
        local q_name = event.source_entity and event.source_entity.valid
                       and event.source_entity.quality and event.source_entity.quality.name
                       or "normal"
        storage.mc_quality = storage.mc_quality or {}
        storage.mc_quality[target.unit_number] = DART_QUALITY_MULTIPLIER[q_name] or 1
        rendering.draw_text{
            text          = "★ Mind Controlled",
            surface       = target.surface,
            target        = target,
            target_offset = {0, -2.5},
            color         = {r = 0.7, g = 0.2, b = 1.0},
            scale         = 1.2,
            alignment     = "center",
        }

    elseif id == "personal-tesla-turret-hit" or id == "personal-tesla-turret-chain-hit" then
        local target = event.target_entity
        if not (target and target.valid) then return end
        local force, cause, quality = get_tesla_source(event, target.surface)
        if not force then return end
        local dmg_table = (id == "personal-tesla-turret-hit") and TESLA_PRIMARY_DAMAGE or TESLA_CHAIN_DAMAGE
        -- Research: 20% of tesla damage bonuses, via the turret's own ammo category.
        local bonus = 1 + force.get_ammo_damage_modifier("personal-tesla")
        target.damage((dmg_table[quality] or dmg_table.normal) * bonus, force, "electric", cause)
    end
end

function gleba.register_harvester(entity)
    storage.harvesters   = storage.harvesters   or {}
    storage.harvester_hp = storage.harvester_hp or {}
    local uid = entity.unit_number
    storage.harvesters[uid]   = entity
    storage.harvester_hp[uid] = storage.harvester_hp[uid] or 0
    entity.set_recipe("pentapod-tissue-samples-from-biomass")
end

function gleba.unregister_harvester(entity)
    if not storage.harvesters then return end
    local uid = entity.unit_number
    storage.harvesters[uid] = nil
    if storage.harvester_hp then storage.harvester_hp[uid] = nil end
end

-- Scans all surfaces for placed harvesters and registers any that aren't tracked.
-- Called on configuration-changed to recover harvesters placed while scripts were inactive.
function gleba.rescan_harvesters()
    storage.harvesters   = storage.harvesters   or {}
    storage.harvester_hp = storage.harvester_hp or {}
    for _, surface in pairs(game.surfaces) do
        for _, entity in pairs(surface.find_entities_filtered{name = "harvester"}) do
            if entity.valid and not storage.harvesters[entity.unit_number] then
                gleba.register_harvester(entity)
            end
        end
    end
end

function gleba.on_tick_59()
    local mc = storage.mind_controlled

    -- Harvest pass: consume nearby mind-controlled units.
    local harvesters = storage.harvesters
    if harvesters and mc then
        for h_uid, harvester in pairs(harvesters) do
            if not harvester.valid then
                harvesters[h_uid] = nil
                if storage.harvester_hp then storage.harvester_hp[h_uid] = nil end
            elseif harvester.status == defines.entity_status.no_power
                or harvester.status == defines.entity_status.low_power then
                -- unpowered: skip
            else
                local hx, hy = harvester.position.x, harvester.position.y
                local r2     = HARVESTER_RANGE * HARVESTER_RANGE
                for m_uid, mc_entity in pairs(mc) do
                    if mc_entity.valid and mc_entity.surface == harvester.surface then
                        local dx = mc_entity.position.x - hx
                        local dy = mc_entity.position.y - hy
                        if dx*dx + dy*dy <= r2 then
                            local hp  = mc_entity.health
                            local mul = storage.mc_quality and storage.mc_quality[m_uid] or 1
                            mc_entity.die()
                            mc[m_uid] = nil
                            if storage.mc_quality then storage.mc_quality[m_uid] = nil end
                            storage.harvester_hp[h_uid] = (storage.harvester_hp[h_uid] or 0) + hp * mul
                            local biomass = math.floor(storage.harvester_hp[h_uid] / HP_PER_PART)
                            if biomass > 0 then
                                storage.harvester_hp[h_uid] = storage.harvester_hp[h_uid] % HP_PER_PART
                                local inv = harvester.get_inventory(defines.inventory.crafter_input)
                                if inv then inv.insert({name = "enemy-biomass", count = biomass}) end
                            end
                        end
                    end
                end
            end
        end
    end

end

-- Follow pass (every 20 ticks, from quests.lua): steer mind-controlled units toward the
-- nearest player. A new go_to_location is only issued when the unit has no command or
-- the player has moved more than FOLLOW_RETARGET tiles from the last destination —
-- re-issuing restarts pathfinding, so doing it on every pass makes units stutter.
-- Cost: one small loop over mind-controlled units (a handful at most).
local FOLLOW_STOP_DIST2     = 4 * 4   -- close enough: stop issuing commands
local FOLLOW_RETARGET_DIST2 = 3 * 3   -- player moved this far from last destination: retarget

function gleba.on_tick_follow()
    local mc = storage.mind_controlled
    if not mc or next(mc) == nil then return end
    storage.mc_follow_dest = storage.mc_follow_dest or {}
    local dests = storage.mc_follow_dest

    for uid, entity in pairs(mc) do
        if not entity.valid then
            mc[uid] = nil
            dests[uid] = nil
            if storage.mc_quality then storage.mc_quality[uid] = nil end
        else
            local nearest, dist2 = nil, math.huge
            for _, player in pairs(game.players) do
                if player.character and player.surface == entity.surface then
                    local dx = player.position.x - entity.position.x
                    local dy = player.position.y - entity.position.y
                    local d  = dx*dx + dy*dy
                    if d < dist2 then dist2 = d; nearest = player end
                end
            end
            local commandable = entity.commandable
            if nearest and dist2 > FOLLOW_STOP_DIST2 and commandable then
                local target = nearest.position
                local last   = dests[uid]
                local moved2 = last and ((target.x - last.x)^2 + (target.y - last.y)^2) or math.huge
                if moved2 > FOLLOW_RETARGET_DIST2 or not commandable.has_command then
                    commandable.set_command{
                        type           = defines.command.go_to_location,
                        destination    = target,
                        distraction    = defines.distraction.none,
                        pathfind_flags = {cache = false, prefer_straight_paths = true},
                    }
                    dests[uid] = {x = target.x, y = target.y}
                end
            end
        end
    end
end

function gleba.on_entity_died(event)
    local ent = event.entity

    if ent.name == "harvester" then
        gleba.unregister_harvester(ent)
    end
end

return gleba
