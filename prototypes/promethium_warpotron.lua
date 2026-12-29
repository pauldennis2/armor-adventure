-- Promethium Warpotron (Rabbasca Underground only; runtime: equipment/promethium_warpotron.lua).
--
-- Rabbasca Underground's Warpotron ("rabbasca-ufo") is a flying spidertron: one invisible
-- zero-length leg, a collision mask that only hits out-of-map tiles, belt immunity, its
-- own guns. Ours is built the other way round: base's create_spidertron() at the
-- Promethium Spidertron's scale (body, boxes and height scaled for us), then the
-- Warpotron's flight setup on top. Then the Promethium Spidertron's health, resistances,
-- regen and the "armor-adventure-spider" grid category, so the same equipment fits.
--
-- Deliberately NOT copied: the Warpotron's burner (warp-cell fuel) and its created_effect
-- script triggers. Rabbasca's runtime reads the burner of everything those triggers
-- register (fuel tethering, fleet summon, re-registration on a new Underground), so with
-- a void energy source ours must stay out of their lists. It warps by our own script.
--
-- Loaded after prototypes/promethium_spider.lua (grid category, stats to copy).

if not mods["rabbasca-underground"] then return end

local ufo      = data.raw["spider-vehicle"]["rabbasca-ufo"]
local ufo_leg  = data.raw["spider-leg"]["rabbasca-ufo-leg"]
local ufo_item = data.raw["item-with-entity-data"]["rabbasca-ufo"]
local prom     = data.raw["spider-vehicle"]["promethium-spidertron"]
if not (ufo and ufo_leg and ufo_item and prom) then return end

local NAME     = "promethium-warpotron"
local LEG      = NAME .. "-leg"
local GRID     = NAME .. "-equipment-grid"
local CATEGORY = "armor-adventure-spider"
local SCALE    = 1.7  -- the Promethium Spidertron's 1.5, plus ~13%
-- Top speed. A spider's leg speed and acceleration don't set it (5x both: no change);
-- how far ahead the leg steps and how hard it pulls the torso do. Doubling both gave
-- 1.5x the Warpotron's (headless autopilot, at full speed, 2026-12-23: 23.2 vs 15.2-15.7
-- tiles/s). Either alone x4 (step) or x3 (pull) does about the same.
local STEP_DISTANCE = 2.3  -- 2.3 and 2.3: 26.4 tiles/s, +14% over 2 and 2 (same test)
local PULL          = 2.3
local TRUNK         = 30   -- the Warpotron's 20, plus 50%
local MAP_ICON_SCALE = 0.75  -- vanilla spidertron 0.5: easier to find on the map
local TINT     = {r = 1, g = 0.45, b = 0.4, a = 1}  -- the Promethium Spidertron's red

local HIDDEN = not require("__armor-adventure__.features").promethium_warpotron

create_spidertron({
  name               = NAME,
  scale              = SCALE,
  leg_scale          = 1,
  leg_thickness      = 1,
  leg_movement_speed = 1,
})
local spider = data.raw["spider-vehicle"][NAME]

-- Flight: drop the eight generated legs for one copy of the Warpotron's invisible leg.
for _, leg_spec in ipairs(spider.spider_engine.legs) do
  data.raw["spider-leg"][leg_spec.leg] = nil
end
local leg = table.deepcopy(ufo_leg)
leg.name = LEG
leg.movement_based_position_selection_distance = ufo_leg.movement_based_position_selection_distance * STEP_DISTANCE
leg.stretch_force_scalar                       = ufo_leg.stretch_force_scalar * PULL
spider.spider_engine.legs = {
  {leg = LEG, mount_position = {0, 0}, ground_position = {0, 0}, walking_group = 1},
}
spider.collision_mask           = table.deepcopy(ufo.collision_mask)
spider.has_belt_immunity        = true
spider.allow_remote_driving     = true
spider.torso_rotation_speed     = ufo.torso_rotation_speed
spider.torso_bob_speed          = ufo.torso_bob_speed
spider.height                   = ufo.height * SCALE
spider.alert_icon_shift         = {0, -spider.height}
spider.guns                     = table.deepcopy(ufo.guns)
spider.automatic_weapon_cycling = ufo.automatic_weapon_cycling
spider.energy_source            = {type = "void"}  -- no fuel at all

-- Promethium Spidertron stats.
spider.max_health       = prom.max_health
spider.resistances      = table.deepcopy(prom.resistances)
spider.healing_per_tick = prom.healing_per_tick
spider.inventory_size   = TRUNK
spider.equipment_grid   = GRID

