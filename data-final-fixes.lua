-- Parses Factorio energy strings like "240kW", "20kJ", or bare numbers.
local function parse_energy(val)
  if type(val) == "number" then return val end
  if type(val) ~= "string" then return 0 end
  if val == "infinite" then return math.huge end
  local num = tonumber(val:match("^([%d%.]+)")) or 0
  local prefix = val:match("^[%d%.]+([kMGTP]?)")
  local mult = {k=1e3, K=1e3, M=1e6, G=1e9, T=1e12, P=1e15}
  return num * (mult[prefix] or 1)
end

-- Poll energy-shield-equipment prototypes for the best stats.
-- Only consider shields whose name contains "energy-shield" and whose categories
-- include one accepted by the mk2 grid — this excludes mod-added outlier shields.
local mk2_grid_cats = {["armor"] = true, ["armor-adventure-mk2"] = true}
local best_hp    = 0
local best_regen = 0  -- HP/second

for name, eq in pairs(data.raw["energy-shield-equipment"] or {}) do
  if name ~= "regenerative-plating" and name:find("energy%-shield") then
    local fits_grid = false
    for _, cat in pairs(eq.categories or {}) do
      if mk2_grid_cats[cat] then fits_grid = true; break end
    end
    if fits_grid then
      best_hp = math.max(best_hp, eq.max_shield_value or 0)

      local cost = parse_energy(eq.energy_per_shield or 0)
      local flow = (eq.energy_source and parse_energy(eq.energy_source.input_flow_limit or 0)) or 0
      if cost > 0 and flow > 0 and flow ~= math.huge then
        best_regen = math.max(best_regen, flow / cost)
      end
    end
  end
end

-- Fallback to vanilla mk1 baseline (50 HP, 240kW/20kJ = 12 HP/sec)
if best_hp    == 0 then best_hp    = 50 end
if best_regen == 0 then best_regen = 12 end

local REGEN_SECONDS   = 900
local HP_FACTOR       = 40 / 3   -- 6000 HP where the best shield has 450
local ENERGY_PER_HP   = 10000    -- J

local our_hp    = math.floor(best_hp * HP_FACTOR + 0.5)
local our_regen = math.max(1, math.ceil(our_hp / REGEN_SECONDS))
log("[armor-adventure] Regenerative Plating: best_hp=" .. best_hp .. "  our_hp=" .. our_hp .. "  our_regen=" .. our_regen .. " HP/s")

-- Flow limit set to exactly what the target regen rate requires. Buffered energy turns into
-- shield at once, so the buffer holds only a second's worth of the (boosted) regen.
local regen = data.raw["energy-shield-equipment"]["regenerative-plating"]
if regen then
  regen.max_shield_value = our_hp
  regen.energy_per_shield = ENERGY_PER_HP .. "J"
  regen.energy_source = {
    type = "electric",
    buffer_capacity = (our_regen * 3 * ENERGY_PER_HP) .. "J",
    input_flow_limit = (our_regen * ENERGY_PER_HP) .. "W",
    usage_priority = "secondary-input",
  }

  -- Promethium Core ("the Intensifier"): triple regen. Swapped in by
  -- equipment/promethium_core.lua; takes out as the normal plating.
  local intensified = table.deepcopy(regen)
  intensified.name                    = "regenerative-plating-intensified"
  intensified.localised_name          = {"equipment-name.regenerative-plating"}
  intensified.take_result             = "regenerative-plating"
  intensified.hidden_in_factoriopedia = true
  intensified.energy_source.input_flow_limit = (our_regen * 3 * ENERGY_PER_HP) .. "W"
  data:extend({intensified})
end

-- Shield Matrix: nine of the shield it is built from (prototypes/shield_matrix.lua). Set here
-- because the MK3's numbers change after our data stage.
do
  local MATRIX_SHIELDS = 9
  local shields = data.raw["energy-shield-equipment"]
  local matrix  = shields["shield-matrix-equipment"]
  local single  = shields["energy-shield-mk3-equipment"] or shields["energy-shield-mk2-equipment"]
  if matrix and single then
    local source = single.energy_source
    matrix.max_shield_value  = single.max_shield_value * MATRIX_SHIELDS
    matrix.energy_per_shield = single.energy_per_shield
    matrix.energy_source.buffer_capacity  = (parse_energy(source.buffer_capacity) * MATRIX_SHIELDS) .. "J"
    matrix.energy_source.input_flow_limit = (parse_energy(source.input_flow_limit) * MATRIX_SHIELDS) .. "W"
  end
