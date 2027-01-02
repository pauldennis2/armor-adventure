-- Pocket Dimension: a private room surface per player, entered and left with the Pocket
-- Dimension Generator equipped. Its usable area grows with the generator's quality.

local armor      = require("lib.armor")
local warp_smoke = require("lib.warp_smoke")

local M = {}

local PD_HALF   = 32  -- interior half-width; playable area is 64×64 tiles
local PDG_EQUIP = "pocket-dimension-generator"
local PDG_EQUIP_INTENSIFIED = PDG_EQUIP .. "-intensified"  -- swapped in by a worn Promethium Core
local PD_CHEST  = "pocket-dimension-chest"
-- Ordered uncommon→legendary. Positions form a 20×20 square around the centre.
local PD_CHEST_TIERS = {
  {pos = {-10, -10}, quality = "uncommon"},
  {pos = { 10, -10}, quality = "rare"},
  {pos = {-10,  10}, quality = "epic"},
  {pos = { 10,  10}, quality = "legendary"},
}

-- Maps PDG quality level to interior half-width in tiles.
-- quality.level is 0-indexed: normal=0, uncommon=1, rare=2, epic=3, legendary=4.
-- Normal→22×22, Uncommon→32×32, Rare→40×40, Epic→50×50, Legendary→64×64.
local QUALITY_HALVES = {[0]=11, 16, 20, 25, 32}
local function quality_to_half(q_level)
  return QUALITY_HALVES[q_level] or 32
end
-- Pocket dimension tiles (prototypes/tiles.lua). The void shows a starfield but
-- collides like out-of-map: nothing can be walked on, built on, or tiled over it.
local PD_FLOOR  = "pocket-dimension-floor"
local PD_VOID   = "pocket-dimension-void"
local PD_MARKER = "tutorial-grid"
-- The same two, but nothing can be built on them: used until Pocket Dimension Construction
-- (CONSTRUCTION_TECH) is researched.
local PD_FLOOR_LOCKED  = "pocket-dimension-floor-locked"
local PD_MARKER_LOCKED = "pocket-dimension-marker-locked"
local CONSTRUCTION_TECH = "pocket-dimension-roboport"
-- Tiles that count as "not floor" inside the area: void, old out-of-map walls,
-- stale exit markers, and the lab floor used before 0.2.2.
local PD_REPLACEABLE = {[PD_VOID] = true, ["out-of-map"] = true, [PD_MARKER] = true, ["lab-dark-2"] = true,
                        [PD_FLOOR_LOCKED] = true, [PD_MARKER_LOCKED] = true}

local function construction_unlocked(force)
  local tech = force.technologies[CONSTRUCTION_TECH]
  return tech ~= nil and tech.researched
end

-- The room's full footprint, outer walls included. Everything outside it is void.
local function in_room_footprint(x, y)
  return x >= -(PD_HALF + 2) and x <= PD_HALF + 1 and y >= -(PD_HALF + 1) and y <= PD_HALF
end

-- Turn every tile in `area` that lies outside the room footprint into void.
local function void_outside_room(surface, area)
  local tiles = {}
  for _, tile in pairs(surface.find_tiles_filtered{area = area, name = PD_VOID, invert = true}) do
    local p = tile.position
    if not in_room_footprint(p.x, p.y) then
      tiles[#tiles + 1] = {name = PD_VOID, position = p}
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles) end
end

-- Void every already-generated chunk outside the room. Runs once per surface;
-- chunks generated later are handled by on_chunk_generated.
local function fill_pocket_void(surface)
  storage.pocket_void_filled = storage.pocket_void_filled or {}
  if storage.pocket_void_filled[surface.index] then return end
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) then void_outside_room(surface, chunk.area) end
  end
  storage.pocket_void_filled[surface.index] = true
end

