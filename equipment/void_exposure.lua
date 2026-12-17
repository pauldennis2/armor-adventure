-- Void exposure (prototypes: prototypes/void.lua). Void energy can be chosen in any machine
-- on any surface that allows the recipe (no gravity, no pressure: space platforms, and
-- e.g. Factorissimo's space factory floors), but only runs while its platform is at least
-- MIN_DISTANCE km from the solar system edge on its way toward the Shattered Planet, or
-- stopped there. A machine inside a Factorissimo building follows the platform the
-- building stands on (through nested buildings); one with no platform never runs.
--
-- Registry, not searching: every machine that could make void energy on such a surface is
-- remembered in storage.void_candidates (filled by one full scan the first time it's
-- needed, and on configuration change; kept up by the built events, quests/quests.lua).
-- Once a second each candidate's recipe is read; those set to void energy are paused
-- (disabled_by_script, with a status that says why) or unpaused to match their platform.
-- There is no recipe-changed event, so the per-second read is what catches recipes set by
-- hand, paste, blueprint or circuit.
--
-- Cost: once a second, one get_recipe per candidate (chemistry-capable machines in space,
-- usually tens). Machines inside Factorissimo buildings need remote calls (~0.45 ms each)
-- to find their platform, so the building chain is cached until a building in it is gone.
-- The full scan (one find_entities_filtered per space surface) runs only
-- at load: searching every second cost ~63 ms per second on a large save (2026-12-17).

local M = {}

local CONNECTION   = "solar-system-edge-shattered-planet"
local EDGE         = "solar-system-edge"
local DESTINATION  = "shattered-planet"
local MIN_DISTANCE = 100000  -- km from the solar system edge
local RECIPE       = "void-energy"
local MAX_NESTING  = 8       -- Factorissimo buildings inside buildings
local NO_ROUTE_RETRY = 60 * 60  -- ticks before looking again for a machine with no platform

local function exposed(platform)
  if not (platform and platform.valid) then return false end
  local location = platform.space_location
  if location then return location.name == DESTINATION end
  local connection = platform.space_connection
  local distance   = platform.distance
  if not (connection and distance and connection.name == CONNECTION) then return false end
  local from_edge = (connection.from.name == EDGE) and distance or (1 - distance)
  return from_edge * connection.length >= MIN_DISTANCE
end

-- The Factorissimo buildings a machine sits inside, innermost first (empty on a platform
-- itself), or nil if they don't lead to a platform. Remote calls are expensive (~0.45 ms:
-- the whole factory record is copied across), so callers cache the result.
local function building_chain(surface, position)
  local chain = {}
  for _ = 1, MAX_NESTING do
    if surface.platform then return chain end
    local api = remote.interfaces["factorissimo"]
    if not (api and api.find_surrounding_factory) then return nil end
    local factory = remote.call("factorissimo", "find_surrounding_factory", surface, position)
    local building = factory and factory.building
    if not (building and building.valid) then return nil end
    chain[#chain + 1] = building
    surface, position = building.surface, building.position
  end
  return nil
end

local function routes()
  storage.void_routes = storage.void_routes or {}
  return storage.void_routes
end

-- The platform a machine is on, through any Factorissimo buildings; nil if none. The
-- building chain is cached per machine and looked up again only once a building in it
-- is gone (picked up and moved, or destroyed).
local function platform_of(id, machine)
  local surface = machine.surface
  if surface.platform then return surface.platform end
  local route = routes()[id]
  if route and route.chain then
    for _, building in ipairs(route.chain) do
      if not building.valid then route = nil; break end
    end
  elseif route and game.tick >= route.retry then
    route = nil  -- no platform last time: look again now and then, not every second
  end
  if not route then
    local chain = building_chain(surface, machine.position)
    route = chain and {chain = chain} or {retry = game.tick + NO_ROUTE_RETRY}
    routes()[id] = route
  end
  local outer = route.chain and route.chain[#route.chain]
  return outer and outer.surface.platform or nil
end

-- Names of the machines that can make void energy (read once per load): list and set.
local machine_list, machine_set
local function void_machines()
  if not machine_list then
    machine_list, machine_set = {}, {}
    local recipe = prototypes.recipe[RECIPE]
    local wanted = {}
    for _, c in pairs(recipe and recipe.categories or {}) do wanted[c] = true end
    for name, proto in pairs(prototypes.get_entity_filtered({{filter = "type", type = "assembling-machine"}})) do
      for category in pairs(proto.crafting_categories or {}) do
        if wanted[category] then
          machine_list[#machine_list + 1] = name
          machine_set[name] = true
          break
        end
      end
    end
  end
  return machine_list, machine_set
end

-- Built-event filter entries for the machines above (quests/quests.lua merges them in).
function M.built_filter()
  local filter = {}
  for _, name in ipairs((void_machines())) do filter[#filter + 1] = {filter = "name", name = name} end
  return filter
end

local function is_space(surface)
  return surface.get_property("gravity") == 0 and surface.get_property("pressure") == 0
end

local function paused()
  storage.void_paused = storage.void_paused or {}
  return storage.void_paused
end

-- Full scan: every candidate machine on every space surface. Load-time only.
local function rescan()
  local list = void_machines()
  local candidates = {}
  if #list > 0 then
    for _, surface in pairs(game.surfaces) do
      if is_space(surface) then
        for _, machine in pairs(surface.find_entities_filtered({name = list})) do
          candidates[machine.unit_number] = machine
        end
      end
    end
  end
  storage.void_candidates = candidates
end

local function candidates()
  if not storage.void_candidates then rescan() end
  return storage.void_candidates
end

function M.rescan() rescan() end

-- A machine was built, revived or cloned (any surface; only space ones are kept).
function M.on_built(entity)
  local _, set = void_machines()
  if set[entity.name] and entity.unit_number and is_space(entity.surface) then
    candidates()[entity.unit_number] = entity
  end
end

local function pause(id, machine)
  if paused()[id] then return end
  machine.disabled_by_script = true
  machine.custom_status = {
    diode = defines.entity_status_diode.red,
    label = {"armor-adventure.void-out-of-reach"},
  }
  paused()[id] = machine
end

local function unpause(id, machine)
  paused()[id] = nil
  if machine.valid then
    machine.disabled_by_script = false
    machine.custom_status = nil
  end
end

function M.on_tick_60()
  local list = candidates()
  for id, machine in pairs(list) do
    if not machine.valid then
      list[id] = nil
      paused()[id] = nil
      routes()[id] = nil
    else
      local recipe = machine.get_recipe()
      if recipe and recipe.name == RECIPE then
        if exposed(platform_of(id, machine)) then
          if paused()[id] then unpause(id, machine) end
        else
          pause(id, machine)
        end
      else
        routes()[id] = nil
        if paused()[id] then unpause(id, machine) end  -- recipe changed away from void energy
      end
    end
  end
end

return M
