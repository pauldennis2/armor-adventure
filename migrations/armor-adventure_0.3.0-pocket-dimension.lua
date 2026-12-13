-- 0.3.0: the pocket dimension techs are no longer hidden. A tech's enabled flag is kept in
-- the save, so saves made while they were hidden still have them disabled.
for _, force in pairs(game.forces) do
  for _, name in pairs({"pocket-dimension", "pocket-dimension-roboport"}) do
    local tech = force.technologies[name]
    if tech then tech.enabled = true end
  end
end
