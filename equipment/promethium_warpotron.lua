-- Promethium Warpotron: direct warp (prototypes: prototypes/promethium_warpotron.lua).
-- Equipment in its grid works through equipment/promethium_spider.lua like the spider's.
--
-- Opening its GUI adds a panel (gui.relative, anchored to the spider GUI of this entity
-- only) with a dropdown of destinations and a Warp button. Free, but each Warpotron then
-- has to wait COOLDOWN_TICKS before it can warp again.
-- Destinations:
--   * Planets whose surface exists and that the spider's force has unlocked, except the
--     one it's on. Space platforms aren't offered.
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

local promethium_spider = require("equipment.promethium_spider")
local fusion_roboport   = require("equipment.fusion_roboport")

local M = {}

local NAME = promethium_spider.WARPOTRON_NAME
M.ACTIVE = prototypes.entity[NAME] ~= nil

local FRAME    = "armor_adventure_warpotron"
local DROPDOWN = "armor_adventure_warpotron_destination"
local BUTTON   = "armor_adventure_warpotron_warp"

local UNDERGROUND    = "rabbasca-underground"
local STABILIZER     = "rabbasca-warp-stabilizer"
local HAS_STABILIZER = prototypes.entity[STABILIZER] ~= nil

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
    if name ~= UNDERGROUND and surface and surface.valid and surface ~= spider.surface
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

local function warp(spider, dest_name, player)
  local surface, target
  if dest_name == UNDERGROUND then
    local stabilizer = find_stabilizer()
    if not stabilizer then return false end
    surface, target = stabilizer.surface, stabilizer.position
  else
    local planet = game.planets[dest_name]
    surface = planet and planet.surface
    if not (surface and surface.valid) then return false end
    target = landing_target(spider.force, surface)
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
-- storage.warpotron_pending (unit_number -> {spider, dest, player_index, due}), run by
-- M.on_tick_10 from control.lua's existing 10-tick handler: one next() check while
-- nothing is pending.

local SMOKE        = "rabbasca-warp-smoke"
local HAS_SMOKE    = helpers.is_valid_animation_path(SMOKE)
local WARP_DELAY   = 60
local ARRIVE_TICKS = 45

local function play_smoke(spider, ticks)
  if not HAS_SMOKE then return end
  local frames = 16  -- the animation's, so it starts on its first frame (as Rabbasca's pylons do)
  local offset = (frames - (game.tick % frames)) % frames
  -- One cloud, centred on the entity: in game that is where the floating head is drawn
  -- (a second copy raised to the prototype's torso height floated above it, empty).
  rendering.draw_animation({animation = SMOKE, surface = spider.surface,
    target = spider, x_scale = 2, y_scale = 2,
    render_layer = "air-object", time_to_live = ticks, animation_offset = offset})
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
        local player = game.get_player(job.player_index)
        if warp(spider, job.dest, player) then
          play_smoke(spider, ARRIVE_TICKS)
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
  storage.warpotron_pending   = storage.warpotron_pending or {}
  storage.warpotron_next_warp = storage.warpotron_next_warp or {}
  if storage.warpotron_pending[id] then return true end  -- already on its way
  local ready = storage.warpotron_next_warp[id]
  if ready and game.tick < ready then
    player.print({"armor-adventure.warpotron-cooldown", math.ceil((ready - game.tick) / 60)})
    return true
  end
  local dest = dropdown.tags.destinations[dropdown.selected_index]
  if not dest then return true end

  storage.warpotron_pending[id] = {spider = spider, dest = dest, player_index = player.index,
                                   due = game.tick + WARP_DELAY}
  storage.warpotron_next_warp[id] = game.tick + WARP_DELAY + COOLDOWN_TICKS
  player.opened = nil  -- closes the spider GUI (and this panel, via on_gui_closed)
  play_smoke(spider, WARP_DELAY + 10)
  return true
end

return M
