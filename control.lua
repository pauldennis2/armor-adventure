-- Control-stage hub. Feature code lives in modules:
--   lib/        shared helpers (worn armor, exploration-mode tech reveal)
--   equipment/  armor equipment and armor perks
--   quests/     planet quests (quests/quests.lua dispatches to the planet modules)
--
-- script.on_event and script.on_nth_tick keep ONE handler per event or interval: a second
-- registration replaces the first. So every event shared by several features is
-- registered here, once, and dispatches to the modules. Modules don't register those.
-- Events only one module uses may be registered by that module:
--   quests/quests.lua:            on_nth_tick 1, 20, 59, 3600; built, mined, died,
--                                 script trigger effects, funnel inputs, on_load
--   equipment/fusion_roboport.lua: on_pre_player_died
-- quests/quests.lua's built dispatch also registers Promethium Spidertrons and Warpotrons
-- (equipment/promethium_spider.lua), since built events can only have one handler.

local quests          = require("quests.quests")
local exploration     = require("lib.exploration")
local mk2_perks       = require("equipment.mk2_perks")
local rules           = require("equipment.rules")
local forging_station = require("equipment.forging_station")
local combat          = require("equipment.combat")
local personal_beacon = require("equipment.personal_beacon")
local warp_pylon      = require("equipment.warp_pylon")
local time_stopper    = require("equipment.time_stopper")
local pocket          = require("equipment.pocket_dimension")
local fusion_roboport = require("equipment.fusion_roboport")
local promethium_core = require("equipment.promethium_core")
local radiative_heater = require("equipment.radiative_heater")
local prismatic_laser = require("equipment.prismatic_laser")
local resistance_field_generator = require("equipment.resistance_field_generator")
local promethium_spider = require("equipment.promethium_spider")
local promethium_warpotron = require("equipment.promethium_warpotron")
local battle_kit      = require("equipment.battle_kit")
local point_defense   = require("equipment.point_defense")
local void_exposure   = require("equipment.void_exposure")
local armor           = require("lib.armor")
local surface_list    = require("lib.surface_list")

-- ─── Storage ─────────────────────────────────────────────────────────────────

local function init_storage()
  storage.mk2_penalties           = storage.mk2_penalties or {}
  storage.roboport_cooldowns      = storage.roboport_cooldowns or {}
  storage.personal_beacons        = storage.personal_beacons or {}
  storage.pocket_dim_return       = storage.pocket_dim_return or {}
  storage.aquilo_depot_return     = storage.aquilo_depot_return or {}
  storage.aquilo_depot            = storage.aquilo_depot or {solved = {false, false, false, false}}
  storage.personal_warp_pylons    = storage.personal_warp_pylons or {}
  storage.personal_warp_pylon_pos = storage.personal_warp_pylon_pos or {}
  storage.time_stopper_active     = storage.time_stopper_active or {}
  storage.time_stopper_cooldown   = storage.time_stopper_cooldown or {}
  storage.acs_crafting_bonus      = storage.acs_crafting_bonus or {}
  storage.simulac_awaken_meter    = storage.simulac_awaken_meter or 0
  storage.time_stopper_render     = storage.time_stopper_render or {}
  storage.spark_last_pos          = storage.spark_last_pos or {}
  storage.panglia_pending_essence = storage.panglia_pending_essence or {}
  storage.vault_tunnel_return     = storage.vault_tunnel_return or {}
  for _, player in pairs(game.players) do
    storage.mk2_penalties[player.index]      = storage.mk2_penalties[player.index] or {}
    storage.roboport_cooldowns[player.index] = storage.roboport_cooldowns[player.index] or {}
  end
end

-- Everything that follows the worn armor's contents.
-- The Promethium Core's swaps go first: the others read the swapped equipment.
local function sync_armor(player)
  promethium_core.sync(player)
  mk2_perks.sync_bonuses(player)
  personal_beacon.sync(player)
  fusion_roboport.sync(player)
  warp_pylon.sync(player)
  forging_station.sync_crafting_bonus(player)
  radiative_heater.sync(player)
