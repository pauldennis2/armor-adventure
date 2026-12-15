-- Control-stage hub. Feature code lives in modules:
--   lib/        shared helpers (worn armor, exploration-mode tech reveal)
--   equipment/  armor equipment and armor perks
--   quests/     planet quests (quests/quests.lua dispatches to the planet modules)
--
-- script.on_event and script.on_nth_tick keep ONE handler per event or interval: a second
-- registration replaces the first. So every event shared by several features is
-- registered here, once, and dispatches to the modules. Modules don't register those.
-- Events only one module uses may be registered by that module:
--   quests/quests.lua:            on_nth_tick 1, 3, 20, 59, 3600; built, mined, died,
--                                 script trigger effects, funnel inputs, on_load
--   equipment/fusion_roboport.lua: on_pre_player_died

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
local armor           = require("lib.armor")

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
local function sync_armor(player)
  mk2_perks.sync_bonuses(player)
  personal_beacon.sync(player)
  fusion_roboport.sync(player)
  warp_pylon.sync(player)
  forging_station.sync_crafting_bonus(player)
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
    mk2_perks.sync_bonuses(player)
    personal_beacon.sync(player)
    forging_station.sync_crafting_bonus(player)
  end
  rules.enforce_quality_gates_all_players()
  exploration.reveal_all_forces()
  -- Bottled Fairy is shelved (hidden, no tech unlock). If it returns, re-enable this so saves
  -- that already researched forge-promethium-armor get the recipe:
  -- for _, force in pairs(game.forces) do
  --   local tech = force.technologies["forge-promethium-armor"]
  --   if tech and tech.researched and force.recipes["bottled-fairy"] then
  --     force.recipes["bottled-fairy"].enabled = true
  --   end
  -- end
  time_stopper.redraw_all()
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
  mk2_perks.sync_bonuses(player)
  personal_beacon.sync(player)
  fusion_roboport.sync(player)
  warp_pylon.sync(player)
  time_stopper.on_respawned(player)
  forging_station.on_respawned(player)
  mk2_perks.reset_spark_trail(player)
end)

script.on_event(defines.events.on_player_changed_position, function(event)
  local player = game.players[event.player_index]
  personal_beacon.follow(player)
  warp_pylon.follow(player)
  pocket.on_player_changed_position(player)
end)

script.on_event(defines.events.on_player_changed_surface, function(event)
  local player = game.players[event.player_index]
  mk2_perks.reset_spark_trail(player)
  personal_beacon.sync(player)
  fusion_roboport.sync(player)
  warp_pylon.sync(player)
  quests.on_player_changed_surface(player)
  time_stopper.on_player_changed_surface(player)
  quests.refresh()
end)

script.on_event(defines.events.on_research_finished, function(event)
  local research = event.research
  exploration.reveal(research.force)
  pocket.on_research_finished(research)
  if mk2_perks.on_research_finished(research) then return end
  quests.refresh()
end)

-- ─── Equipment ───────────────────────────────────────────────────────────────

-- The sync function for equipment that stands in for something outside the grid (a
-- hidden entity, a character modifier), or nil.
local function equipment_sync(eq_name)
  if personal_beacon.is_beacon_equipment(eq_name)            then return personal_beacon.sync end
  if eq_name == forging_station.EQUIP                        then return forging_station.sync_crafting_bonus end
  if eq_name == "personal-fusion-roboport-equipment"         then return fusion_roboport.sync end
  if warp_pylon.ACTIVE and eq_name == warp_pylon.EQUIP       then return warp_pylon.sync end
  return nil
end

script.on_event(defines.events.on_equipment_inserted, function(event)
  if rules.check_inserted(event) then return end
  local sync = equipment_sync(event.equipment.name)
  if not sync then return end
  local player = armor.find_player_for_grid(event.grid or event.equipment.grid)
  if player then sync(player) end
end)

script.on_event(defines.events.on_equipment_removed, function(event)
  local eq = event.equipment
  local sync = equipment_sync(type(eq) == "string" and eq or eq.name)
  if not sync then return end
  local player = armor.find_player_for_grid(event.grid)
  if player then sync(player) end
end)

script.on_event(defines.events.on_player_cursor_stack_changed, rules.on_cursor_stack_changed)

script.on_event(defines.events.on_pre_player_crafted_item, forging_station.on_armor_handcraft)
script.on_event(defines.events.on_player_crafted_item,     forging_station.on_armor_handcraft)

script.on_event(defines.events.on_entity_damaged, combat.on_entity_damaged,
  {{filter = "type", type = "character"}})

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
  end
end)

script.on_event("armor-adventure-open-personal-beacon", personal_beacon.on_open_input)

-- ─── GUIs ────────────────────────────────────────────────────────────────────

script.on_event(defines.events.on_gui_opened, function(event)
  if event.gui_type ~= defines.gui_type.entity then return end
  local entity = event.entity
  if not entity then return end
  local player = game.players[event.player_index]
  if pocket.on_gui_opened(player, entity) then return end
  quests.on_gui_opened(player, entity)
end)

script.on_event(defines.events.on_gui_click, function(event)
  quests.on_gui_click(game.players[event.player_index], event.element.name)
end)

script.on_event(defines.events.on_gui_closed, function(event)
  if event.gui_type == defines.gui_type.entity and event.entity then
    personal_beacon.on_gui_closed(game.players[event.player_index], event.entity)
  end
  quests.on_gui_closed(event)
end)

-- ─── World ───────────────────────────────────────────────────────────────────

script.on_event(defines.events.on_chunk_generated, function(event)
  if pocket.on_chunk_generated(event) then return end
  quests.on_chunk_generated(event)
end)

-- ─── Polling ─────────────────────────────────────────────────────────────────
-- Planet quest polling runs on tick 59 (registered by quests.lua).

script.on_nth_tick(4,  mk2_perks.on_tick_4)     -- running spark trail
script.on_nth_tick(10, combat.on_tick_10)       -- fairy invulnerability expiry
script.on_nth_tick(30, combat.on_tick_30)       -- combat roboports

script.on_nth_tick(60, function()
  time_stopper.on_tick_60()
  mk2_perks.on_tick_60()       -- personal fridge
  warp_pylon.on_tick_60()      -- re-register the moved pylon with Rabbasca
  fusion_roboport.on_tick_60() -- fusion bots in and out with the construction work
  quests.on_tick_60()          -- Rabbasca vault shield drain
end)
