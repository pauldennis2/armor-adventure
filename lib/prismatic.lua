-- Names shared by the data stage and the control stage for the Prismatic Lance
-- (prototypes/prismatic_laser.lua, equipment/prismatic_laser.lua): one equipment
-- prototype per damage type. The laser one is what the item places.

local M = {}

M.EQUIP = "prismatic-laser-equipment"

-- Drop-down order. beam: number of the Planet Crucible beam with this damage type's colour.
M.ELEMENTS = {
  {type = "laser",    beam = 1},
  {type = "impact",   beam = 0},
  {type = "acid",     beam = 2},
  {type = "fire",     beam = 3},
  {type = "electric", beam = 5},
  {type = "poison",   beam = 4},
}

M.INDEX = {}  -- equipment name -> index in ELEMENTS
for i, element in ipairs(M.ELEMENTS) do
  element.name = i == 1 and M.EQUIP or (M.EQUIP .. "-" .. element.type)
  M.INDEX[element.name] = i
end

return M