-- Many small hits (Castra's gun turrets) should wear it down slowly: more than the
-- spidertron's 20/65. Through equipment/battle_kit.lua these also protect its plating.
for _, r in ipairs(spider.resistances) do
  if r.type == "physical" then r.decrease, r.percent = 60, 75 end
end

-- Fireproof: it flies, so burning ground shouldn't hurt it. Ground fire hits the body and
-- the invisible leg separately and both pass damage on, so both need the resistance; the
-- flag keeps burning stickers off. (Castra's enemy flame upgrades beat the spidertron's
-- 15 flat resistance: headless test, 2026-12-24.) Direct flamethrower hits do nothing either.
local function make_fireproof(proto)
  proto.resistances = proto.resistances or {}
  for _, r in ipairs(proto.resistances) do
    if r.type == "fire" then r.decrease, r.percent = 0, 100; return end
  end
  table.insert(proto.resistances, {type = "fire", percent = 100})
end
make_fireproof(spider)
make_fireproof(leg)
spider.flags = table.deepcopy(spider.flags or {})
table.insert(spider.flags, "not-flammable")

-- Bigger, dark red map icon (same tint as the Promethium Spidertron's).
local MAP_TINT = {r = 0.6, g = 0.1, b = 0.08, a = 1}
for _, key in ipairs({"minimap_representation", "selected_minimap_representation"}) do
  local rep = table.deepcopy(spider[key])
  if rep then
    rep.scale = MAP_ICON_SCALE
    rep.tint  = MAP_TINT
    spider[key] = rep
  end
end

-- Warpotron icon, Promethium red. Placeholder.
local function tinted_icons(proto)
  if proto.icons then
    local icons = table.deepcopy(proto.icons)
    for _, layer in ipairs(icons) do layer.tint = TINT end
    return icons
  end
  return {{icon = proto.icon, icon_size = proto.icon_size, tint = TINT}}
end
spider.icons = tinted_icons(ufo)
spider.icon  = nil

local item = table.deepcopy(ufo_item)
item.name         = NAME
item.place_result = NAME
item.icons        = tinted_icons(ufo_item)
item.icon         = nil
item.subgroup     = "armor-adventure-machines"
item.order        = "s[promethium-spidertron]-w[promethium-warpotron]"

if HIDDEN then
  spider.hidden, spider.hidden_in_factoriopedia = true, true
  item.hidden,   item.hidden_in_factoriopedia   = true, true
end

data:extend({
  leg,
  item,
  {
    type                 = "equipment-grid",
    name                 = GRID,
    width                = 12,  -- Promethium Spidertron size; Warpotron's is vanilla 10x6
    height               = 10,
    equipment_categories = {CATEGORY},
  },
  -- The Warpotron plus the Promethium Spidertron's other ingredients. The Unobtanium Core
  -- is unique (one at a time, from the Aquilo cryovault: equipment/promethium_spider.lua).
  -- Tech is a placeholder.
  {
    type            = "recipe",
    name            = NAME,
    hidden          = HIDDEN,
    enabled         = false,
    energy_required = 30,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "rabbasca-ufo",                 amount = 1},
      {type = "item", name = "promethium-core-equipment",    amount = 1},
      {type = "item", name = "nauvis-armor-piece",           amount = 1},  -- Ablative Chitocarbon Shell
      {type = "item", name = "promethium-armor-electronics", amount = 1},  -- Superconducting Telemetry Core
      {type = "item", name = "unobtanium-core",              amount = 1},
    },
    results             = {{type = "item", name = NAME, amount = 1}},
    castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file
  },
  -- More Cryovault Unobtanium Keys (the vault holds one): from what leaves the Underground,
  -- its warpfield science packs. The key's quality sets the core's, and the packs can be
  -- raised in quality by recycling them into themselves (data-final-fixes.lua).
  -- Assemblers ("crafting") or the Armor Forging Station. Quality yes, productivity no.
  {
    type               = "recipe",
    name               = "cryovault-unobtanium-key",
    hidden             = HIDDEN,
    enabled            = false,
    energy_required    = 10,
    categories         = {"crafting", "armor-forging"},
    allow_quality      = true,
    allow_productivity = false,
    ingredients = {
      {type = "item", name = "rabbasca-warpfield-science-pack", amount = 25},
      {type = "item", name = "cryovault-access-card",           amount = 1},
    },
    results             = {{type = "item", name = "cryovault-unobtanium-key", amount = 1}},
    castra_prime_ignore = true,
  },
  {
    type          = "technology",
    name          = NAME,
    hidden        = HIDDEN,
    icons         = tinted_icons(ufo_item),
    prerequisites = {"forge-promethium-armor", "rabbasca-ufo"},
    unit = {
      count = 50000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"metallurgic-science-pack",     1},
        {"agricultural-science-pack",    1},
        {"electromagnetic-science-pack", 1},
        {"cryogenic-science-pack",       1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = NAME},
      {type = "unlock-recipe", recipe = "cryovault-unobtanium-key"},
    },
  },
})
