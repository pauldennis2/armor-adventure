local MK2_CATEGORY = {"armor-adventure-mk2"}

local regen_plating = table.deepcopy(data.raw["energy-shield-equipment"]["energy-shield-equipment"])
regen_plating.name        = "regenerative-plating"
regen_plating.take_result = "regenerative-plating"
regen_plating.categories  = MK2_CATEGORY
regen_plating.sprite      = {filename = "__armor-adventure__/graphics/icons/regenerative-plating.png", width = 64, height = 64, scale = 1}  -- 2×2 cells × 32 px
data:extend({ regen_plating })

local combat_roboport = table.deepcopy(data.raw["roboport-equipment"]["personal-roboport-equipment"])
combat_roboport.name                = "personal-combat-roboport"
combat_roboport.take_result         = "personal-combat-roboport"
combat_roboport.robot_limit         = 0
combat_roboport.construction_radius = 0
combat_roboport.categories          = MK2_CATEGORY
combat_roboport.sprite              = {filename = "__armor-adventure__/graphics/icons/pcr-defender.png", width = 64, height = 64, scale = 1}  -- 2×2 cells × 32 px

local combat_roboport_distractor = table.deepcopy(data.raw["roboport-equipment"]["personal-roboport-equipment"])
combat_roboport_distractor.name                = "personal-combat-roboport-distractor"
combat_roboport_distractor.take_result         = "personal-combat-roboport-distractor"
combat_roboport_distractor.robot_limit         = 0
combat_roboport_distractor.construction_radius = 0
combat_roboport_distractor.categories          = MK2_CATEGORY
combat_roboport_distractor.sprite              = {filename = "__armor-adventure__/graphics/icons/pcr-distractor.png", width = 64, height = 64, scale = 1}  -- 2×2 cells × 32 px

local combat_roboport_destroyer = table.deepcopy(data.raw["roboport-equipment"]["personal-roboport-equipment"])
combat_roboport_destroyer.name                = "personal-combat-roboport-destroyer"
combat_roboport_destroyer.take_result         = "personal-combat-roboport-destroyer"
combat_roboport_destroyer.robot_limit         = 0
combat_roboport_destroyer.construction_radius = 0
combat_roboport_destroyer.categories          = MK2_CATEGORY
combat_roboport_destroyer.sprite              = {filename = "__armor-adventure__/graphics/icons/pcr-destroyer.png", width = 64, height = 64, scale = 1}  -- 2×2 cells × 32 px

local robot_stash = table.deepcopy(data.raw["roboport-equipment"]["personal-roboport-equipment"])
robot_stash.name                = "personal-robot-stash"
robot_stash.take_result         = "personal-robot-stash"
robot_stash.robot_limit         = 5
robot_stash.construction_radius = 20
robot_stash.categories          = MK2_CATEGORY

local personal_beacon_eq = table.deepcopy(data.raw["generator-equipment"]["fusion-reactor-equipment"])
personal_beacon_eq.name       = "personal-beacon-equipment"
personal_beacon_eq.take_result = "personal-beacon-equipment"
personal_beacon_eq.shape      = {width = 2, height = 2, type = "full"}
personal_beacon_eq.categories = MK2_CATEGORY
personal_beacon_eq.sprite     = {filename = "__base__/graphics/icons/beacon.png", width = 64, height = 64, scale = 1}  -- 2×2 cells × 32 px

data:extend({ combat_roboport, combat_roboport_distractor, combat_roboport_destroyer, robot_stash, personal_beacon_eq })

if mods["planet-rabbasca"] then
  local personal_warp_pylon_eq               = table.deepcopy(data.raw["movement-bonus-equipment"]["exoskeleton-equipment"])
  personal_warp_pylon_eq.name                = "personal-warp-pylon-equipment"
  personal_warp_pylon_eq.take_result         = "personal-warp-pylon-equipment"
  personal_warp_pylon_eq.movement_bonus      = 0.4
  personal_warp_pylon_eq.energy_consumption  = "1W"
  personal_warp_pylon_eq.shape               = {width = 2, height = 2, type = "full"}
  personal_warp_pylon_eq.categories          = MK2_CATEGORY
  personal_warp_pylon_eq.sprite              = {filename = "__rabbasca-assets__/graphics/by-hurricane/conduit-icon.png", width = 64, height = 64, scale = 1}  -- 2×2 cells × 32 px
  data:extend({personal_warp_pylon_eq})
end

local pdg = table.deepcopy(data.raw["generator-equipment"]["fusion-reactor-equipment"])
pdg.name        = "pocket-dimension-generator"
pdg.take_result = "pocket-dimension-generator"
pdg.categories  = MK2_CATEGORY
pdg.sprite      = {filename = "__armor-adventure__/graphics/icons/pocket-dimension-generator-256.png", width = 256, height = 256, scale = 0.5}  -- 4×4 cells × 32 px
-- Power is set to the correct value in data-final-fixes.lua.
data:extend({pdg})

-- Start beam: fires at the primary target, applies damage + push-back + stickers.
-- Damage is 0 here; quality-scaled damage is applied via on_script_trigger_effect in quests.lua.
local ptb = table.deepcopy(data.raw["beam"]["chain-tesla-turret-beam-start"])
ptb.name = "personal-tesla-turret-beam"
ptb.action.action_delivery.target_effects[1].damage.amount = 0
table.insert(ptb.action.action_delivery.target_effects, {type = "script", effect_id = "personal-tesla-turret-hit"})
data:extend({ptb})

