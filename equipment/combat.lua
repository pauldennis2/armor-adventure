-- Combat equipment: regenerative plating's hit effect, the Bottled Fairy, and the
-- personal combat roboports.

local armor           = require("lib.armor")
local promethium_core = require("equipment.promethium_core")

local M = {}

-- Regenerative Plating Hit Effect --

local REGEN_HIT_THRESHOLD = 100

-- Bottled Fairy (proof of concept) --
-- A lethal hit on a character with a Bottled Fairy in its grid is undone: the character
-- is restored to full health and made invulnerable for FAIRY_INVULN_TICKS, and the fairy
-- is replaced in its slot by an Empty Bottle. Setting health above 0 inside
-- on_entity_damaged stops the death. Deaths that skip damage (script die(), surface
-- deletion) can't be caught.

local FAIRY_EQUIP        = "bottled-fairy-equipment"
local EMPTY_BOTTLE_EQUIP = "empty-bottle-equipment"
local FAIRY_INVULN_TICKS = 180  -- 3 s

local function try_fairy_save(character)
  local grid = character.grid
  if not grid then return false end
  local fairy  -- scan instead of grid.find: a bare name may only match normal quality
  for _, eq in pairs(grid.equipment) do
    if eq.name == FAIRY_EQUIP then fairy = eq break end
  end
  if not fairy then return false end

  local position = fairy.position
  local quality  = fairy.quality.name
  grid.take({equipment = fairy})
  grid.put({name = EMPTY_BOTTLE_EQUIP, position = position, quality = quality})

  character.health       = character.max_health
  character.destructible = false
  storage.fairy_invuln   = storage.fairy_invuln or {}
  storage.fairy_invuln[character.unit_number] = {
    character = character,
    expires   = game.tick + FAIRY_INVULN_TICKS,
  }

  local player = character.player
  if player then
    player.create_local_flying_text({text = {"armor-adventure.fairy-saved"}, create_at_cursor = false,
      position = character.position, color = {r = 1, g = 0.6, b = 0.9}})
    player.print({"armor-adventure.fairy-saved-detail"})
  end
  return true
end

-- Ends fairy invulnerability. Cheap no-op while nobody is invulnerable.
function M.on_tick_10()
  local invuln = storage.fairy_invuln
  if not invuln or not next(invuln) then return end
  local tick = game.tick
  for id, entry in pairs(invuln) do
    if not entry.character.valid then
      invuln[id] = nil
    elseif tick >= entry.expires then
      entry.character.destructible = true
      invuln[id] = nil
    end
  end
end

-- Registered with a character-type filter.
function M.on_entity_damaged(event)
  if event.final_health <= 0 and try_fairy_save(event.entity) then return end
  if event.final_damage_amount < REGEN_HIT_THRESHOLD then return end
  local player = event.entity.player
  if not player then return end
  if not armor.is_wearing_mk2(player) then return end
  if not (armor.find_equipment(player, "regenerative-plating")
          or armor.find_equipment(player, "regenerative-plating-intensified")) then return end
  local pos     = event.entity.position
  local surface = event.entity.surface
  for _ = 1, 4 do
    surface.create_entity({
      name     = "explosion",
      position = {
        x = pos.x + (math.random() * 3 - 1.5),
        y = pos.y + (math.random() * 3 - 1.5),
      },
    })
  end
end

-- Personal Combat Roboport --

local COMBAT_ROBOPORT_TECH    = "operation-data-tap"
local ROBOPORT_COOLDOWN_TICKS = 1800  -- 30s after a spawn
local ROBOPORT_RETRY_TICKS    = 300   -- 5s after a check that found nothing

-- Maps equipment name to the bot entity it spawns
local COMBAT_ROBOPORT_BOTS = {
  ["personal-combat-roboport"]            = "defender",
  ["personal-combat-roboport-distractor"] = "distractor",
  ["personal-combat-roboport-destroyer"]  = "destroyer",
}

local ROBOPORT_STATS = {
  normal    = {count = 2, range = 20, duration = 20 * 60},
  uncommon  = {count = 3, range = 26, duration = 26 * 60},
  rare      = {count = 4, range = 32, duration = 32 * 60},
  epic      = {count = 5, range = 38, duration = 38 * 60},
  legendary = {count = 7, range = 50, duration = 50 * 60},
}

-- A worn Promethium Core deploys 50% more drones, rounded up (legendary: 7 -> 11).
local CORE_DRONE_FACTOR = 1.5

local function spawn_bots(player, bot_name, quality_name)
  local surface = player.surface
  local stats   = ROBOPORT_STATS[quality_name] or ROBOPORT_STATS.normal
  local count   = stats.count
  if promethium_core.boosts(player, prototypes.quality[quality_name]) then count = math.ceil(count * CORE_DRONE_FACTOR) end
  for _ = 1, count do
    local pos = {
      x = player.position.x + math.random(-2, 2),
      y = player.position.y + math.random(-2, 2),
    }
    local robot = surface.create_entity({
      name = bot_name, position = pos, force = player.force, quality = quality_name,
    })
    if robot and robot.valid then
      robot.time_to_live = stats.duration
      robot.combat_robot_owner = player.character
    end
  end
end

-- Poll frequently so the roboport reacts quickly; cooldown is tracked in storage.
function M.on_tick_30()
  local tick = game.tick
  for _, player in pairs(game.players) do
    if not player.character then goto continue end
    if not armor.has_tech(player, COMBAT_ROBOPORT_TECH) then goto continue end

    local grid = armor.worn_grid(player)
    if not grid then goto continue end

    local next_check = storage.roboport_cooldowns[player.index]
    if not next_check then goto continue end

    for _, equipment in pairs(grid.equipment) do
      local bot_name = COMBAT_ROBOPORT_BOTS[equipment.name]
      if not bot_name then goto next_eq end

      if tick < (next_check[equipment.name] or 0) then goto next_eq end

      local quality_name  = equipment.quality.name
      local stats         = ROBOPORT_STATS[quality_name] or ROBOPORT_STATS.normal
      local nearest_enemy = player.surface.find_nearest_enemy({
        position     = player.position,
        max_distance = stats.range,
        force        = player.force,
      })
      if nearest_enemy then
        spawn_bots(player, bot_name, quality_name)
        next_check[equipment.name] = tick + ROBOPORT_COOLDOWN_TICKS
      else
        next_check[equipment.name] = tick + ROBOPORT_RETRY_TICKS
      end

      ::next_eq::
    end

    ::continue::
  end
end

return M
