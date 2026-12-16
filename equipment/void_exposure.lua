-- Void exposure (prototypes: prototypes/void.lua). Sets the "void-exposure" surface
-- property on space platform surfaces: 1 while the platform is at least MIN_DISTANCE km
-- from the solar system edge on its way toward the Shattered Planet, or stopped there;
-- 0 otherwise.
--
-- The void energy recipe requires the property, but the engine only checks a recipe's
-- surface conditions when the recipe is set: a machine that already has it keeps running
-- after the platform leaves (tested headless). So on each 1 -> 0 change, script pauses the
-- machines on that platform making void energy (disabled_by_script, with a custom status)
-- and remembers them; on 0 -> 1 it unpauses them. A paused machine whose recipe is changed
-- to something else is unpaused at the next check.
--
-- Cost: once a second, one pass over every force's platforms (a handful) with a few field
-- reads each, plus one pass over the paused machines (few). A platform's machines are only
-- searched when its exposure changes, a few times per trip.

local M = {}

local CONNECTION   = "solar-system-edge-shattered-planet"
local EDGE         = "solar-system-edge"
local DESTINATION  = "shattered-planet"
local MIN_DISTANCE = 100000  -- km from the solar system edge
local PROPERTY     = "void-exposure"
local RECIPE       = "void-energy"

local function exposed(platform)
  local location = platform.space_location
  if location then return location.name == DESTINATION end
  local connection = platform.space_connection
  local distance   = platform.distance
  if not (connection and distance and connection.name == CONNECTION) then return false end
  local from_edge = (connection.from.name == EDGE) and distance or (1 - distance)
  return from_edge * connection.length >= MIN_DISTANCE
end

local function paused()
  storage.void_paused = storage.void_paused or {}
  return storage.void_paused
end

local function makes_void_energy(machine)
  local recipe = machine.get_recipe()
  return recipe ~= nil and recipe.name == RECIPE
end

local function unpause(id, machine)
  paused()[id] = nil
  if machine.valid then
    machine.disabled_by_script = false
    machine.custom_status = nil
  end
end

local function pause_surface(surface)
  for _, machine in pairs(surface.find_entities_filtered({type = "assembling-machine"})) do
    if makes_void_energy(machine) then
      machine.disabled_by_script = true
      machine.custom_status = {
        diode = defines.entity_status_diode.red,
        label = {"armor-adventure.void-out-of-reach"},
      }
      paused()[machine.unit_number] = machine
    end
  end
end

local function unpause_surface(surface)
  for id, machine in pairs(paused()) do
    if not machine.valid then paused()[id] = nil
    elseif machine.surface == surface then unpause(id, machine) end
  end
end

function M.on_tick_60()
  for _, force in pairs(game.forces) do
    for _, platform in pairs(force.platforms) do
      local surface = platform.valid and platform.surface
      if surface and surface.valid then
        local want = exposed(platform) and 1 or 0
        if surface.get_property(PROPERTY) ~= want then
          surface.set_property(PROPERTY, want)
          if want == 1 then unpause_surface(surface) else pause_surface(surface) end
        end
      end
    end
  end

  local p = storage.void_paused
  if p and next(p) then
    for id, machine in pairs(p) do
      if not machine.valid then p[id] = nil
      elseif not makes_void_energy(machine) then unpause(id, machine) end
    end
  end
end

return M