-- Update the pocket dimension's usable area for the current PDG quality.
-- Every tile outside the current area becomes void, so nothing can be built,
-- reached or walked on there. Inside, only void/old/marker tiles become floor;
-- any floor the player placed is left alone. While construction is locked, the whole floor is
-- the locked kind instead, player-placed floor included; buildings already there stay.
-- Skipped, but for the exit marker, when quality and research are the same as last time
-- (storage.pocket_area: surface index -> what it was last set to).
-- Shrinking the area (entering with a lower-quality PDG) destroys whatever stands
-- outside the new boundary: accepted, since players should only ever upgrade.
-- A 2-tile gap in the south boundary at x = -1..0 is the walk-out exit.
local function apply_pocket_area(surface, q_level, unlocked)
  local H  = PD_HALF
  local HQ = quality_to_half(q_level)
  local floor  = unlocked and PD_FLOOR or PD_FLOOR_LOCKED
  local marker = unlocked and PD_MARKER or PD_MARKER_LOCKED
  storage.pocket_area = storage.pocket_area or {}
  local state = HQ .. (unlocked and "-open" or "-locked")
  if storage.pocket_area[surface.index] == state then
    for x = -1, 0 do
      if surface.get_tile(x, HQ - 1).name ~= marker then
        surface.set_tiles({{name = marker, position = {x, HQ - 1}}}, true, false)
      end
    end
    return
  end
  local tiles, void = {}, {}
  for x = -(H + 2), H + 1 do
    for y = -(H + 1), H do
      local want
      local inside    = x >= -HQ and x < HQ and y >= -HQ and y < HQ
      local is_gap    = (x == -1 or x == 0) and y == HQ
      local is_marker = (x == -1 or x == 0) and y == HQ - 1
      local current   = surface.get_tile(x, y).name
      if is_marker then
        want = marker
      elseif inside or is_gap then
        if PD_REPLACEABLE[current] or not unlocked then want = floor end
      else
        want = PD_VOID
      end
      if want and want ~= current then
        local list = want == PD_VOID and void or tiles
        list[#list + 1] = {name = want, position = {x, y}}
      end
    end
  end
  if #void > 0 then surface.set_tiles(void) end
  -- Not removing what collides: the locked floor collides with every building.
  if #tiles > 0 then surface.set_tiles(tiles, true, false) end
  fill_pocket_void(surface)
  storage.pocket_area[surface.index] = state
end

-- Reads the character's armor, not the player's: in remote view, player.get_inventory
-- returns the remote controller's (empty) inventories.
local function find_pocket_generator(player)
  local character = player.character
  if not character then return nil end
  local armor_inv = character.get_inventory(defines.inventory.character_armor)
  if not armor_inv then return nil end
  local worn = armor_inv[1]
  if not worn or not worn.valid_for_read then return nil end
  local grid = worn.grid
  if not grid then return nil end
  for _, eq in pairs(grid.equipment) do
    if eq.name == PDG_EQUIP or eq.name == PDG_EQUIP_INTENSIFIED then return eq end
  end
  return nil
end

local function has_pocket_generator(player)
  return find_pocket_generator(player) ~= nil
end

local function get_pdg_quality_level(player)
  local eq = find_pocket_generator(player)
  return eq and eq.quality.level or 0
end

local function pocket_surface_name(player)
  return "pocket-dimension-" .. player.index
end

-- Physical surface, so the check holds while the player is in remote view.
local function is_in_pocket_dimension(player)
  return player.physical_surface.name == pocket_surface_name(player)
end

local function is_pocket_dim_surface(surface)
  return surface.name:match("^pocket%-dimension%-%d+$") ~= nil
end

-- A new room is made in steps, so the work can be spread over the warp smoke: the chunks around
-- it a row at a time, then the floor, walls and chests (set_tiles needs generated chunks).
-- storage.pocket_setup: surface index -> next chunk row, while the room is unfinished.
local SETUP_RADIUS = 3  -- chunks around the centre

-- Does the next step. Returns true once the room is finished.
local function setup_step(surface)
  local H   = PD_HALF
  local row = storage.pocket_setup and storage.pocket_setup[surface.index]
  if not row then return true end
  if row <= SETUP_RADIUS then
    for cx = -SETUP_RADIUS, SETUP_RADIUS do
      surface.request_to_generate_chunks({cx * 32 + 16, row * 32 + 16}, 0)
    end
    surface.force_generate_chunk_requests()
    storage.pocket_setup[surface.index] = row + 1
    return false
  end

  local tiles = {}

  -- Full interior: floor for all 64×64 tiles (one-time init on new surfaces).
  -- apply_pocket_area then turns everything outside the current quality's area into
  -- void on each entry.
  for x = -H, H - 1 do
    for y = -H, H - 1 do
      tiles[#tiles + 1] = {name = PD_FLOOR, position = {x, y}}
    end
  end

  -- Permanent outer walls on all four sides.
  -- South row: permanent exit gap at x = -1 and x = 0
  for x = -(H + 2), H + 1 do
    local t = (x == -1 or x == 0) and PD_FLOOR or PD_VOID
    tiles[#tiles + 1] = {name = t, position = {x, H}}
  end
  -- North row
  for x = -(H + 2), H + 1 do
    tiles[#tiles + 1] = {name = PD_VOID, position = {x, -(H + 1)}}
  end
  -- West column
  for y = -H, H - 1 do
    tiles[#tiles + 1] = {name = PD_VOID, position = {-(H + 1), y}}
  end
  -- East column
  for y = -H, H - 1 do
    tiles[#tiles + 1] = {name = PD_VOID, position = {H, y}}
  end

  surface.set_tiles(tiles)

  -- Four quality-tiered storage chests in a square, ±10 tiles from centre.
  -- No other containers are permitted (enforced via surface_conditions on pocket-magnitude).
  for _, tier in ipairs(PD_CHEST_TIERS) do
    surface.create_entity({name = PD_CHEST, position = tier.pos, quality = tier.quality, force = "player"})
  end
  storage.pocket_setup[surface.index] = nil
  return true
end

-- An empty surface, for setup_step to turn into a room.
local function create_pocket_surface(player)
  local surface = game.create_surface(pocket_surface_name(player), {
    peaceful_mode = true,
    -- Suppress all resource, decorative, and tile autoplace so the surface
    -- generates clean rather than inheriting planetary terrain.
    autoplace_settings = {
      entity    = {treat_missing_as_default = false, settings = {}},
      decorative = {treat_missing_as_default = false, settings = {}},
      tile      = {treat_missing_as_default = false, settings = {}},
    },
    cliff_settings = {cliff_elevation_0 = 1024, cliff_elevation_interval = 1024},
  })
  storage.pocket_setup = storage.pocket_setup or {}
  storage.pocket_setup[surface.index] = -SETUP_RADIUS
  -- The game reuses the indexes of deleted surfaces.
  if storage.pocket_area then storage.pocket_area[surface.index] = nil end
  return surface
end

local function get_or_create_pocket_surface(player)
  local surface = game.surfaces[pocket_surface_name(player)] or create_pocket_surface(player)
  if storage.pocket_setup and storage.pocket_setup[surface.index] then
    repeat until setup_step(surface)
  else
    -- Migrate if chests are missing or are the old normal-quality configuration.
    local chests = surface.find_entities_filtered({name = PD_CHEST})
    local needs_migration = #chests ~= 4
    if not needs_migration then
      for _, chest in pairs(chests) do
        if chest.quality.name == "normal" then needs_migration = true break end
      end
    end
    if needs_migration then
      for _, chest in pairs(chests) do
        local inv = chest.get_inventory(defines.inventory.chest)
        if inv then
          for i = 1, #inv do
            local stack = inv[i]
            if stack.valid_for_read then
              local inserted = player.insert({name = stack.name, count = stack.count, quality = stack.quality.name})
              if inserted < stack.count then
                surface.spill_item_stack{position = chest.position, stack = {name = stack.name, count = stack.count - inserted, quality = stack.quality.name}, enable_looted = true}
              end
            end
          end
        end
        chest.destroy()
      end
      for _, tier in ipairs(PD_CHEST_TIERS) do
        surface.create_entity({name = PD_CHEST, position = tier.pos, quality = tier.quality, force = "player"})
      end
    end
  end
  surface.set_property("pocket-magnitude", 1)
  surface.set_property("pocket-construction-access", construction_unlocked(player.force) and 1 or 0)
  return surface
end

-- ─── Warp effect ─────────────────────────────────────────────────────────────
-- Rabbasca's warp smoke on the player for WARP_DELAY ticks before the jump and again on
-- arrival; without Rabbasca, an explosion at both ends of the jump instead.
local WARP_DELAY = 30

-- Around the middle of the body; a character's position is at its feet.
local function smoke_on(player)
  local character = player.character
  if not character then return end
  warp_smoke.play_once(character.surface, {entity = character, offset = {0, -0.7}}, WARP_DELAY, 1)
end

local function explode(surface, position)
  if not warp_smoke.AVAILABLE then surface.create_entity({name = "big-explosion", position = position}) end
end

local function exit_pocket_dimension(player)
  if not is_in_pocket_dimension(player) then return end
  if not has_pocket_generator(player) then
    player.print({"armor-adventure.pocket-dimension-no-generator"})
    local ret = storage.pocket_dim_return[player.index]
    player.exit_remote_view()
    player.teleport({0, (ret and ret.hq or PD_HALF) - 2}, player.physical_surface)
    return
  end
  local ret = storage.pocket_dim_return[player.index]
  if not ret then return end
  -- In 2.1 teleport no longer leaves remote view; leave it first so the character moves.
  player.exit_remote_view()
  local pd_surface = player.physical_surface
  local pd_pos     = {x = player.physical_position.x, y = player.physical_position.y}
  player.teleport(ret.position, ret.surface)
  explode(pd_surface, pd_pos)
  explode(ret.surface, ret.position)
  smoke_on(player)
  storage.pocket_dim_return[player.index] = nil
  player.set_shortcut_toggled("pocket-dimension-toggle", false)
end

-- A tiny view of the destination in the corner of the screen during the smoke. Drawing it makes
-- the game load the textures there before the jump rather than after it, which matters when
-- video memory is nearly full.
local PRELOAD_CAMERA = "armor-adventure-pocket-preload"

local function close_preload_camera(player)
  local camera = player.gui.screen[PRELOAD_CAMERA]
  if camera then camera.destroy() end
end

local function open_preload_camera(player, surface, position)
  close_preload_camera(player)
  local camera = player.gui.screen.add{type = "camera", name = PRELOAD_CAMERA,
    position = position, surface_index = surface.index, zoom = 0.06, ignored_by_interaction = true}
  camera.style.width  = 64
  camera.style.height = 64
end

-- Can the player go in? Tells them why not.
local function may_enter(player)
  if not player.character or is_in_pocket_dimension(player) then return false end
  if not armor.has_tech(player, "pocket-dimension") then
    player.print({"armor-adventure.pocket-dimension-locked"})
    return false
  end
  if not has_pocket_generator(player) then
    player.print({"armor-adventure.pocket-dimension-no-generator"})
    return false
  end
  return true
end

local function enter_pocket_dimension(player)
  if not may_enter(player) then return end

  player.exit_remote_view()
  local q_level      = get_pdg_quality_level(player)
  local hq           = quality_to_half(q_level)
  local origin_surface = player.physical_surface
  local origin_pos     = {x = player.physical_position.x, y = player.physical_position.y}
  storage.pocket_dim_return[player.index] = {
    position = {x = origin_pos.x, y = origin_pos.y},
    surface  = origin_surface,
    hq       = hq,
  }
  local surface  = get_or_create_pocket_surface(player)
  apply_pocket_area(surface, q_level, construction_unlocked(player.force))
  local dest_pos = {0, hq - 4}
  explode(origin_surface, origin_pos)
  player.teleport(dest_pos, surface)
  explode(surface, dest_pos)
  smoke_on(player)
  player.set_shortcut_toggled("pocket-dimension-toggle", true)
end

-- Dimensional Safety Hatch (equipment/combat.lua): can the player be pulled in right now?
function M.can_emergency_enter(player)
  return player.character ~= nil and armor.has_tech(player, "pocket-dimension")
     and has_pocket_generator(player) and not is_in_pocket_dimension(player)
end

-- Pulls the player into their pocket dimension at once, out of any vehicle first. Returns true if
-- they arrived.
function M.emergency_enter(player)
  if not M.can_emergency_enter(player) then return false end
  if player.driving then player.driving = false end
  warp_smoke.play_once(player.physical_surface, player.physical_position, WARP_DELAY, 1)
  enter_pocket_dimension(player)
  return is_in_pocket_dimension(player)
end

-- Starts the way in or out: smoke now, the jump WARP_DELAY ticks later, by M.on_tick_3. Until
-- then the destination is made ready.
-- storage.pocket_pending: player_index -> {entering, due}.
local function begin(player, entering)
  local pending = storage.pocket_pending or {}
  storage.pocket_pending = pending
  if pending[player.index] or not player.character then return end
  if entering then
    if not may_enter(player) then return end
  elseif not has_pocket_generator(player) then
    exit_pocket_dimension(player)  -- refuses, and puts them back inside
    return
  end
  player.exit_remote_view()
  pending[player.index] = {entering = entering, due = game.tick + WARP_DELAY}
  smoke_on(player)
  if entering then
    local surface = game.surfaces[pocket_surface_name(player)] or create_pocket_surface(player)
    open_preload_camera(player, surface, {0, quality_to_half(get_pdg_quality_level(player)) - 4})
  else
    local ret = storage.pocket_dim_return[player.index]
    if ret and ret.surface.valid then open_preload_camera(player, ret.surface, ret.position) end
  end
end

-- From control.lua's existing 3-tick handler: one next() check while nobody is on the way.
-- Everything is checked again, since the player may have died or taken off the armor.
function M.on_tick_3()
  local pending = storage.pocket_pending
  if not (pending and next(pending)) then return end
  for player_index, job in pairs(pending) do
    local player = game.get_player(player_index)
    if game.tick >= job.due then
      pending[player_index] = nil
      if player then close_preload_camera(player) end
      if player and player.character then
        if job.entering then enter_pocket_dimension(player) else exit_pocket_dimension(player) end
      end
    elseif job.entering and player and player.character then
      -- A new room: one step each time, then its area.
      local surface = game.surfaces[pocket_surface_name(player)]
      if surface and storage.pocket_setup and storage.pocket_setup[surface.index] and setup_step(surface) then
        apply_pocket_area(surface, get_pdg_quality_level(player), construction_unlocked(player.force))
      end
    end
  end
end

-- Mods changed, and maybe the tiles with them: check every room in full on the next visit.
function M.on_configuration_changed()
  storage.pocket_area = nil
end

-- Hotkey and shortcut button.
function M.toggle(player)
  begin(player, not is_in_pocket_dimension(player))
end

-- Researching Pocket Dimension Construction opens existing pocket dimensions to building.
function M.on_research_finished(research)
  if research.name ~= CONSTRUCTION_TECH then return end
  for _, p in pairs(research.force.players) do
    local surf = game.surfaces[pocket_surface_name(p)]
    if surf then
      surf.set_property("pocket-construction-access", 1)
      local tiles = {}
      for locked, open in pairs({[PD_FLOOR_LOCKED] = PD_FLOOR, [PD_MARKER_LOCKED] = PD_MARKER}) do
        for _, tile in pairs(surf.find_tiles_filtered{name = locked}) do
          tiles[#tiles + 1] = {name = open, position = tile.position}
        end
      end
      if #tiles > 0 then surf.set_tiles(tiles, true, false) end
    end
  end
end

-- The locked floor's collisions keep out normal flooring, but some mods' ignores them (Solar
-- Halo's, tested 2026-12-29), and could then be built on: undo it and give the items back.
function M.on_built_tile(event)
  local surface = game.surfaces[event.surface_index]
  if not (surface and is_pocket_dim_surface(surface)) then return end
  local tiles, count = {}, 0
  for _, tile in pairs(event.tiles) do
    local old = tile.old_tile.name
    if old == PD_FLOOR_LOCKED or old == PD_MARKER_LOCKED then
      count = count + 1
      tiles[count] = {name = old, position = tile.position}
    end
  end
  if count == 0 then return end
  surface.set_tiles(tiles, true, false)
  if not event.item then return end
  local stack = {name = event.item.name, count = count, quality = event.quality and event.quality.name or nil}
  local player = event.player_index and game.get_player(event.player_index)
  local inserted = player and player.character and player.insert(stack) or 0
  if inserted < count then
    stack.count = count - inserted
    surface.spill_item_stack({position = tiles[1].position, stack = stack, enable_looted = true})
  end
end

-- Block access to tiered pocket chests whose quality exceeds the player's PDG quality.
-- Returns true if the entity was a pocket chest.
function M.on_gui_opened(player, entity)
  if entity.name ~= PD_CHEST then return false end
  if get_pdg_quality_level(player) < entity.quality.level then
    player.opened = nil
    player.print({"armor-adventure.pocket-dimension-chest-locked"})
  end
  return true
end

-- Pocket dimension exit: walk south through the gap in the south wall.
function M.on_player_changed_position(player)
  local pd_ret = storage.pocket_dim_return[player.index]
  if pd_ret and player.physical_surface.name == pocket_surface_name(player) then
    local pos = player.physical_position
    if pos.y >= (pd_ret.hq or PD_HALF) and math.abs(pos.x) < 1.5 then
      begin(player, false)
    end
  end
end

-- Returns true if the chunk belongs to a pocket dimension (and was handled).
function M.on_chunk_generated(event)
  if not is_pocket_dim_surface(event.surface) then return false end
  void_outside_room(event.surface, event.area)
  return true
end

return M
