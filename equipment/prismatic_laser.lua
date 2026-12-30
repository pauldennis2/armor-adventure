-- Prismatic Lance: choosing its damage type (prototypes: prototypes/prismatic_laser.lua).
--
-- Right-clicking it in an equipment grid opens a small window with a drop-down. Picking a
-- damage type swaps the equipment for that type's version, in place. Runs on clicks only;
-- the engine does the firing. The choice is the equipment in the grid, so taking it out
-- goes back to laser.

local armor     = require("lib.armor")
local prismatic = require("lib.prismatic")

local M = {}

local FRAME    = "armor-adventure-prismatic-frame"
local DROPDOWN = "armor-adventure-prismatic-element"
local CLOSE    = "armor-adventure-prismatic-close"

-- The grid of whatever the player has open (armor item, Warpotron), or nil.
local function opened_grid(player)
  local opened = player.opened
  if not opened or type(opened) ~= "userdata" and type(opened) ~= "table" then return nil end
  if opened.object_name == "LuaEquipmentGrid" then return opened end
  local ok, grid = pcall(function() return opened.grid end)  -- not every type has one
  return ok and grid or nil
end

local function find_in(grid, name)
  if not (grid and grid.valid) then return nil end
  for _, eq in pairs(grid.equipment) do
    if eq.name == name then return eq, grid end
  end
  return nil
end

-- The equipment called `name` in the opened grid, else in the worn armor; and its grid.
local function find(player, name)
  local eq, grid = find_in(opened_grid(player), name)
  if eq then return eq, grid end
  return find_in(armor.worn_grid(player), name)
end

-- Swaps `eq` for another damage type's version, keeping position, quality and energy.
local function swap(grid, eq, new_name)
  local position, quality, energy = eq.position, eq.quality.name, eq.energy
  grid.take({equipment = eq})
  local new = grid.put({name = new_name, position = position, quality = quality})
  if new and new.valid then new.energy = math.min(energy, new.max_energy) end
end

function M.close(player)
  local frame = player.gui.screen[FRAME]
  if frame then frame.destroy() end
end

-- Right-click in an equipment grid (the input is shared with the personal beacon).
function M.on_open_input(event)
  local sp = event.selected_prototype
  local index = sp and sp.base_type == "equipment" and prismatic.INDEX[sp.name]
  if not index then return end
  local player = game.get_player(event.player_index)
  if not (player and find(player, sp.name)) then return end
  M.close(player)

  -- Not made player.opened: that would close the armor window.
  local frame = player.gui.screen.add({type = "frame", name = FRAME, direction = "vertical",
                                       tags = {equipment = sp.name}})
  local bar = frame.add({type = "flow", direction = "horizontal"})
  bar.drag_target = frame
  bar.add({type = "label", caption = {"item-name." .. prismatic.EQUIP}, style = "frame_title",
           ignored_by_interaction = true})
  local filler = bar.add({type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true})
  filler.style.horizontally_stretchable = true
  filler.style.height = 24
  bar.add({type = "sprite-button", name = CLOSE, sprite = "utility/close", style = "frame_action_button"})

  local items = {}
  for i, element in ipairs(prismatic.ELEMENTS) do items[i] = {"damage-type-name." .. element.type} end
  local row = frame.add({type = "flow", direction = "horizontal"})
  row.style.vertical_align = "center"
  row.add({type = "label", caption = {"armor-adventure.prismatic-damage-type"}})
  row.add({type = "drop-down", name = DROPDOWN, items = items, selected_index = index})

  local at = event.cursor_display_location
  if at then frame.location = at else frame.force_auto_center() end
  frame.bring_to_front()
end

function M.on_gui_selection_state_changed(event)
  local element = event.element
  if not (element and element.valid and element.name == DROPDOWN) then return end
  local player = game.get_player(event.player_index)
  local frame  = player.gui.screen[FRAME]
  local choice = prismatic.ELEMENTS[element.selected_index]
  if not (frame and choice) then return end
  local current  = frame.tags.equipment
  local eq, grid = find(player, current)
  if not eq then  -- taken out since the window opened
    M.close(player)
    return
  end
  if choice.name == current then return end
  swap(grid, eq, choice.name)
  frame.tags = {equipment = choice.name}
end

-- Returns true if the click was ours.
function M.on_gui_click(player, element)
  if not (element and element.valid and element.name == CLOSE) then return false end
  M.close(player)
  return true
end

return M
