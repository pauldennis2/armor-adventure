-- Exploration mode: each quest tech starts hidden behind a "covered" stand-in, and is
-- revealed (the stand-in disabled) once all of its prerequisites are researched.

local M = {}

M.ENABLED = settings.startup["armor-adventure-exploration-mode"].value

-- Shadow (covered) tech -> real tech.
local COVERED_TECHS = {}
if M.ENABLED then
  COVERED_TECHS = {
    ["packable-forge-covered"]               = "packable-forge",
    ["armor-adventure-nauvis-covered"]       = "armor-adventure-nauvis",
    ["nauvis-defense-complete-covered"]      = "nauvis-defense-complete",
    ["big-demolisher-hunt-covered"]          = "big-demolisher-hunt",
    ["armor-adventure-vulcanus-covered"]     = "armor-adventure-vulcanus",
    ["armor-adventure-gleba-covered"]        = "armor-adventure-gleba",
    ["armor-adventure-fulgora-covered"]      = "armor-adventure-fulgora",
    ["armor-adventure-aquilo-covered"]       = "armor-adventure-aquilo",
    ["aquilo-scanning-complete-covered"]     = "aquilo-scanning-complete",
    ["cryo-core-acquired-covered"]           = "cryo-core-acquired",
    ["forge-promethium-armor-covered"]       = "forge-promethium-armor",
    ["dissection-analysis-complete-covered"] = "dissection-analysis-complete",
  }
  local mods = script.active_mods
  if mods["Moshine"] then
    COVERED_TECHS["magnetic-data-agitation-covered"] = "magnetic-data-agitation"
    COVERED_TECHS["personal-tesla-turret-covered"]   = "personal-tesla-turret"
  end
  if mods["panglia_planet"] then
    COVERED_TECHS["time-fracking-covered"]         = "time-fracking"
    COVERED_TECHS["personal-time-stopper-covered"] = "personal-time-stopper"
  end
  if mods["planet-rabbasca"] and require("features").rabbasca then
    COVERED_TECHS["personal-warp-pylon-covered"]      = "personal-warp-pylon"
    COVERED_TECHS["armor-adventure-rabbasca-covered"] = "armor-adventure-rabbasca"
    COVERED_TECHS["conquer-the-vault-covered"]        = "conquer-the-vault"
  end
  if mods["castra-prime"] then
    COVERED_TECHS["castra-simulac-investigation-covered"] = "castra-simulac-investigation"
    COVERED_TECHS["operation-data-tap-covered"]           = "operation-data-tap"
  end
  if false and mods["skewer_planet_vesta"] then  -- PFR hidden for 0.5.0 (no quest yet)
    COVERED_TECHS["personal-fusion-roboport-covered"] = "personal-fusion-roboport"
  end
  if mods["tenebris-prime"] then
    COVERED_TECHS["shadow-gem-covered"] = "shadow-gem"
  end
end

function M.reveal(force)
  if not M.ENABLED then return end
  for shadow_name, real_name in pairs(COVERED_TECHS) do
    local shadow = force.technologies[shadow_name]
    local real   = force.technologies[real_name]
    if shadow and real and shadow.enabled then
      local all_done = true
      for _, prereq_tech in pairs(real.prerequisites) do
        if not prereq_tech.researched then all_done = false; break end
      end
      if all_done or real.researched then
        real.enabled   = true
        shadow.enabled = false
      end
    end
  end
end

function M.reveal_all_forces()
  if not M.ENABLED then return end
  for _, force in pairs(game.forces) do M.reveal(force) end
end

return M
