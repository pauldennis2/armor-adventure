-- Prints where an entity is: its icon and name, the planet or platform, and a clickable
-- [gps] tag.
return function(player, entity)
  local p, surface = entity.position, entity.surface
  local where = surface.planet
    and {"", "[planet=" .. surface.planet.name .. "] ", surface.planet.prototype.localised_name}
    or (surface.localised_name or surface.name)
  player.print({"armor-adventure.locator-line", "[entity=" .. entity.name .. "]",
                entity.localised_name, where,
                string.format("[gps=%d,%d,%s]", math.floor(p.x), math.floor(p.y), surface.name)})
end
