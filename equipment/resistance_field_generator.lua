-- Resistance Field Generator, "the Juggernaut" (prototypes: prototypes/resistance_field_generator.lua).
--
-- Weakens crowd-control stickers on the wearer: a slow is made 10/20/30/40/50% weaker by
-- quality, +20 points with a Promethium Core of the generator's quality or better. Duration
-- is unchanged. A stun becomes a heavy slow. In a Promethium Spidertron / Warpotron grid it
-- protects the spider instead (vehicle slows included), with the core bonus only from a core
-- the Warpotron's driver wears.
--
-- Event-driven, no polling: data-final-fixes.lua sets trigger_created_entity on every
-- create-sticker effect that applies a CC sticker, so the engine raises
-- on_trigger_created_entity as each one lands. Sticker strength is fixed in the
-- prototype, so we swap the sticker for its weakened copy "<name>-cc-reduced-<pct>"
-- (also made in data-final-fixes) with the same remaining time. Because the original is
-- removed, a repeat hit creates a fresh original, which raises the event again; the old
-- copy is removed so copies never stack.
--
-- CC = a sticker that slows movement and deals no damage over time (fire is excluded, so
-- flamethrower turrets don't raise an event per burning biter). The list is the
-- "armor-adventure-cc-stickers" mod-data.

local armor           = require("lib.armor")
local promethium_core = require("equipment.promethium_core")

local M = {}

M.EQUIP = "resistance-field-generator-equipment"

-- Percent weaker, by quality level (legendary is level 5; nothing uses level 4 in Space Age).
local REDUCTION  = {[0] = 10, [1] = 20, [2] = 30, [3] = 40}
local MAX        = 50  -- legendary, and any modded quality above it
local CORE_BONUS = 20

local cc_stickers  -- name -> true, read once per load from mod-data

local function is_cc(name)
  if not cc_stickers then
    local md = prototypes.mod_data["armor-adventure-cc-stickers"]
    cc_stickers = md and md.data or {}
  end
  return cc_stickers[name]
end

-- player is nil for a spider: its grid can't hold a core, but a driver may lend one.
local function reduction_pct(target, player, quality)
  local pct = REDUCTION[quality.level] or MAX
  local boosted
  if player then boosted = promethium_core.boosts(player, quality)
  else boosted = promethium_core.driver_boosts(target, quality) end
  if boosted then pct = pct + CORE_BONUS end
  return pct
end

-- The generator protecting `target`, and the player whose core may boost it: a character's
-- worn armor, or a Promethium Spidertron / Warpotron's own grid.
local function find_generator(target)
  if target.type == "character" then
    local player = target.player
    return player and armor.find_equipment(player, M.EQUIP), player
  end
  if target.type == "spider-vehicle" then
    local grid = target.grid
    return grid and grid.find(M.EQUIP), nil
  end
  return nil, nil
end

function M.on_trigger_created_entity(event)
  local sticker = event.entity
  if not (sticker and sticker.valid and sticker.type == "sticker") then return end
  local base = sticker.name
  if not is_cc(base) then return end
  local target = sticker.sticked_to
  if not (target and target.valid) then return end
  local eq, player = find_generator(target)
  if not eq then return end

  local copy_name = base .. "-cc-reduced-" .. reduction_pct(target, player, eq.quality)
  if not prototypes.entity[copy_name] then return end

  local prefix = base .. "-cc-reduced-"
  for _, s in pairs(target.stickers or {}) do
    if s.valid and s.name:sub(1, #prefix) == prefix then s.destroy() end
  end
  local ttl = sticker.time_to_live
  local copy = target.surface.create_entity({name = copy_name, position = target.position, target = target})
  if copy then
    copy.time_to_live = ttl
    sticker.destroy()
  end
end

return M
