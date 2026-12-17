-- Personal Fusion Roboport (Vesta): a Promethium Armor personal roboport that comes with
-- 4 to 10 of our own fusion construction robots by quality (runtime: fusion_roboport.lua).
--
-- Design (second pass, 2026-12-14):
--   * The equipment is a real personal roboport, so its bots use the player's inventory
--     for building and deconstructing, and its network follows the character natively.
--   * While there is construction work in the player's roboport area, our bots are
--     put in the player's main inventory; once the work is done and they are back, they
--     are taken away again. Unequipping removes them and destroys any that are out.
--   * Our bot item spoils into nothing after BOT_SPOIL_TICKS. The script keeps resetting
--     that timer while the bots are in the player's main inventory, so they never spoil
--     there; anywhere else (a chest, a base roboport, a car) they vanish within 30 s.
--     That is what stops anyone from farming free bots.
-- First pass of this design. Icons are placeholders.

if not mods["skewer_planet_vesta"] then return end

local BOT             = "personal-fusion-construction-robot"
local EQUIP           = "personal-fusion-roboport-equipment"
local ITEM            = "personal-fusion-roboport"
local BOT_SPOIL_TICKS = 30 * 60   -- 30 s outside the player's main inventory
local TINT            = {r = 0.35, g = 1, b = 0.8, a = 1}  -- green-aqua placeholder

local vesta_bot_entity = data.raw["construction-robot"]["fusion-construction-robot"]
local vesta_bot_item   = data.raw["item"]["fusion-construction-robot"]
local vanilla_equip    = data.raw["roboport-equipment"]["personal-roboport-mk2-equipment"]
if not (vesta_bot_entity and vesta_bot_item and vanilla_equip) then return end

-- Bot: same stats and looks as Vesta's (copied after Vesta applied its settings).
local bot = table.deepcopy(vesta_bot_entity)
bot.name           = BOT
bot.minable        = {mining_time = 0.1, result = BOT}
bot.hidden         = true
bot.localised_name = {"entity-name.fusion-construction-robot"}

local bot_item = table.deepcopy(vesta_bot_item)
bot_item.name                  = BOT
bot_item.place_result          = BOT
bot_item.hidden                = true
bot_item.localised_name        = {"item-name.personal-fusion-construction-robot"}
bot_item.localised_description = {"item-description.personal-fusion-construction-robot"}
bot_item.subgroup              = "armor-adventure-equipment"
bot_item.order                 = "z[personal-fusion-construction-robot]"
bot_item.spoil_ticks           = BOT_SPOIL_TICKS  -- no spoil_result: it just disappears
bot_item.spoil_result          = nil
bot_item.spoil_to_trigger_result = nil

-- Equipment: the vanilla Mk2 personal roboport, Promethium Armor only, limited to the
-- bots it comes with (plus any other personal roboports the player wears).
-- Fusion bots never run out of energy, so it has no charging ports. It has no
-- construction area of its own either: the bots work in the area of the player's other
-- personal roboports (a character's network covers the union of its roboports' areas).
local equip = table.deepcopy(vanilla_equip)
equip.name                   = EQUIP
equip.take_result            = ITEM
equip.categories             = {"armor-adventure-mk2"}
equip.robot_limit            = 4   -- scales by quality to 4/5/6/7/10; the script hands out exactly that
equip.construction_radius    = 0
equip.charging_station_count = 0
equip.charging_offsets       = nil
-- Placeholder look: the Mk2 roboport tinted green-aqua (item, grid sprite, tech).
equip.sprite                 = table.deepcopy(equip.sprite)
equip.sprite.tint            = TINT

local item = {
  type                      = "item",
  name                      = ITEM,
  icons                     = {{icon = "__base__/graphics/icons/personal-roboport-mk2-equipment.png", tint = TINT}},
  place_as_equipment_result = EQUIP,
  subgroup                  = "armor-adventure-equipment",
  order                     = "g[personal-fusion-roboport]",
  stack_size                = 1,
}

local recipe = {
  type                = "recipe",
  name                = ITEM,
  enabled             = false,
  energy_required     = 5,
  ingredients         = {
    {type = "item", name = "personal-roboport-mk2-equipment", amount = 1},
    {type = "item", name = "supermagnet",                     amount = 1},  -- Vesta
    {type = "item", name = "ske_supermagnetic-barrel",        amount = 1},  -- Vesta: supermagnetic conducting fluid
    {type = "item", name = "ske_fusion_framework",            amount = 5},  -- Vesta: fusion robot framework
    {type = "item", name = "flying-robot-frame",              amount = 5},
    {type = "item", name = "repair-pack",                     amount = 5},
  },
  categories          = {"armor-forging"},  -- Armor Forging Station only, like all Promethium equipment
  results             = {{type = "item", name = ITEM, amount = 1}},
  castra_prime_ignore = true,  -- prototypes/recipe.lua's exclusion list runs before this file loads
}

local prereqs = {"forge-promethium-armor"}
for _, t in ipairs({"s1_gas_manipulation_science_pack", "s2_fusion_robots"}) do
  if data.raw["technology"][t] then table.insert(prereqs, t) end
end

local tech = {
  type          = "technology",
  name          = ITEM,
  icons         = {{icon = "__base__/graphics/technology/personal-roboport-mk2-equipment.png", icon_size = 256, tint = TINT}},
  prerequisites = prereqs,
  unit = {
    count = 10000,
    ingredients = {
      {"automation-science-pack",       1},
      {"logistic-science-pack",         1},
      {"chemical-science-pack",         1},
      {"military-science-pack",         1},
      {"production-science-pack",       1},
      {"utility-science-pack",          1},
      {"space-science-pack",            1},
      {"gas-manipulation-science-pack", 1},
      {"promethium-science-pack",       1},
    },
    time = 60,
  },
  effects = {
    {type = "unlock-recipe", recipe = ITEM},
  },
}

data:extend({bot, bot_item, equip, item, recipe, tech})
