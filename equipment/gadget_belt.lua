-- Gadget Belt (prototypes: prototypes/gadget_belt.lua). Native belt immunity; script adds
-- the inventory slots and keeps the internal buffer full so it never needs grid power.
--
-- storage.gadget_belt_slots records how many slots we added to each character, so only
-- the difference is applied and other mods' inventory modifiers are left alone (same
-- pattern as the forge's crafting bonus). Runs on armor/equipment events only.

local M = {}

M.EQUIP = "gadget-belt-equipment"
-- 1.5 × what a toolbelt of the same quality gives (the engine scales the toolbelt's
-- bonus with quality), rounded up: 15 at normal.
local TOOLBELT = "toolbelt-equipment"
local FACTOR = 1.5

local function slot_bonus(quality)
  local toolbelt = prototypes.equipment[TOOLBELT]
  local base = toolbelt and toolbelt.get_inventory_bonus(quality) or 10
  return math.ceil(base * FACTOR)
end

function M.sync(player)
  if not (player and player.valid and player.character and player.character.valid) then return end
  storage.gadget_belt_slots = storage.gadget_belt_slots or {}
  local prev = storage.gadget_belt_slots[player.index] or 0
  local current = 0
  local inv = player.character.get_inventory(defines.inventory.character_armor)
  local worn = inv and inv[1]
  if worn and worn.valid_for_read and worn.grid then
    for _, eq in pairs(worn.grid.equipment) do
      if eq.name == M.EQUIP then
        current = slot_bonus(eq.quality)  -- unique equipment: at most one counts
        eq.energy = eq.max_energy     -- "no power": top up the 1 W draw's buffer
      end
    end
  end
  local delta = current - prev
  if delta ~= 0 then
    player.character.character_inventory_slots_bonus =
      math.max(0, player.character.character_inventory_slots_bonus + delta)
    storage.gadget_belt_slots[player.index] = current
  end
end

-- A new character starts with no bonus: forget what we added and reapply from the grid.
function M.on_respawned(player)
  if storage.gadget_belt_slots then storage.gadget_belt_slots[player.index] = nil end
  M.sync(player)
end

return M