-- Bounce beam: same effects, used for each chain jump.
local ptbb = table.deepcopy(data.raw["beam"]["chain-tesla-turret-beam-bounce"])
ptbb.name = "personal-tesla-turret-beam-bounce"
ptbb.action.action_delivery.target_effects[1].damage.amount = 0
table.insert(ptbb.action.action_delivery.target_effects, {type = "script", effect_id = "personal-tesla-turret-chain-hit"})
data:extend({ptbb})

-- Chain trigger: 5 jumps, 12-tile range per jump, references our bounce beam.
-- probability=1.0 ensures all jumps fire; vanilla default is 0.05 (shows "5% jump chance").
local ptc = table.deepcopy(data.raw["chain-active-trigger"]["chain-tesla-turret-chain"])
ptc.name               = "personal-tesla-turret-chain"
ptc.max_jumps          = 5
ptc.action.probability = 1.0
ptc.action.action_delivery.beam = "personal-tesla-turret-beam-bounce"
data:extend({ptc})

local ptt = table.deepcopy(data.raw["active-defense-equipment"]["personal-laser-defense-equipment"])
ptt.name        = "personal-tesla-turret"
ptt.take_result = "personal-tesla-turret"
ptt.sprite      = {
  filename = "__space-age__/graphics/icons/teslagun.png",
  width    = 64,  -- first frame of the 120 px mipmap strip
  height   = 64,
  scale    = 1,  -- 2×2 cells × 32 px
}
ptt.shape      = {width = 2, height = 2, type = "full"}
ptt.categories = MK2_CATEGORY
ptt.energy_source = {
  type            = "electric",
  usage_priority  = "secondary-input",
  buffer_capacity = "500kJ",
}
ptt.attack_parameters = {
  type            = "beam",
  cooldown        = 60,
  range           = 25,
  range_mode      = "center-to-bounding-box",
  damage_modifier = 1,
  ammo_category   = "tesla",
  ammo_type = {
    energy_consumption = "300kJ",
    action = {
      type = "direct",
      action_delivery = {
        type = "instant",
        target_effects = {
          -- Chain must go first so it fires before the primary target may die.
          {
            type = "nested-result",
            action = {
              type = "direct",
              action_delivery = {type = "chain", chain = "personal-tesla-turret-chain"},
            },
          },
          {
            type = "nested-result",
            action = {
              type = "direct",
              action_delivery = {
                type          = "beam",
                beam          = "personal-tesla-turret-beam",
                max_length    = 25,
                duration      = 30,
                add_to_shooter = false,
                destroy_with_source_or_target = false,
                source_offset = {0, -1.31439},
              },
            },
          },
        },
      },
    },
  },
}
data:extend({ptt})

local quantum_coil_eq = table.deepcopy(data.raw["active-defense-equipment"]["personal-laser-defense-equipment"])
quantum_coil_eq.name        = "quantum-coil-equipment"
quantum_coil_eq.take_result = "quantum-coil"
quantum_coil_eq.shape       = {width = 2, height = 2, type = "full"}
quantum_coil_eq.categories  = MK2_CATEGORY
data:extend({quantum_coil_eq})

local pts = table.deepcopy(data.raw["battery-equipment"]["battery-mk2-equipment"])
pts.name                          = "personal-time-stopper"
pts.take_result                   = "personal-time-stopper"
pts.shape                         = {width = 2, height = 2, type = "full"}
pts.categories                    = MK2_CATEGORY
pts.sprite                        = {filename = "__armor-adventure__/graphics/icons/personal-time-stopper.png", width = 64, height = 64, scale = 1}  -- 2×2 cells × 32 px
pts.energy_source.buffer_capacity = "1GJ"
data:extend({pts})

local acs_eq = {
  type               = "belt-immunity-equipment",
  name               = "armor-forging-station-equipment",
  take_result        = "armor-forging-station",
  sprite             = {
    filename = "__armor-adventure__/graphics/entity/armor-crafting-station/base/armor-crafting-station-icon.png",
    width    = 640,
    height   = 640,
    scale    = 0.1,  -- 640 px → 2 cells × 32 px
  },
  shape              = {width = 2, height = 2, type = "full"},
  categories         = {"armor", "armor-adventure-mk2"},
  energy_source      = {type = "electric", usage_priority = "secondary-input", buffer_capacity = "1J", input_flow_limit = "1W"},
  energy_consumption = "1W",
}
data:extend({acs_eq})

-- Planet component equipment: passive 1×1 slots in any modular armor.
-- belt-immunity-equipment with a void energy source does nothing when equipped.
local BOTH_CATEGORIES = {"armor", "armor-adventure-mk2"}
local function component_eq(name, icon)
  return {
    type               = "belt-immunity-equipment",
    name               = name .. "-equipment",
    take_result        = name,
    sprite             = {filename = icon, width = 64, height = 64, scale = 0.5},
    shape              = {width = 1, height = 1, type = "full"},
    categories         = BOTH_CATEGORIES,
    energy_source      = {type = "electric", usage_priority = "secondary-input", buffer_capacity = "1J", input_flow_limit = "1W"},
    energy_consumption = "1W",
  }
end
data:extend({
  component_eq("bio-interface",                "__armor-adventure__/graphics/icons/bio-interface.png"),
  component_eq("promethium-armor-chassis",     "__armor-adventure__/graphics/icons/promethium-armor-chassis.png"),
  component_eq("promethium-armor-electronics", "__armor-adventure__/graphics/icons/promethium-armor-electronics.png"),
  component_eq("thermodynamic-regulator",      "__armor-adventure__/graphics/icons/thermodynamic-regulator.png"),
  component_eq("nauvis-armor-piece",           "__armor-adventure__/graphics/icons/nauvis-armor-piece.png"),
})