end

-- Pocket Dimension Generator: power = best other generator-equipment * 1.5.
-- Scanned here so it automatically scales if other mods add stronger generators.
local best_gen = 0
for name, eq in pairs(data.raw["generator-equipment"] or {}) do
  if name ~= "pocket-dimension-generator" then
    best_gen = math.max(best_gen, parse_energy(eq.power or 0))
  end
end
if best_gen == 0 then best_gen = 2500000 end  -- 2.5 MW fallback (vanilla fusion reactor)

local pdg = data.raw["generator-equipment"]["pocket-dimension-generator"]
if pdg then
  pdg.power = math.floor(best_gen * 1.5 / 1000) .. "kW"

  -- Promethium Core: 50% more power. Swapped in by equipment/promethium_core.lua; takes out
  -- as the normal generator.
  local intensified = table.deepcopy(pdg)
  intensified.name                    = "pocket-dimension-generator-intensified"
  intensified.localised_name          = {"equipment-name.pocket-dimension-generator"}
  intensified.take_result             = "pocket-dimension-generator"
  intensified.hidden_in_factoriopedia = true
  intensified.power                   = math.floor(best_gen * 1.5 * 1.5 / 1000) .. "kW"
  data:extend({intensified})
end

-- personal-beacon variants are non-minable and must not have next_upgrade (other mods, e.g. Bob's, set it on all beacons).
-- They also never freeze: Space Age gives the vanilla beacon 400kW heating_energy, which the
-- copies inherit, and a beacon riding along with the player can't be heated.
-- The personal biobeacon takes its allowed effects (productivity, and quality when Tenebris's
-- setting allows it) and module categories from Tenebris's biobeacon, after Tenebris and
-- its compat code (e.g. alien modules) have finished with it.
local biobeacon = data.raw["beacon"]["biobeacon"]
for _, suffix in ipairs({"", "-uncommon", "-rare", "-epic", "-legendary"}) do
  for _, kind in ipairs({"personal-beacon", "personal-biobeacon"}) do
    local pb = data.raw["beacon"][kind .. suffix]
    if pb then
      pb.next_upgrade   = nil
      pb.heating_energy = "0W"
      if kind == "personal-biobeacon" and biobeacon then
        pb.allowed_effects           = table.deepcopy(biobeacon.allowed_effects)
        pb.allowed_module_categories = table.deepcopy(biobeacon.allowed_module_categories)
      end
    end
  end
end

-- Pocket dimension: disallow containers and solar panels on any surface with pocket-magnitude > 0.
-- Uses the native surface_conditions system so placement is blocked before it happens.
local pocket_condition = {property = "pocket-magnitude", max = 0}
for _, type_name in ipairs({"container", "logistic-container", "solar-panel"}) do
  for _, proto in pairs(data.raw[type_name] or {}) do
    proto.surface_conditions = proto.surface_conditions or {}
    proto.surface_conditions[#proto.surface_conditions + 1] = pocket_condition
  end
end

local roboport_condition = {property = "pocket-construction-access", min = 1}
for _, proto in pairs(data.raw["roboport"] or {}) do
  proto.surface_conditions = proto.surface_conditions or {}
  proto.surface_conditions[#proto.surface_conditions + 1] = roboport_condition
end

-- Pentapod tissue samples: recycle into themselves instead of enemy-biomass.
local pts_r = data.raw["recipe"]["pentapod-tissue-samples-recycling"]
if pts_r then
  pts_r.results = {{type = "item", name = "pentapod-tissue-samples", amount = 1, independent_probability = 0.25}}
end

-- Flag each planet as its native surface so surface_conditions can gate entity placement.
-- Factorissimo copies planets into "<planet>-factory-floor" in its data-updates, before
-- this runs, so the floor gets the flag too: building inside a factory there still counts.
for _, name in pairs({"nauvis", "aquilo", "fulgora", "gleba"}) do
  for _, surface_name in pairs({name, name .. "-factory-floor"}) do
    local planet = data.raw["planet"][surface_name]
    if planet then
      planet.surface_properties = planet.surface_properties or {}
      planet.surface_properties[name .. "-native"] = 1
    end
  end
end


-- Panglia: essence-of-speed may only be planted in compute farms.
if mods["panglia_planet"] and mods["Moshine"] then
    local ESSENCE = "panglia-essence-of-speed"
    local towers  = data.raw["agricultural-tower"] or {}

    -- Moshine's compute farm, plus Tenebris Prime's bioluminescent copy of it (copied
    -- before this stage, so it doesn't inherit the seed from the original).
    for _, name in pairs({"processing-grid", "bioluminescent-processing-grid"}) do
        local pg = towers[name]
        if pg and pg.accepted_seeds then
            local present = false
            for _, s in pairs(pg.accepted_seeds) do if s == ESSENCE then present = true end end
            if not present then table.insert(pg.accepted_seeds, ESSENCE) end
        end
    end

    -- A tower with no accepted_seeds accepts *every* seed (e.g. Tenebris Prime's
    -- bioluminescent-agricultural-tower), which would include essence. Give such towers
    -- an explicit list of every plantable item except essence: same behaviour, minus ours.
    local all_but_essence
    for _, tower in pairs(towers) do
        if tower.accepted_seeds == nil then
            if not all_but_essence then
                all_but_essence = {}
                for item_type in pairs(defines.prototypes.item) do
                    for name, item in pairs(data.raw[item_type] or {}) do
                        if item.plant_result and name ~= ESSENCE then
                            all_but_essence[#all_but_essence + 1] = name
                        end
                    end
                end
                table.sort(all_but_essence)
            end
            if #all_but_essence > 0 then
                tower.accepted_seeds = table.deepcopy(all_but_essence)
            end
        end
    end
end

-- Panglia: inject a script trigger as the first effect on the atomic-rocket so we
-- can detect nuke detonations before area damage fires (beacons still alive at that point).
if mods["panglia_planet"] then
    local rocket = data.raw["projectile"]["atomic-rocket"]
    if rocket and rocket.action and rocket.action.action_delivery then
        table.insert(rocket.action.action_delivery.target_effects, 1, {
            type      = "script",
            effect_id = "armor_adventure_nuke_on_panglia",
        })
    end
end

-- Lightweight textures: when custom textures are disabled, replace the AFS and Harvester
-- graphics_set with sprites from already-loaded companion mods (zero extra VRAM cost).
-- Falls back to vanilla assembling-machine-3 if neither companion mod is present.
if not settings.startup["armor-adventure-custom-textures"].value then
  local function am3_graphics()
    local am3 = data.raw["assembling-machine"]["assembling-machine-3"]
    return am3 and {icon = am3.icon, icon_size = am3.icon_size, graphics_set = am3.graphics_set}
  end

  -- Purple tint so the borrowed art still reads as the AFS. Applied to every sprite
  -- layer except shadows and glow (the green atom emission stays green, as in the custom art).
  -- The entity keeps the mod's own 64 px AFS icon (cheap) so it matches the item.
  local AFS_PURPLE = {r = 0.72, g = 0.5, b = 1, a = 1}
  local function tint_afs(t)
    if type(t) ~= "table" then return end
    if (t.filename or t.filenames or t.stripes) and not t.draw_as_shadow and not t.draw_as_glow then
      t.tint = AFS_PURPLE
    end
    for _, v in pairs(t) do tint_afs(v) end
  end

  local afs = data.raw["assembling-machine"]["armor-forging-station"]
  if afs then
    if mods["castra-prime-assets"] then
      local CP = "__castra-prime-assets__/graphics/atom-forge/"
      afs.graphics_set = {
        reset_animation_when_frozen = true,
        animation = { layers = {
          { filename = CP.."atom-forge-hr-shadow.png",
            width = 900, height = 500, frame_count = 1, repeat_count = 64,
            draw_as_shadow = true, animation_speed = 0.3, scale = 0.33, shift = {0,-1} },
          { filename = CP.."atom-forge-hr-animation-1.png",
            width = 400, height = 480, frame_count = 64, line_length = 8,
            animation_speed = 0.3, scale = 0.33, shift = {0,-1} },
          { filename = CP.."atom-forge-hr-emission-1.png",
            width = 400, height = 480, frame_count = 64, line_length = 8,
            animation_speed = 0.3, scale = 0.33, shift = {0,-1},
            draw_as_glow = true, blend_mode = "additive" },
        }},
      }
    else
      local fb = am3_graphics()
      if fb then afs.graphics_set = table.deepcopy(fb.graphics_set) end  -- copy: tinted below
    end
    tint_afs(afs.graphics_set)
  end

  local harvester = data.raw["assembling-machine"]["harvester"]
  if harvester then
    if mods["apia"] then
      local AP = "__apia__/graphics/entity/biosynthesizer/"
      harvester.icon      = "__apia__/graphics/icons/biosynthesizer-apia.png"
      harvester.icon_size = 64
      harvester.graphics_set = {
        animation = { layers = {
          { filename = AP.."biosynthesizer-animation.png",
            width = 500, height = 500, frame_count = 60, line_length = 8,
            animation_speed = 0.3, scale = 0.32, shift = {0,-0.35} },
          { filename = AP.."biosynthesizer-shadow.png",
            width = 900, height = 700, frame_count = 1, repeat_count = 60,
            draw_as_shadow = true, animation_speed = 0.3, scale = 0.32, shift = {0,-0.35} },
        }},
        frozen_patch = {
          filename = AP.."biosynthesizer-frozen.png",
          width = 500, height = 500, frame_count = 60, line_length = 8,
          animation_speed = 0.3, scale = 0.32, shift = {0,-0.35},
        },
        working_visualisations = {{
          fadeout = true, effect = "flicker",
          animation = {
            filename = AP.."biosynthesizer-emission.png",
            width = 500, height = 500, frame_count = 60, line_length = 8,
            animation_speed = 0.3, priority = "extra-high",
            blend_mode = "additive", draw_as_glow = true,
            scale = 0.32, shift = {0,-0.35},
          },
        }},
      }
    else
      -- AM3 art is drawn for 3×3; the harvester is 5×5, so scale sprites and shifts by 5/3.
      -- Deepcopy first: am3_graphics() returns vanilla's own table.
      local fb = am3_graphics()
      if fb then
        local factor = 5 / 3
        local function scale_art(t)
          if type(t) ~= "table" then return end
          if type(t.scale) == "number" then t.scale = t.scale * factor end
          if type(t.shift) == "table" then
            t.shift = {(t.shift[1] or t.shift.x or 0) * factor, (t.shift[2] or t.shift.y or 0) * factor}
          end
          for k, v in pairs(t) do
            if k ~= "shift" then scale_art(v) end
          end
        end
        local gs = table.deepcopy(fb.graphics_set)
        scale_art(gs)
        harvester.icon         = fb.icon
        harvester.icon_size    = fb.icon_size
        harvester.graphics_set = gs
      end
    end
  end

  -- Tenebris Prime copies machines as "bioluminescent-<name>" in data-updates, before the
  -- swap above, so its copies would still reference the full custom sheets (and load them
  -- into VRAM). Give the copies the swapped art too; their own glow patch is kept.
  for _, name in pairs({"armor-forging-station", "harvester"}) do
    local base = data.raw["assembling-machine"][name]
    local copy = data.raw["assembling-machine"]["bioluminescent-" .. name]
    if base and copy then
      copy.graphics_set = table.deepcopy(base.graphics_set)
      copy.icon, copy.icon_size, copy.icons = base.icon, base.icon_size, base.icons
    end
  end
end

-- Tenebris Prime's bioluminescent AFS item is a deep copy of ours, so it also has
-- place_as_equipment_result = the AFS equipment. With two items claiming that equipment,
-- the engine turned AFS equipment spilled from a consumed armor into the bioluminescent
-- item. Only the real AFS item may become the equipment.
do
  for _, item_type in pairs({"item", "item-with-entity-data"}) do
    local copy = data.raw[item_type] and data.raw[item_type]["bioluminescent-armor-forging-station"]
    if copy then copy.place_as_equipment_result = nil end
  end
end

-- Neural override dart: only the player's rocket launcher may fire it (rocket turrets
-- can't, since the dart has its own ammo category). Append rather than replace, in case
-- another mod already gave the launcher extra categories.
do
  local launcher = data.raw["gun"] and data.raw["gun"]["rocket-launcher"]
  local ap = launcher and launcher.attack_parameters
  if ap then
    local cats = ap.ammo_categories or {ap.ammo_category}
    table.insert(cats, "neural-override-dart")
    ap.ammo_categories = cats
    ap.ammo_category   = nil
  end
end

-- Personal Warp Pylon: invisible assembling-machine deepcopy of rabbasca-warp-pylon.
-- Must be a crafting machine so Rabbasca's warp dispatch cycle (awake → trigger item → attempt_build_ghost) works.
-- Graphics stripped via empty graphics_set so nothing is rendered.
if mods["planet-rabbasca"] and require("__armor-adventure__.features").rabbasca then
  -- vault-entry-portal: restrict placement to Rabbasca using its own surface-condition API.
  local portal = data.raw["container"]["vault-entry-portal"]
  if portal then Rabbasca.only_on_harenic_surface(portal) end

  local src = data.raw["assembling-machine"]["rabbasca-warp-pylon"]
  if src then
    local personal_pylon                    = table.deepcopy(src)
    personal_pylon.name                     = "armor-adventure-personal-warp-pylon"
    personal_pylon.next_upgrade             = nil
    personal_pylon.minable                  = nil
    personal_pylon.allow_copy_paste         = false
    personal_pylon.collision_box            = {{-0.01, -0.01}, {0.01, 0.01}}
    personal_pylon.collision_mask           = {layers = {}}
    personal_pylon.selection_box            = {{-0.01, -0.01}, {0.01, 0.01}}
    personal_pylon.factoriopedia_simulation = nil
    personal_pylon.graphics_set             = {}
    personal_pylon.heating_energy           = "0W"  -- rides along with the player; must never freeze
    -- Rabbasca keeps the warp-sequence recipe set whenever anything is queued in range (even if it
    -- can't be warped yet), so the alt-mode recipe icon would hover over the player. Hide it, and the
    -- alt-mode icons for its speedup modules / trash slots. The warp smoke at the target remains.
    personal_pylon.show_recipe_icon         = false
    personal_pylon.show_recipe_icon_on_map  = false
    personal_pylon.icons_positioning        = {
      {inventory_index = defines.inventory.crafter_modules, max_icon_rows = 0},
      {inventory_index = defines.inventory.crafter_trash,   max_icon_rows = 0},
    }
    personal_pylon.icon_draw_specification  = {scale = 0}
    personal_pylon.tile_buildability_rules  = nil  -- EARS flooring rule; it follows the player anywhere
    personal_pylon.flags = {
      "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable",
    }
    data:extend({personal_pylon})

    -- Rabbasca's extension point: entity names in this mod-data are treated as warp pylons.
    -- Rabbasca then registers ours on script_raised_built, re-registers it on
    -- script_raised_teleported, and unregisters it when it is destroyed.
    local warpers = data.raw["mod-data"]["rabbasca-warpers"]
    if warpers and warpers.data.pylons then
      warpers.data.pylons["armor-adventure-personal-warp-pylon"] = true
    end
  end
end

-- ── Resistance Field Generator (equipment/resistance_field_generator.lua) ─────────────────
-- CC sticker = slows movement (any movement modifier below 1) and deals no damage over
-- time; fire is left out so flamethrowers don't raise a script event per burning biter.
-- Every create-sticker effect that applies one gets trigger_created_entity = true, which
-- makes the engine raise on_trigger_created_entity when it lands. Runs once at load:
-- walks all prototypes, skipping graphics/sound tables, which never hold triggers.
do
  local cc = {}
  for name, sticker in pairs(data.raw["sticker"] or {}) do
    local slows = (sticker.target_movement_modifier or 1) < 1
      or (sticker.target_movement_modifier_from or 1) < 1
      or (sticker.target_movement_modifier_to or 1) < 1
      or (sticker.vehicle_speed_modifier or 1) < 1        -- vehicles (the Promethium Warpotron)
      or (sticker.vehicle_speed_modifier_from or 1) < 1
      or (sticker.vehicle_speed_modifier_to or 1) < 1
    if slows and not sticker.damage_per_tick then cc[name] = true end
  end

  local SKIP = {
    animation = true, animations = true, picture = true, pictures = true, sprite = true,
    sprites = true, graphics_set = true, sound = true, sounds = true, working_sound = true,
    icons = true, layers = true, water_reflection = true, integration_patch = true,
  }
  local seen = {}
  local function walk(t)
    if seen[t] then return end
    seen[t] = true
    if t.type == "create-sticker" and cc[t.sticker] then t.trigger_created_entity = true end
    for k, v in pairs(t) do
      if type(v) == "table" and not SKIP[k] then walk(v) end
    end
  end
  for _, prototypes_of_type in pairs(data.raw) do walk(prototypes_of_type) end

  -- Weakened copies, "<sticker>-cc-reduced-<pct>", one per reduction the generator can give
  -- (10–50% by quality, +20 with a Promethium Core). Reducing a slow by r maps a movement
  -- modifier m to 1 - (1 - m)(1 - r); that is linear in m, so from/to stickers that fade
  -- linearly stay exact. A stun (m = 0) becomes a slow of strength 1 - r.
  local copies = {}
  for name in pairs(cc) do
    local original = data.raw["sticker"][name]
    for pct = 10, 70, 10 do
      local r = pct / 100
      local copy = table.deepcopy(original)
      copy.name   = name .. "-cc-reduced-" .. pct
      copy.hidden = true
      copy.hidden_in_factoriopedia = true
      copy.localised_name = original.localised_name or {"entity-name." .. name}
      for _, field in pairs({"target_movement_modifier", "target_movement_modifier_from",
                             "target_movement_modifier_to", "vehicle_speed_modifier",
                             "vehicle_speed_modifier_from", "vehicle_speed_modifier_to"}) do
        if copy[field] then copy[field] = 1 - (1 - copy[field]) * (1 - r) end
      end
      copies[#copies + 1] = copy
    end
  end
  data:extend(copies)

  data:extend({{type = "mod-data", name = "armor-adventure-cc-stickers", data = cc}})
end

-- ─── Promethium Spidertron grid ──────────────────────────────────────────────────────
-- The spider's grid takes only "armor-adventure-spider" (prototypes/promethium_spider.lua).
-- Every equipment that fits ordinary armor ("armor") gets that category too, so vanilla and
-- other mods' equipment (and the packed Armor Forging Station) still fits. Run last so
-- equipment that other mods add or recategorize is covered. Tables are copied: some are shared.
local SPIDER_CATEGORY = "armor-adventure-spider"
for type_name in pairs(defines.prototypes.equipment) do
  for _, eq in pairs(data.raw[type_name] or {}) do
    if eq.categories then
      local has_armor, has_spider = false, false
      for _, cat in pairs(eq.categories) do
        if cat == "armor" then has_armor = true end
        if cat == SPIDER_CATEGORY then has_spider = true end
      end
      if has_armor and not has_spider then
        eq.categories = table.deepcopy(eq.categories)
        table.insert(eq.categories, SPIDER_CATEGORY)
      end
    end
  end
end

-- ─── Promethium Core description ─────────────────────────────────────────────────────
-- List only the boosts for equipment this load can actually craft: several pieces come
-- from optional planet mods (tesla: Moshine, time stopper: Panglia, combat roboport:
-- Castra, fusion roboport: Vesta). Each bullet key starts with its own line break.
do
  local core_item = data.raw["item"]["promethium-core-equipment"]
  if core_item then
    local BOOSTS = {  -- recipe that makes the boosted equipment -> locale key
      {"personal-tesla-turret",      "core-boost-tesla"},
      {"regenerative-plating",       "core-boost-regen"},
      {"pocket-dimension-generator", "core-boost-pdg"},
      {"personal-time-stopper",      "core-boost-time-stopper"},
      {"personal-combat-roboport",   "core-boost-combat-roboport"},
      {"personal-fusion-roboport",   "core-boost-fusion-roboport"},
      {"resistance-field-generator-equipment", "core-boost-rfg"},
      {"kinetic-reservoir-equipment", "core-boost-reservoir"},
      {"phase-mirror-equipment", "core-boost-phase-mirror"},
      {"point-laser-defense-equipment", "core-boost-point-laser"},
      {"personal-radiative-heater-equipment", "core-boost-heater"},
    }
    local desc = {"", {"armor-adventure.core-intro"}}
    for _, boost in ipairs(BOOSTS) do
      local recipe = data.raw["recipe"][boost[1]]
      if recipe and not recipe.hidden then
        desc[#desc + 1] = {"armor-adventure." .. boost[2]}
      end
    end
    local warpotron = data.raw["recipe"]["promethium-warpotron"]
    if warpotron and not warpotron.hidden then
      desc[#desc + 1] = {"armor-adventure.core-warpotron"}
    end
    desc[#desc + 1] = {"armor-adventure.core-outro"}
    core_item.localised_description = desc
  end
end

-- ─── Personal Tesla Turret damage research ───────────────────────────────────────────
-- The turret has its own ammo category (prototypes/equipment.lua): every "tesla" damage
-- bonus gives it TESLA_RESEARCH_SHARE as much. Its damage is dealt by script, which reads
-- this modifier (quests/gleba.lua); the bonus tab then shows the true figure.
local TESLA_RESEARCH_SHARE = 0.2
for _, tech in pairs(data.raw["technology"]) do
  local extra = {}
  for _, effect in pairs(tech.effects or {}) do
    if effect.type == "ammo-damage" and effect.ammo_category == "tesla" then
      extra[#extra + 1] = {type = "ammo-damage", ammo_category = "personal-tesla",
                           modifier = effect.modifier * TESLA_RESEARCH_SHARE}
    end
  end
  for _, effect in ipairs(extra) do table.insert(tech.effects, effect) end
end

-- ─── Warpfield science pack self-recycling ──────────────────────────────────────────
-- Rabbasca Underground sets auto_recycle = false on its warpfield science pack, so the
-- recycler has no recipe for it, and packs made in the Underground can't be raised in
-- quality on the surface. A self-recycling recipe (the recycler's own generator: 25%
-- comes back, as for ores) lets quality modules in a recycler do it, for quality
-- Cryovault Unobtanium Keys (prototypes/promethium_warpotron.lua). Only if none exists.
do
  local PACK = "rabbasca-warpfield-science-pack"
  local pack
  for type_name in pairs(defines.prototypes.item) do
    pack = pack or (data.raw[type_name] and data.raw[type_name][PACK])
  end
  if pack and mods["recycler"] and require("__armor-adventure__.features").promethium_warpotron
     and not data.raw["recipe"][PACK .. "-recycling"] then
    require("__recycler__.recycling").generate_self_recycling_recipe(pack)
    -- The generator adds its unlock to the "recycling" tech's effects table as it was when
    -- the recycler first loaded; another mod has replaced that table since (2026-12-23),
    -- so the unlock went nowhere. Add it to the live tech, or enable it outright.
    local name = PACK .. "-recycling"
    local tech = data.raw["technology"]["recycling"]
    if tech then
      local has = false
      for _, e in pairs(tech.effects or {}) do
        if e.type == "unlock-recipe" and e.recipe == name then has = true end
      end
      if not has then
        tech.effects = tech.effects or {}
        table.insert(tech.effects, {type = "unlock-recipe", recipe = name, hidden = true})
      end
    else
      data.raw["recipe"][name].enabled = true
    end
  end
end