end

-- ─── Lifecycle ───────────────────────────────────────────────────────────────

script.on_init(function()
  init_storage()
  exploration.reveal_all_forces()
  quests.refresh()
end)

script.on_configuration_changed(function()
  init_storage()
  for _, player in pairs(game.players) do
    promethium_core.sync(player)
    mk2_perks.sync_bonuses(player)
    personal_beacon.sync(player)
    forging_station.sync_crafting_bonus(player)
    radiative_heater.sync(player)
  end
  rules.enforce_quality_gates_all_players()
  promethium_spider.rescan()
  void_exposure.rescan()
  exploration.reveal_all_forces()
  time_stopper.redraw_all()
  surface_list.sync()
  pocket.on_configuration_changed()
  quests.on_configuration_changed()
  quests.refresh()
end)

-- ─── Players ─────────────────────────────────────────────────────────────────

script.on_event(defines.events.on_player_created, function(event)
  local i = event.player_index
  storage.mk2_penalties[i]           = {}
  storage.roboport_cooldowns[i]      = {}
  storage.personal_beacons[i]        = nil
  storage.pocket_dim_return[i]       = nil
  storage.personal_warp_pylons[i]    = nil
  storage.vault_tunnel_return[i]     = nil
  storage.time_stopper_active[i]     = nil
  storage.time_stopper_cooldown[i]   = nil
  storage.personal_warp_pylon_pos[i] = nil
  storage.time_stopper_render[i]     = nil
  storage.spark_last_pos[i]          = nil
end)

script.on_event(defines.events.on_player_armor_inventory_changed, function(event)
  sync_armor(game.players[event.player_index])
end)

script.on_event(defines.events.on_player_respawned, function(event)
  local player = game.players[event.player_index]
  promethium_core.sync(player)
  mk2_perks.sync_bonuses(player)
  personal_beacon.sync(player)
  fusion_roboport.sync(player)
  warp_pylon.sync(player)
  time_stopper.on_respawned(player)
  forging_station.on_respawned(player)
  radiative_heater.sync(player)
  mk2_perks.reset_spark_trail(player)
end)

script.on_event(defines.events.on_player_changed_position, function(event)
  local player = game.players[event.player_index]
  personal_beacon.follow(player)
  radiative_heater.follow(player)
  warp_pylon.follow(player)
  pocket.on_player_changed_position(player)
end)

script.on_event(defines.events.on_player_changed_surface, function(event)
  local player = game.players[event.player_index]
  mk2_perks.reset_spark_trail(player)
  personal_beacon.sync(player)
  fusion_roboport.sync(player)
  warp_pylon.sync(player)
  radiative_heater.sync(player)
  quests.on_player_changed_surface(player)
  time_stopper.on_player_changed_surface(player)
  quests.refresh()
end)

-- A Promethium Warpotron's equipment follows its driver's Promethium Core.
script.on_event(defines.events.on_player_driving_changed_state, function(event)
  promethium_core.sync_vehicle(event.entity)
end)

script.on_event(defines.events.on_research_finished, function(event)
  local research = event.research
  exploration.reveal(research.force)
  pocket.on_research_finished(research)
  surface_list.on_research_changed(research)
  if mk2_perks.on_research_finished(research) then return end
  quests.refresh()
end)

-- Forces get their own surface list, and surfaces are created later than most forces.
script.on_event({defines.events.on_surface_created, defines.events.on_force_created}, surface_list.sync)
script.on_event(defines.events.on_research_reversed, function(event)
  surface_list.on_research_changed(event.research)
end)

-- ─── Equipment ───────────────────────────────────────────────────────────────

