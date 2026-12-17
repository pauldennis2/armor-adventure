-- Perks of wearing the Promethium Armor itself (no equipment needed): the running-speed
-- tech bonus, the running spark trail, and the personal fridge.

local armor = require("lib.armor")

local M = {}

-- Tech effects apply to the whole force. When the armor is NOT worn, we apply
-- an equal and opposite penalty per-character so the net bonus is zero.
-- When the armor IS worn, no penalty — the player gets the full tech bonus.
local ARMOR_BONUSES = {
  {tech = "mech-armor-mk2-running-speed", prop = "character_running_speed_modifier", value = 1.0},
}

function M.sync_bonuses(player)
  if not player or not player.valid or not player.character then return end
  local wearing = armor.is_wearing_mk2(player)
  storage.mk2_penalties[player.index] = storage.mk2_penalties[player.index] or {}
  local penalties = storage.mk2_penalties[player.index]

  for _, bonus in pairs(ARMOR_BONUSES) do
    local should_penalize = armor.has_tech(player, bonus.tech) and not wearing
    local is_penalized = penalties[bonus.tech]

    if should_penalize and not is_penalized then
      player.character[bonus.prop] = player.character[bonus.prop] - bonus.value
      penalties[bonus.tech] = true
    elseif not should_penalize and is_penalized then
      player.character[bonus.prop] = player.character[bonus.prop] + bonus.value
      penalties[bonus.tech] = nil
    end
  end
end

-- Returns true if the finished research was one of the armor bonus techs.
function M.on_research_finished(research)
  for _, bonus in pairs(ARMOR_BONUSES) do
    if research.name == bonus.tech then
      for _, player in pairs(research.force.players) do
        M.sync_bonuses(player)
      end
      return true
    end
  end
  return false
end

-- Running Spark Trail -- DISABLED: control.lua no longer registers on_tick_4. Kept for reference.
-- Generates spark particles trailing from the player's feet when running with
-- the Mk2: Overcharged Actuators tech. Spark count scales with movement speed.

-- Each burst (prototypes/entity.lua: actuator-spark-burst) throws 6 large, glowing,
-- tailed sparks; a brief orange light under the feet makes the trail read at night too.
-- Cost per running wearer, every 4 ticks: 1-2 explosion entities and one short-lived light.
local SPARK_ENTITY    = "actuator-spark-burst"
local SPARK_THRESHOLD = 0.3  -- minimum dist per poll before sparks appear
local SPARK_MAX       = 2    -- max bursts per poll
local LIGHT_TICKS     = 8
local LIGHT_COLOR     = {r = 1, g = 0.6, b = 0.2}
-- TESTING: the Overcharged Actuators research is hidden, so the trail ignores it for now
-- and shows for anyone running in the Promethium Armor. Set true when the tech returns.
local SPARK_REQUIRES_TECH = false

function M.on_tick_4()
  storage.spark_last_pos = storage.spark_last_pos or {}
  for _, player in pairs(game.players) do
    if not player.character then goto continue end
    if not armor.is_wearing_mk2(player) then goto continue end
    if SPARK_REQUIRES_TECH and not armor.has_tech(player, "mech-armor-mk2-running-speed") then goto continue end

    -- Physical position: in map view, player.position is the camera, not the character.
    local pos  = player.physical_position
    local last = storage.spark_last_pos[player.index]
    storage.spark_last_pos[player.index] = {x = pos.x, y = pos.y}
    if not last then goto continue end

    local dx   = pos.x - last.x
    local dy   = pos.y - last.y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < SPARK_THRESHOLD then goto continue end

    local count = math.min(SPARK_MAX, math.max(1, math.floor(dist)))

    -- Unit vector pointing backward (opposite movement) for the trailing offset,
    -- and perpendicular vector for sideways spread.
    local nx     = -dx / dist
    local ny     = -dy / dist
    local px     = -ny
    local py     =  nx
    local surface = player.physical_surface
    for _ = 1, count do
      local spread = math.random() * 0.6 - 0.3
      local back   = 0.3 + math.random() * 0.4
      surface.create_entity({
        name     = SPARK_ENTITY,
        position = {
          x = pos.x + nx * back + px * spread,
          y = pos.y + ny * back + py * spread,
        },
      })
    end
    rendering.draw_light({
      sprite       = "utility/light_small",
      target       = {x = pos.x + nx * 0.4, y = pos.y + ny * 0.4},
      surface      = surface,
      scale        = 1.5,
      intensity    = 0.6,
      color        = LIGHT_COLOR,
      time_to_live = LIGHT_TICKS,
    })

    ::continue::
  end
end

-- Forget the last position, so a surface change doesn't read as a long run.
function M.reset_spark_trail(player)
  storage.spark_last_pos[player.index] = nil
end

-- Personal Fridge: give back 30 ticks of freshness every 60 ticks = 50% slower spoilage.
-- Written as spoil_percent, clamped at 0 (fresh): the engine refuses a spoil_tick beyond
-- a fresh item's, so near-fresh items (and fusion bots kept fresh by their own script)
-- would error. The item's full spoil time is read off the stack itself, so map spoil
-- settings and quality are already included.
local FRIDGE_TICKS = 30
function M.on_tick_60()
  local tick = game.tick
  for _, player in pairs(game.players) do
    if player.character
       and player.force.technologies["personal-fridge"].researched
       and armor.is_wearing_mk2(player)
    then
      local inv = player.get_main_inventory()
      if inv then
        for i = 1, #inv do
          local stack = inv[i]
          if stack.valid_for_read and stack.spoil_tick > 0 then
            local percent = stack.spoil_percent
            if percent > 0 and percent < 1 then
              local total = (stack.spoil_tick - tick) / (1 - percent)
              if total > 0 then
                stack.spoil_percent = math.max(0, percent - FRIDGE_TICKS / total)
              end
            end
          end
        end
      end
    end
  end
end

return M
