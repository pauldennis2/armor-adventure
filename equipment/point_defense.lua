-- Point Laser Defense: shoots down enemy rockets and other guided projectiles before they
-- land, for the Promethium Armor's wearer and the Promethium Spidertron / Warpotron ("the
-- host"). Prototypes: prototypes/battle_equipment.lua.
-- Hidden for now (features.lua): it is meant for our own planet-lumos mod, as a miniaturized
-- turret; a general technology in the meantime.
--
-- Turrets can't target projectiles, so script finds them in flight and removes them: they
-- vanish without going off. Each shot takes energy and a recharge time, so a big enough salvo
-- gets through. A Promethium Core of its quality or better in the same grid gives it a second
-- laser: two projectiles per shot.
--
-- UPS: hosts are looked at every 30 ticks (one grid read and one nearest-enemy search each,
-- only when they carry the equipment). The search for projectiles, every 3 ticks (a rocket
-- crosses about 1.5 tiles in that time), only runs while an enemy is within THREAT_RANGE.
--
-- storage.point_defense: unit_number -> {entity, equipment, core (bool), until_tick, ready
--   (tick)}, only hosts with an enemy around.

local armor             = require("lib.armor")
local promethium_core   = require("equipment.promethium_core")
local promethium_spider = require("equipment.promethium_spider")

local M = {}

local EQUIP        = "point-laser-defense-equipment"
local THREAT_RANGE = 60
local SHOT_ENERGY  = 1e6   -- J, per projectile
local BEAM         = "point-laser-beam"

-- Quality level: normal 0 ... legendary 5.
local function range(level) return 10 + 2 * math.min(level, 4) end      -- 10/12/14/16/18
local function recharge(level) return 30 - 3 * math.min(level, 5) end   -- ticks: 30 ... 15

-- What it shoots at: the projectiles with these in their name, whichever mod they are from.
-- Not every projectile: many are only visual effects, or parts of an explosion.
local PATTERNS = {"rocket", "missile", "strafer%-projectile"}
local TARGETS = {}
for name in pairs(prototypes.get_entity_filtered({{filter = "type", type = "projectile"}})) do
  for _, pattern in ipairs(PATTERNS) do
    if name:find(pattern) and not name:find("^capture%-robot") then
      TARGETS[#TARGETS + 1] = name
      break
    end
  end
end

local function check_host(entity, grid)
  local equipment
  local core = promethium_core.lent_level(entity)  -- a Warpotron's driver lends theirs
  for _, eq in pairs(grid.equipment) do
    if eq.name == EQUIP then equipment = eq
    elseif eq.name == promethium_core.EQUIP then core = math.max(core or 0, eq.quality.level) end
  end
  if not equipment then return end
  if not entity.surface.find_nearest_enemy({position = entity.position, max_distance = THREAT_RANGE, force = entity.force}) then
    return
  end
  storage.point_defense = storage.point_defense or {}
  local id  = entity.unit_number
  local old = storage.point_defense[id]
  storage.point_defense[id] = {
    entity = entity, equipment = equipment, core = core ~= nil and core >= equipment.quality.level,
    until_tick = game.tick + 120, ready = old and old.ready or 0,
  }
end

function M.on_tick_30()
  for _, player in pairs(game.players) do
    local character = player.character
    local grid = character and armor.worn_grid(player)
    if grid then check_host(character, grid) end
  end
  for _, spider in ipairs(promethium_spider.all()) do
    if spider.grid then check_host(spider, spider.grid) end
  end
end

local function shoot(entity, projectile)
  local surface, position = entity.surface, projectile.position
  surface.create_entity({
    name = BEAM, position = entity.position, force = entity.force, source = entity, target = position,
    duration = 10, source_offset = {0, entity.type == "character" and -1.3 or -3},
  })
  surface.create_entity({name = "explosion", position = position})
  projectile.destroy()
end

local function defend(host)
  local entity, equipment = host.entity, host.equipment
  local level, p = equipment.quality.level, entity.position
  local incoming = {}
  for _, projectile in pairs(entity.surface.find_entities_filtered({
    name = TARGETS, position = p, radius = range(level),
  })) do
    if projectile.force.is_enemy(entity.force) then
      local q = projectile.position
      incoming[#incoming + 1] = {projectile = projectile, distance = (q.x - p.x) ^ 2 + (q.y - p.y) ^ 2}
    end
  end
  if #incoming == 0 then return end
  table.sort(incoming, function(a, b) return a.distance < b.distance end)
  for i = 1, math.min(#incoming, host.core and 2 or 1) do
    if equipment.energy < SHOT_ENERGY then return end
    equipment.energy = equipment.energy - SHOT_ENERGY
    host.ready = game.tick + recharge(level)
    shoot(entity, incoming[i].projectile)
  end
end

function M.on_tick_3()
  local hosts = storage.point_defense
  if not (hosts and next(hosts)) then return end
  local tick = game.tick
  for id, host in pairs(hosts) do
    if tick > host.until_tick or not (host.entity.valid and host.equipment.valid) then
      hosts[id] = nil
    elseif tick >= host.ready then
      defend(host)
    end
  end
end

return M