-- Syncs the wearer after equipment that stands in for something outside the grid (a
-- hidden entity, a character modifier) went in or out. Anything the Promethium Core
-- affects (the core itself, or equipment it swaps) re-syncs the script-driven equipment
-- that reads the core; the swaps themselves are done by sync_core_grid.
local function equipment_sync(eq_name, player)
  if not player then return end
  eq_name = promethium_core.base_name(eq_name)
  if promethium_core.is_related(eq_name) then
    promethium_core.sync_ridden(player)
    radiative_heater.sync(player)
    fusion_roboport.sync(player)
  elseif personal_beacon.is_beacon_equipment(eq_name)        then personal_beacon.sync(player)
  elseif eq_name == forging_station.EQUIP                    then forging_station.sync_crafting_bonus(player)
  elseif warp_pylon.ACTIVE and eq_name == warp_pylon.EQUIP   then warp_pylon.sync(player)
  elseif eq_name == radiative_heater.EQUIP                   then radiative_heater.sync(player)
  end
end

-- An armor that isn't worn still gets the core's swaps: they follow the grid, not a player.
local function sync_core_grid(eq_name, grid)
  if promethium_core.is_related(promethium_core.base_name(eq_name)) then
    promethium_core.sync_grid(grid)
  end
end

-- Read everything from event.equipment up front: the core's swap (sync_core_grid) takes
-- the inserted equipment out of the grid and puts its intensified copy in, after which
-- event.equipment is invalid. It can also already be gone (swapped or rejected by a
-- handler that ran in between).
script.on_event(defines.events.on_equipment_inserted, function(event)
  local eq = event.equipment
  if not (eq and eq.valid) then return end
  local name = eq.name
  local grid = event.grid or eq.grid
  if rules.check_inserted(event) then return end
  sync_core_grid(name, grid)
  equipment_sync(name, armor.find_player_for_grid(grid))
  -- Not for the core's own swaps: between the take and the put the fusion roboport would look
  -- removed, and its bots would be taken away.
  local spider = not promethium_core.swapping and promethium_spider.owner(grid)
  if spider then promethium_spider.on_grid_changed(spider) end
end)

script.on_event(defines.events.on_equipment_removed, function(event)
  local eq = event.equipment
  local name = type(eq) == "string" and eq or eq.name
  rules.check_removed(event)
  sync_core_grid(name, event.grid)
  equipment_sync(name, armor.find_player_for_grid(event.grid))
  local spider = not promethium_core.swapping and promethium_spider.owner(event.grid)
  if spider then promethium_spider.on_grid_changed(spider) end
end)

script.on_event(defines.events.on_player_cursor_stack_changed, rules.on_cursor_stack_changed)

script.on_event(defines.events.on_pre_player_crafted_item, forging_station.on_armor_handcraft)
script.on_event(defines.events.on_player_crafted_item,     forging_station.on_armor_handcraft)

-- The Phase Mirror goes first: it may undo the hit the safety hatch would react to.
script.on_event(defines.events.on_entity_damaged, function(event)
  if battle_kit.on_damaged(event) then return end
  if event.entity.valid and event.entity.type == "character" then combat.on_entity_damaged(event) end
end, battle_kit.DAMAGE_FILTER)

-- ─── Inputs and shortcuts ────────────────────────────────────────────────────

script.on_event("pocket-dimension-toggle", function(event)
  pocket.toggle(game.players[event.player_index])
end)

script.on_event("time-stopper-activate", function(event)
  time_stopper.activate(game.players[event.player_index])
end)

script.on_event(defines.events.on_lua_shortcut, function(event)
  if event.prototype_name == "pocket-dimension-toggle" then
    pocket.toggle(game.players[event.player_index])
  elseif event.prototype_name == "time-stopper-activate" then
    time_stopper.activate(game.players[event.player_index])
  elseif event.prototype_name == "armor-adventure-locate-spiders" then
    promethium_spider.print_locations(game.players[event.player_index])
  elseif event.prototype_name == "armor-adventure-locate-forging-station" then
    forging_station.print_location(game.players[event.player_index])
  end
end)

script.on_event("armor-adventure-locate-spiders", function(event)
  promethium_spider.print_locations(game.players[event.player_index])
end)

