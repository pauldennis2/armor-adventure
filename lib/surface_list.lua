-- Which of this mod's surfaces appear in the remote view surface list. Hidden per force.

local M = {}

local DEPOT_SURFACE_NAME = "aquilo-fulgoran-depot"
local POCKET_PATTERN     = "^pocket%-dimension%-%d+$"
-- Pocket Dimension Construction: until then there is nothing to do in there remotely.
local CONSTRUCTION_TECH  = "pocket-dimension-roboport"

-- The Aquilo depot is a quest location, so it is never listed. Pocket dimensions are listed
-- once the force can build in them.
function M.sync()
  for _, force in pairs(game.forces) do
    local tech = force.technologies[CONSTRUCTION_TECH]
    local can_build = tech ~= nil and tech.researched
    for _, surface in pairs(game.surfaces) do
      if surface.name == DEPOT_SURFACE_NAME then
        force.set_surface_hidden(surface, true)
      elseif surface.name:find(POCKET_PATTERN) then
        force.set_surface_hidden(surface, not can_build)
      end
    end
  end
end

function M.on_research_changed(research)
  if research.name == CONSTRUCTION_TECH then M.sync() end
end

return M
