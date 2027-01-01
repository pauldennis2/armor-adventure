-- Promethium Warpotron: direct warp (prototypes: prototypes/promethium_warpotron.lua).
-- Equipment in its grid works through equipment/promethium_spider.lua like the spider's.
--
-- Opening its GUI adds a panel (gui.relative, anchored to the spider GUI of this entity
-- only) with a dropdown of destinations and a Warp button. Free, but each Warpotron then
-- has to wait COOLDOWN_TICKS before it can warp again.
-- Destinations:
--   * Planets whose surface exists and that the spider's force has unlocked, except the
--     one it's on and those in EXCLUDED. Space platforms aren't offered.
--   * With Rabbasca Underground: the warp stabilizer's site in the Underground, while a
--     stabilizer exists there. A back door: Rabbasca Underground otherwise only lets
--     buildings in, never players. Lands right by the stabilizer. Careful: on every
--     stabilizer warp, Rabbasca Underground kills everything of the stabilizer's force
--     standing outside the safe (pylon-powered) floor, Warpotron and character included.
-- Landing spot on a planet, first that applies: where this force's Promethium Warpotron
-- last left that planet from (storage.warpotron_last: force index -> surface index ->
-- position), else beside the force's first cargo landing pad there, else the force's
-- spawn position.
-- The engine carries the driver and passenger along, still seated (headless test,
-- 2026-12-23).
-- The jump happens WARP_DELAY ticks after the click, wrapped in warp smoke (see "Warp
-- effect" below). Otherwise event-driven (GUI open, click, close). A warp to a pad looks
-- for it with one filtered search of that surface, and generates the few chunks around
-- the landing point if they don't exist yet: one short stutter, once per warp.
-- Defense mode (checkbox in the panel, off by default): see "Defense mode" below.

local promethium_spider = require("equipment.promethium_spider")
local warp_smoke = require("lib.warp_smoke")
local fusion_roboport   = require("equipment.fusion_roboport")

local M = {}

local NAME = promethium_spider.WARPOTRON_NAME
M.ACTIVE = prototypes.entity[NAME] ~= nil

local FRAME    = "armor_adventure_warpotron"
local DROPDOWN = "armor_adventure_warpotron_destination"
local BUTTON   = "armor_adventure_warpotron_warp"
local GUARD    = "armor_adventure_warpotron_guard"

local UNDERGROUND    = "rabbasca-underground"
local STABILIZER     = "rabbasca-warp-stabilizer"
local HAS_STABILIZER = prototypes.entity[STABILIZER] ~= nil

-- Never offered as ordinary planets. Plain names: a mod that isn't installed just never matches.
local EXCLUDED = {
  [UNDERGROUND]       = true,  -- has its own entry, see destinations()
  ["maraxsis-trench"] = true,  -- Maraxsis: the Warpotron gets stuck down there
}

local COOLDOWN_TICKS = 60 * 60
local CHUNK_RADIUS   = 2  -- chunks generated around the landing point
local PAD_OFFSET     = 6  -- land this far south of the pad's centre, beside it

-- The Underground's warp stabilizer, if there is one.
local function find_stabilizer()
  if not HAS_STABILIZER then return nil end
  local planet  = game.planets[UNDERGROUND]
  local surface = planet and planet.surface
  if not (surface and surface.valid) then return nil end
  return surface.find_entities_filtered({name = STABILIZER, limit = 1})[1]
end

-- Destinations, in Factoriopedia order, the stabilizer site last.
local function destinations(spider)
  local list = {}
  for name, planet in pairs(game.planets) do
    local surface = planet.surface
    if not EXCLUDED[name] and surface and surface.valid and surface ~= spider.surface
       and spider.force.is_space_location_unlocked(name) then
      list[#list + 1] = {name = name, order = planet.prototype.order or "",
                         caption = {"", "[planet=" .. name .. "] ", planet.prototype.localised_name}}
    end
  end
  table.sort(list, function(a, b)
    if a.order ~= b.order then return a.order < b.order end
    return a.name < b.name
  end)
  local stabilizer = find_stabilizer()
  if stabilizer and stabilizer.surface ~= spider.surface then
    list[#list + 1] = {name = UNDERGROUND,
                       caption = {"", "[planet=" .. UNDERGROUND .. "] ",
                                  {"armor-adventure.warpotron-stabilizer-site"}}}
  end
  return list
end

local CHARGE_BAR   = "armor_adventure_warpotron_charge"
local CHARGE_LABEL = "armor_adventure_warpotron_charge_label"

-- storage.warpotron_open: player index -> the Warpotron whose panel they have open, so
-- M.on_tick_10 can keep its cooldown bar current (nothing to do while none is open).
local function open_panels()
  storage.warpotron_open = storage.warpotron_open or {}
  return storage.warpotron_open
end

function M.close(player)
  local frame = player.gui.relative[FRAME]
  if frame then frame.destroy() end
  open_panels()[player.index] = nil
end

-- The cooldown bar and label: full and "ready" once the Warpotron can warp again.
local function refresh_charge(frame, spider)
  local bar, label = frame[CHARGE_BAR], frame[CHARGE_LABEL]
  if not (bar and label) then return end
  local ready = storage.warpotron_next_warp and storage.warpotron_next_warp[spider.unit_number]
  local left  = ready and math.max(0, ready - game.tick) or 0
  bar.value = 1 - math.min(1, left / COOLDOWN_TICKS)
  if left > 0 then
    label.caption = {"armor-adventure.warpotron-charging", math.ceil(left / 60)}
  else
    label.caption = {"armor-adventure.warpotron-ready"}
  end
end

local function add_guard_checkbox(frame, spider)
  local guards = storage.warpotron_guards
  frame.add({type = "checkbox", name = GUARD, caption = {"armor-adventure.warpotron-guard"},
             tooltip = {"armor-adventure.warpotron-guard-tooltip"},
             state = (guards and guards[spider.unit_number]) ~= nil})
end

-- The spider GUI was opened. Returns true if it was a Promethium Warpotron's.
function M.on_gui_opened(player, entity)
  if not (M.ACTIVE and entity.valid and entity.name == NAME) then return false end
  M.close(player)
  local frame = player.gui.relative.add({
    type      = "frame",
    name      = FRAME,
    caption   = {"armor-adventure.warpotron-title"},
    direction = "vertical",
    anchor    = {gui = defines.relative_gui_type.spider_vehicle_gui,
                 position = defines.relative_gui_position.right, name = NAME},
  })
  local list = destinations(entity)
  if #list == 0 then
    frame.add({type = "label", caption = {"armor-adventure.warpotron-no-destinations"}})
    add_guard_checkbox(frame, entity)
    return true
  end
  local items, names = {}, {}
  for i, d in ipairs(list) do items[i], names[i] = d.caption, d.name end
  frame.add({type = "label", caption = {"armor-adventure.warpotron-destination"}, style = "caption_label"})
  frame.add({type = "drop-down", name = DROPDOWN, items = items, selected_index = 1,
             tags = {destinations = names}})
  frame.add({type = "button", name = BUTTON, caption = {"armor-adventure.warpotron-warp"},
             tooltip = {"armor-adventure.warpotron-warp-tooltip"}, style = "confirm_button"})
  local bar = frame.add({type = "progressbar", name = CHARGE_BAR, value = 1})
  bar.style.horizontally_stretchable = true
  frame.add({type = "label", name = CHARGE_LABEL})
  refresh_charge(frame, entity)
  add_guard_checkbox(frame, entity)
  open_panels()[player.index] = entity
  return true
end

local function last_positions(force)
  storage.warpotron_last = storage.warpotron_last or {}
  local by_force = storage.warpotron_last[force.index] or {}
  storage.warpotron_last[force.index] = by_force
  return by_force
end

-- Where to land on `surface`, as described at the top.
local function landing_target(force, surface)
  local last = last_positions(force)[surface.index]
  if last then return last end
  local pad = surface.find_entities_filtered({type = "cargo-landing-pad", force = force, limit = 1})[1]
  if pad then return {x = pad.position.x, y = pad.position.y + PAD_OFFSET} end
  return force.get_spawn_position(surface)
end

-- `near`: land there instead of the usual spot (defense mode).
local function warp(spider, dest_name, player, near)
  local surface, target
  if dest_name == UNDERGROUND then
    local stabilizer = find_stabilizer()
    if not stabilizer then return false end
    surface, target = stabilizer.surface, stabilizer.position
  else
    local planet = game.planets[dest_name]
    surface = planet and planet.surface
    if not (surface and surface.valid) then return false end
    target = near or landing_target(spider.force, surface)
  end
  if surface == spider.surface then return false end

  surface.request_to_generate_chunks(target, CHUNK_RADIUS)
  surface.force_generate_chunk_requests()
  local pos = surface.find_non_colliding_position(NAME, target, 32, 0.5) or target

  local from_surface, from_pos = spider.surface, spider.position
  fusion_roboport.before_spider_warp(spider)
  if not spider.teleport(pos, surface) then
    if player and player.valid then player.print({"armor-adventure.warpotron-failed"}) end
    return false
  end
  -- Remember where we left from (not the Underground: its floor changes with every warp).
  if from_surface.name ~= UNDERGROUND and from_surface.planet then
    last_positions(spider.force)[from_surface.index] = {x = from_pos.x, y = from_pos.y}
  end
  promethium_spider.on_grid_changed(spider)
  return true
end

-- ─── Warp effect ─────────────────────────────────────────────────────────────
-- Planet Rabbasca's warp smoke (the glow its warp pylons show), drawn on the Warpotron
-- for WARP_DELAY ticks before it goes, then where it lands. The jump itself waits in
-- storage.warpotron_pending (unit_number -> {spider, dest, player_index, near, due};
-- player_index nil and near set when defense mode sent it), run by
-- M.on_tick_10 from control.lua's existing 10-tick handler: one next() check while
-- nothing is pending.

local WARP_DELAY   = 60
local ARRIVE_TICKS = 45

local function play_smoke(spider, ticks)
  -- One cloud, centred on the entity: in game that is where the floating head is drawn
  -- (a second copy raised to the prototype's torso height floated above it, empty).
  warp_smoke.play(spider.surface, spider, ticks, 2)
end

-- Starts the warp: smoke now, the jump WARP_DELAY ticks later. The caller has checked that
-- none is pending and the cooldown is over.
local function start_warp(spider, job)
  local id = spider.unit_number
  storage.warpotron_pending   = storage.warpotron_pending or {}
  storage.warpotron_next_warp = storage.warpotron_next_warp or {}
  job.spider, job.due = spider, game.tick + WARP_DELAY
  storage.warpotron_pending[id]   = job
  storage.warpotron_next_warp[id] = job.due + COOLDOWN_TICKS
  play_smoke(spider, WARP_DELAY + 10)
end

local function is_occupied(spider)
  return (spider.get_driver() or spider.get_passenger()) ~= nil
end

function M.on_tick_10()
  -- Cooldown bars of open panels.
  local open = storage.warpotron_open
  if open and next(open) then
    for player_index, spider in pairs(open) do
      local player = game.get_player(player_index)
      local frame  = player and player.gui.relative[FRAME]
      if frame and spider.valid then
        refresh_charge(frame, spider)
      else
        open[player_index] = nil
      end
    end
  end

  local pending = storage.warpotron_pending
  if not (pending and next(pending)) then return end
  local tick = game.tick
  for id, job in pairs(pending) do
    if tick >= job.due then
      pending[id] = nil
      local spider = job.spider
      if spider.valid then
        local player = job.player_index and game.get_player(job.player_index)
        -- Someone climbed in while defense mode was sending it off: it stays.
        local cancelled = job.near and is_occupied(spider)
        if not cancelled and warp(spider, job.dest, player, job.near) then
          play_smoke(spider, ARRIVE_TICKS)
          if job.near then  -- hold there, whatever it was following or walking to before
            spider.follow_target = nil
            spider.autopilot_destination = nil
          end
        else
          storage.warpotron_next_warp[id] = nil  -- failed: no cooldown
        end
      end
    end
  end
end

-- Returns true if the click was ours.
function M.on_gui_click(player, element)
  if not (element and element.valid and element.name == BUTTON) then return false end
  local frame    = element.parent
  local dropdown = frame and frame[DROPDOWN]
  local spider   = player.opened_gui_type == defines.gui_type.entity and player.opened
  if not (dropdown and spider and spider.valid and spider.name == NAME) then return true end

  local id = spider.unit_number
  local pending = storage.warpotron_pending
  if pending and pending[id] then return true end  -- already on its way
  local ready = storage.warpotron_next_warp and storage.warpotron_next_warp[id]
  if ready and game.tick < ready then
    player.print({"armor-adventure.warpotron-cooldown", math.ceil((ready - game.tick) / 60)})
    return true
  end
  local dest = dropdown.tags.destinations[dropdown.selected_index]
  if not dest then return true end

  start_warp(spider, {dest = dest, player_index = player.index})
  player.opened = nil  -- closes the spider GUI (and this panel, via on_gui_closed)
  return true
end

-- ─── Defense mode ────────────────────────────────────────────────────────────
-- While its checkbox is on, a Warpotron answers when an enemy destroys one of the force's
-- buildings: on its own planet it flies there, on another it warps there, landing at the
-- spot, and then stays. (Warping back by hand lands where it left from, as usual.)
-- It stays put when someone is aboard, below MIN_HEALTH, or while the warp drive
-- recharges; an alarm it couldn't answer isn't remembered, the next loss raises another.
-- Only a loss caused by an enemy entity that can attack (ATTACKER_TYPES) counts. The enemy
-- force alone proves nothing: when Planet Crucible's unstable hydrogen spoils, the first blast
-- is neutral (which the game counts as an enemy), but each container it destroys sets off
-- another, created by script without a force, and those default to "enemy". Their cause is a
-- temporary-container (headless test, 2026-12-31).
-- Platforms and the EXCLUDED planets are ignored.
-- UPS: no polling. quests/quests.lua's on_entity_died lets only the player force's own
-- losses through (minus robots), and with no Warpotron on guard each costs one check. At
-- most one alarm per ALARM_INTERVAL is looked into, however many buildings fall.
-- storage.warpotron_guards: unit_number -> entity. Picking the Warpotron up and placing it
-- again turns the mode off (new unit_number).

local ALARM_INTERVAL = 120
local MIN_HEALTH     = 0.5
local CLOSE_ENOUGH   = 40  -- tiles: already at (or heading for) the trouble

function M.set_guard(spider, on)
  storage.warpotron_guards = storage.warpotron_guards or {}
  storage.warpotron_guards[spider.unit_number] = on and spider or nil
end

function M.on_gui_checked_state_changed(player, element)
  if not (element and element.valid and element.name == GUARD) then return end
  local spider = player.opened_gui_type == defines.gui_type.entity and player.opened
  if spider and spider.valid and spider.name == NAME then M.set_guard(spider, element.state) end
end

local ATTACKER_TYPES = {
  ["unit"] = true, ["spider-unit"] = true, ["segmented-unit"] = true, ["segment"] = true,
  ["turret"] = true, ["ammo-turret"] = true, ["electric-turret"] = true, ["fluid-turret"] = true,
  ["artillery-turret"] = true, ["artillery-wagon"] = true, ["land-mine"] = true,
  ["combat-robot"] = true, ["character"] = true, ["car"] = true, ["spider-vehicle"] = true,
}

local function is_close(a, b)
  local dx, dy = a.x - b.x, a.y - b.y
  return dx * dx + dy * dy <= CLOSE_ENOUGH * CLOSE_ENOUGH
end

local function respond(spider, surface, position)
  local id = spider.unit_number
  if storage.warpotron_pending and storage.warpotron_pending[id] then return end
  if spider.get_health_ratio() < MIN_HEALTH or is_occupied(spider) then return end
  if spider.surface == surface then
    local heading = spider.autopilot_destination
    if is_close(spider.position, position) or (heading and is_close(heading, position)) then return end
    spider.follow_target = nil
    spider.autopilot_destination = position
  else
    local ready = storage.warpotron_next_warp and storage.warpotron_next_warp[id]
    if ready and game.tick < ready then return end
    start_warp(spider, {dest = surface.planet.name, near = position})
  end
  spider.force.print({"armor-adventure.warpotron-responding", "[entity=" .. NAME .. "]",
    "[planet=" .. surface.planet.name .. "]",
    string.format("[gps=%d,%d,%s]", math.floor(position.x), math.floor(position.y), surface.name)})
end

-- From quests/quests.lua's on_entity_died: something of the player force died.
function M.on_loss(event)
  local guards = storage.warpotron_guards
  if not (guards and next(guards)) then return end
  local tick = game.tick
  if tick < (storage.warpotron_next_alarm or 0) then return end
  local entity, cause = event.entity, event.cause
  if not (cause and cause.valid and ATTACKER_TYPES[cause.type] and entity.prototype.is_building) then return end
  local force, attacker = entity.force, cause.force
  if attacker.name == "neutral" or not force.is_enemy(attacker) then return end
  local surface = entity.surface
  local planet  = surface.planet
  if not planet or EXCLUDED[planet.name] then return end

  storage.warpotron_next_alarm = tick + ALARM_INTERVAL
  for id, spider in pairs(guards) do
    if not spider.valid then
      guards[id] = nil
    elseif spider.force == force then
      respond(spider, surface, entity.position)
    end
  end
end

return M