script.on_event("armor-adventure-locate-forging-station", function(event)
  forging_station.print_location(game.players[event.player_index])
end)

-- Right-click on equipment in the armor grid.
script.on_event("armor-adventure-open-personal-beacon", function(event)
  personal_beacon.on_open_input(event)
  radiative_heater.on_toggle_input(event)
  prismatic_laser.on_open_input(event)
end)

-- ─── GUIs ────────────────────────────────────────────────────────────────────

script.on_event(defines.events.on_gui_opened, function(event)
  if event.gui_type ~= defines.gui_type.entity then return end
  local entity = event.entity
  if not entity then return end
  local player = game.players[event.player_index]
  if pocket.on_gui_opened(player, entity) then return end
  if promethium_warpotron.on_gui_opened(player, entity) then return end
  quests.on_gui_opened(player, entity)
end)

script.on_event(defines.events.on_gui_click, function(event)
  local player = game.players[event.player_index]
  if promethium_warpotron.on_gui_click(player, event.element) then return end
  if prismatic_laser.on_gui_click(player, event.element) then return end
  quests.on_gui_click(player, event.element.name)
end)

script.on_event(defines.events.on_gui_switch_state_changed, personal_beacon.on_gui_switch_state_changed)

script.on_event(defines.events.on_gui_selection_state_changed, prismatic_laser.on_gui_selection_state_changed)

script.on_event(defines.events.on_gui_checked_state_changed, function(event)
  promethium_warpotron.on_gui_checked_state_changed(game.players[event.player_index], event.element)
end)

script.on_event(defines.events.on_gui_closed, function(event)
  prismatic_laser.close(game.players[event.player_index])
  if event.gui_type == defines.gui_type.entity and event.entity then
    personal_beacon.on_gui_closed(game.players[event.player_index], event.entity)
    promethium_warpotron.close(game.players[event.player_index])
  end
  quests.on_gui_closed(event)
end)

-- ─── World ───────────────────────────────────────────────────────────────────

script.on_event({defines.events.on_player_built_tile, defines.events.on_robot_built_tile}, pocket.on_built_tile)

script.on_event(defines.events.on_chunk_generated, function(event)
  if pocket.on_chunk_generated(event) then return end
  quests.on_chunk_generated(event)
end)

-- ─── Polling ─────────────────────────────────────────────────────────────────
-- Planet quest polling runs on tick 59 (registered by quests.lua).

-- script.on_nth_tick(4,  mk2_perks.on_tick_4)  -- running spark trail: disabled (not worth chasing)
script.on_nth_tick(10, function()
  combat.on_tick_10()                -- safety hatch invulnerability expiry
  promethium_warpotron.on_tick_10()  -- pending warps (only while one is pending)
  time_stopper.on_tick_10()          -- slowed turrets (only during a time stop)
  battle_kit.on_tick_10()            -- shockwaves, phase and mirror images (only in a fight)
end)
script.on_nth_tick(30, function()
  combat.on_tick_30()         -- combat roboports
  point_defense.on_tick_30()  -- who has a Point Laser Defense and an enemy around
end)
script.on_nth_tick(3, function()
  point_defense.on_tick_3()  -- incoming rockets (only with an enemy around)
  quests.on_tick_3()         -- Moshine train direction
  pocket.on_tick_3()         -- on the way in or out of the pocket dimension
end)

script.on_nth_tick(60, function()
  time_stopper.on_tick_60()
  mk2_perks.on_tick_60()       -- personal fridge
  warp_pylon.on_tick_60()      -- re-register the moved pylon with Rabbasca
  fusion_roboport.on_tick_60() -- fusion bots in and out with the construction work
  void_exposure.on_tick_60()   -- void energy only out toward the Shattered Planet
  quests.on_tick_60()          -- Rabbasca vault shield drain
end)

-- Resistance Field Generator: data-final-fixes flags CC sticker applications so they raise this event.
script.on_event(defines.events.on_trigger_created_entity, resistance_field_generator.on_trigger_created_entity)
