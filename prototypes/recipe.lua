data:extend({
  {type = "recipe-category", name = "harvesting"},
  {type = "recipe-category", name = "armor-forging"},
  {type = "recipe-category", name = "aquilo-elevator-construction"},
  {type = "recipe-category", name = "aquilo-elevator-dummy"},
  {type = "recipe-category", name = "lightning-funnel-charging"},
})

data:extend({
  {
    type            = "recipe",
    name            = "mech-armor-mk2",
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "mech-armor",                   amount = 1},
      {type = "item", name = "bio-interface",                amount = 1},
      {type = "item", name = "thermodynamic-regulator",       amount = 1},
      {type = "item", name = "promethium-armor-chassis",     amount = 1},
      {type = "item", name = "promethium-armor-electronics", amount = 1},
      {type = "item", name = "nauvis-armor-piece",           amount = 1},
    },
    results = {{type = "item", name = "mech-armor-mk2", amount = 1}},
  },
  {
    type            = "recipe",
    name            = "promethium-armor-chassis",
    enabled         = false,
    energy_required = 30,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "demolisher-heart-fragment-large", amount = 9},
      {type = "item", name = "steel-plate",                     amount = 200},
      {type = "item", name = "low-density-structure",           amount = 50},
      {type = "item", name = "tungsten-plate",                  amount = 200},
      {type = "item", name = "tungsten-carbide",                amount = 100},
      {type = "item", name = "promethium-asteroid-chunk",       amount = 50},
    },
    results = {{type = "item", name = "promethium-armor-chassis", amount = 1}},
  },
  -- Split one demolisher heart into a random yield of large and small fragments.
  -- Allows all modules so quality modules can improve the fragment output.
  {
    type               = "recipe",
    name               = "demolisher-heart-split",
    icon               = "__armor-adventure__/graphics/icons/demolisher-heart.png",
    icon_size          = 64,
    subgroup           = "armor-adventure-materials",
    enabled            = false,
    energy_required    = 30,
    allow_productivity = true,
    ingredients = {
      {type = "item", name = "demolisher-heart", amount = 1},
    },
    results = {
      {type = "item", name = "demolisher-heart-fragment-large", amount_min = 1, amount_max = 2},
      {type = "item", name = "demolisher-heart-fragment-small", amount_min = 2, amount_max = 4},
    },
  },
  -- Compress 8 small fragments into 1 large fragment.
  {
    type               = "recipe",
    name               = "demolisher-heart-fragment-compress",
    enabled            = false,
    energy_required    = 10,
    allow_productivity = true,
    ingredients = {
      {type = "item", name = "demolisher-heart-fragment-small", amount = 8},
    },
    results = {{type = "item", name = "demolisher-heart-fragment-large", amount = 1}},
  },
  -- Recycling: large fragment → itself at 25%.
  {
    type                = "recipe",
    name                = "demolisher-heart-fragment-large-recycling",
    categories          = {"recycling"},
    enabled             = true,
    hidden              = true,
    energy_required     = 0.1,
    allow_decomposition = false,
    ingredients         = {{type = "item", name = "demolisher-heart-fragment-large", amount = 1}},
    results             = {{type = "item", name = "demolisher-heart-fragment-large", amount = 1, independent_probability = 0.25}},
  },
  -- Crush a promethium chunk into dust (crusher only). Feeds the Promethium Core's slurry
  -- and the Pocket Dimension Generator's void dust.
  {
    type                = "recipe",
    name                = "promethium-dust",
    categories          = {"crushing"},
    subgroup            = "armor-adventure-materials",
    order               = "z[promethium-dust]",
    enabled             = false,
    auto_recycle        = false,
    allow_productivity  = true,
    allow_decomposition = false,
    energy_required     = 2,
    ingredients = {
      {type = "item", name = "promethium-asteroid-chunk", amount = 1},
    },
    results = {{type = "item", name = "promethium-dust", amount = 5}},
  },
  -- Recycling: small fragment → itself at 25%.
  {
    type                = "recipe",
    name                = "demolisher-heart-fragment-small-recycling",
    categories          = {"recycling"},
    enabled             = true,
    hidden              = true,
    energy_required     = 0.1,
    allow_decomposition = false,
    ingredients         = {{type = "item", name = "demolisher-heart-fragment-small", amount = 1}},
    results             = {{type = "item", name = "demolisher-heart-fragment-small", amount = 1, independent_probability = 0.25}},
  },
  {
    type            = "recipe",
    name            = "promethium-armor-electronics",
    enabled         = false,
    energy_required = 60,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "charged-lightning-gem",  amount = 1},
      {type = "item", name = "superconductor",         amount = 100},
      {type = "item", name = "speed-module-3",         amount = 3},
      {type = "item", name = "efficiency-module-3",    amount = 3},
      {type = "item", name = "productivity-module-3",  amount = 3},
      {type = "item", name = "quality-module-3",       amount = 3},
    },
    results = {{type = "item", name = "promethium-armor-electronics", amount = 1}},
  },
  {
    type            = "recipe",
    name            = "regenerative-plating",
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "energy-shield-mk2-equipment", amount = 2},
      {type = "item", name = "nauvis-armor-piece", amount = 1},  -- Ablative Chitocarbon Shell
      {type = "item", name = "bioflux", amount = 50},
    },
    results = {{type = "item", name = "regenerative-plating", amount = 1}},
  },
  {
    type            = "recipe",
    name            = "personal-beacon-equipment",
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "beacon",              amount = 2},
      {type = "item", name = "speed-module-3",      amount = 10},
      {type = "item", name = "efficiency-module-3", amount = 10},
    },
    results = {{type = "item", name = "personal-beacon-equipment", amount = 1}},
  },
  {
    type            = "recipe",
    name            = "pocket-dimension-generator",
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "dimensional-matrix",       amount = 16},
      {type = "item", name = "fusion-reactor-equipment", amount = 2},
      {type = "item", name = "productivity-module-3",    amount = 5},
      {type = "item", name = "speed-module-3",           amount = 5},
      {type = "item", name = "efficiency-module-3",      amount = 5},
    },
    results = {{type = "item", name = "pocket-dimension-generator", amount = 1}},
  },
  {
    type            = "recipe",
    name            = "armor-forging-station",
    enabled         = false,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "chemical-plant",      amount = 1},
      {type = "item", name = "steel-plate",         amount = 100},
      {type = "item", name = "processing-unit",     amount = 200},
      {type = "item", name = "advanced-circuit",    amount = 100},
      {type = "item", name = "tungsten-carbide",    amount = 100},
      {type = "item", name = "low-density-structure", amount = 50},
    },
    results = {{type = "item", name = "armor-forging-station", amount = 1}},
  },
  {
    type            = "recipe",
    name            = "bio-interface",
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "pentapod-tissue-samples", amount = 5},
      {type = "item", name = "electronic-circuit",      amount = 55},
      {type = "item", name = "advanced-circuit",        amount = 55},
      {type = "item", name = "processing-unit",         amount = 5},
    },
    results = {{type = "item", name = "bio-interface", amount = 1}},
  },
  {
    type               = "recipe",
    name               = "pentapod-tissue-samples-from-biomass",
    hidden             = true,
    enabled            = true,
    energy_required    = 1,
    categories         = {"harvesting"},
    allow_productivity = true,
    allow_quality      = true,
    ingredients        = {{type = "item", name = "enemy-biomass",          amount = 1}},
    results            = {{type = "item", name = "pentapod-tissue-samples", amount = 1}},
  },
  {
    type            = "recipe",
    name            = "quantum-coil",
    hidden          = true,
    enabled         = false,
    energy_required = 5,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "iron-plate", amount = 1},
    },
    results = {{type = "item", name = "quantum-coil", amount = 1}},
  },

  {
    type            = "recipe",
    name            = "harvester",
    enabled         = false,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "fast-inserter",       amount = 5},
      {type = "item", name = "biolab",              amount = 2},
      {type = "item", name = "assembling-machine-3", amount = 1},
    },
    results = {{type = "item", name = "harvester", amount = 1}},
  },
  {
    type            = "recipe",
    name            = "neural-override-dart",
    enabled         = false,
    energy_required = 5,
    ingredients = {
      {type = "item", name = "steel-plate",  amount = 2},
      {type = "item", name = "explosives",   amount = 2},
      {type = "item", name = "rocket",       amount = 1},
      {type = "item", name = "bioflux",      amount = 10},
      {type = "item", name = "yumako",       amount = 2},
    },
    results = {{type = "item", name = "neural-override-dart", amount = 1}},
  },
  {
    type             = "recipe",
    name             = "massive-lightning-collector",
    enabled          = false,
    energy_required  = 10,
    ingredients = {
      {type = "item", name = "lightning-collector",   amount = 7},
      {type = "item", name = "steel-plate",           amount = 100},
      {type = "item", name = "processing-unit",       amount = 50},
      {type = "item", name = "low-density-structure", amount = 20},
      {type = "item", name = "speed-module-3",        amount = 2},
      {type = "item", name = "accumulator",           amount = 50},
    },
    results = {{type = "item", name = "massive-lightning-collector", amount = 1}},
  },
  -- Fixed recipe of the funnel's hidden crafter. The token is inserted by script; quality
  -- comes from the machine's modules/beacons via the normal crafting quality roll.
  {
    type                      = "recipe",
    name                      = "massive-lightning-funnel-gem",
    localised_name            = {"item-name.charged-lightning-gem"},
    categories                = {"lightning-funnel-charging"},
    enabled                   = true,
    hide_from_player_crafting = true,
    energy_required           = 1,
    allow_productivity        = true,
    allow_quality             = true,
    auto_recycle              = false,
    ingredients = {{type = "item", name = "lightning-charge-token", amount = 1}},
    results     = {{type = "item", name = "charged-lightning-gem",  amount = 1}},
  },
})

if mods["Moshine"] then
  data:extend({{
    type            = "recipe",
    name            = "personal-tesla-turret",
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "personal-laser-defense-equipment", amount =  1},
      {type = "item", name = "tesla-turret",                     amount =  1},
      {type = "item", name = "vortex-data-card",                 amount = 50},
      {type = "item", name = "rail-minimal",                     amount = 10},
      {type = "item", name = "processing-unit",                  amount = 50},
      {type = "item", name = "ai-tier-10",                       amount =  1},
    },
    results = {{type = "item", name = "personal-tesla-turret", amount = 1}},
  }})
end

if mods["panglia_planet"] then
  data:extend({
    {
      type               = "recipe",
      name               = "panglia-speed-microcosm",
      categories         = {"crafting-with-fluid"},
      enabled            = false,
      energy_required    = 60,
      allow_productivity = false,
      auto_recycle       = false,
      ingredients = {
        {type = "item",  name = "rocket-fuel",               amount =   5},
        {type = "item",  name = "panglia-refined-speed",     amount =   3},
        {type = "fluid", name = "panglia_branbalite_slurry", amount = 100},
      },
      results = {
        {type = "item", name = "panglia-speed-microcosm", amount = 1},
      },
    },
    {
      type               = "recipe",
      name               = "panglia-speed-incubation",
      categories         = {"cosmic_incubator"},
      enabled            = false,
      energy_required    = 300,
      allow_productivity = false,
      auto_recycle       = false,
      ingredients = {
        {type = "item", name = "panglia-speed-microcosm", amount = 1},
      },
      results = {
        {type = "item", name = "panglia-refined-speed", amount_min = 7, amount_max = 10},
      },
    },
  })
end

if mods["panglia_planet"] then
  data:extend({{
    type            = "recipe",
    name            = "personal-time-stopper",
    enabled         = false,
    energy_required = 10,
    categories      = {"armor-forging"},
    ingredients = {
      {type = "item", name = "battery-mk2-equipment", amount = 2},
      {type = "item", name = "panglia-refined-speed", amount = 3},
      {type = "item", name = "efficiency-module-3",   amount = 2},
      {type = "item", name = "speed-module-3",        amount = 4},
    },
    results = {{type = "item", name = "personal-time-stopper", amount = 1}},
  }})
end

if mods["Moshine"] then
  data:extend({{
    type            = "recipe",
    name            = "unstable-magnetized-data-core",
    enabled         = false,
    energy_required = 120,
    categories      = {"metallurgy"},
    ingredients = {
      {type = "item",  name = "datacell-raw-data", amount = 25},
      {type = "fluid", name = "molten-iron",       amount = 500},
      {type = "item",  name = "magnet",            amount = 50},
    },
    results = {{type = "item", name = "unstable-magnetized-data-core", amount = 1}},
  }})

  -- Motion-data recipes for the data-processor.
  -- The scan tokens are the "scripted ingredient" — quests/moshine.lua inserts
  -- them when a qualifying train (carrying magnets, rotating in the right direction)
  -- is detected within TOKEN_RADIUS tiles of the machine.
  data:extend({
    {
      type                      = "recipe",
      name                      = "deosil-motion-data",
      categories                = {"data-processing"},
      hide_from_player_crafting = true,
      enabled                   = true,
      energy_required           = 30,
      allow_productivity        = false,
      auto_recycle              = false,
      ingredients = {
        {type = "fluid", name = "raw-data",          amount = 100},
        {type = "item",  name = "deosil-scan-token", amount = 1},
      },
      results = {{type = "item", name = "deosil-motion-data", amount = 1, reset_freshness_on_craft = true}},
    },
    {
      type                      = "recipe",
      name                      = "widdershins-motion-data",
      categories                = {"data-processing"},
      hide_from_player_crafting = true,
      enabled                   = true,
      energy_required           = 30,
      allow_productivity        = false,
      auto_recycle              = false,
      ingredients = {
        {type = "fluid", name = "raw-data",               amount = 100},
        {type = "item",  name = "widdershins-scan-token", amount = 1},
      },
      results = {{type = "item", name = "widdershins-motion-data", amount = 1, reset_freshness_on_craft = true}},
    },
    -- Combines simultaneous deosil + widdershins motion data onto a blank datacell.
    -- Requires both data types to arrive within their 1-second spoil window,
    -- enforcing the inner/outer ring setup.
    {
      type                      = "recipe",
      name                      = "vortex-data-card",
      categories                = {"data-processing"},
      hide_from_player_crafting = true,
      enabled                   = true,
      energy_required           = 90,
      allow_productivity        = false,
      auto_recycle              = false,
      ingredients = {
        {type = "item", name = "deosil-motion-data",    amount = 5},
        {type = "item", name = "widdershins-motion-data", amount = 5},
        {type = "item", name = "datacell-empty",          amount = 1},
      },
      results = {{type = "item", name = "vortex-data-card", amount = 1}},
    },
  })
end

if mods["castra-prime"] then
  data:extend({
    {
      type            = "recipe",
      name            = "personal-combat-roboport",
      enabled         = false,
      energy_required = 10,
      categories      = {"armor-forging"},
      ingredients = {
        {type = "item", name = "defender-capsule",               amount = 200},
        {type = "item", name = "combat-roboport",                amount = 1},
        {type = "item", name = "personal-roboport-mk2-equipment", amount = 1},
        {type = "item", name = "speed-module-3",                 amount = 2},
        {type = "item", name = "efficiency-module-3",            amount = 2},
        {type = "item", name = "gun-turret",                     amount = 5},
        {type = "item", name = "simulac-data-tap-filled",        amount = 1},
      },
      results = {{type = "item", name = "personal-combat-roboport", amount = 1}},
    },
    {
      type            = "recipe",
      name            = "personal-combat-roboport-distractor",
      enabled         = false,
      energy_required = 10,
      categories      = {"armor-forging"},
      ingredients = {
        {type = "item", name = "distractor-capsule",             amount = 200},
        {type = "item", name = "combat-roboport",                amount = 1},
        {type = "item", name = "personal-roboport-mk2-equipment", amount = 1},
        {type = "item", name = "speed-module-3",                 amount = 2},
        {type = "item", name = "efficiency-module-3",            amount = 2},
        {type = "item", name = "laser-turret",                   amount = 5},
        {type = "item", name = "simulac-data-tap-filled",        amount = 1},
      },
      results = {{type = "item", name = "personal-combat-roboport-distractor", amount = 1}},
    },
    {
      type            = "recipe",
      name            = "personal-combat-roboport-destroyer",
      enabled         = false,
      energy_required = 10,
      categories      = {"armor-forging"},
      ingredients = {
        {type = "item", name = "destroyer-capsule",              amount = 200},
        {type = "item", name = "combat-roboport",                amount = 1},
        {type = "item", name = "personal-roboport-mk2-equipment", amount = 1},
        {type = "item", name = "speed-module-3",                 amount = 2},
        {type = "item", name = "efficiency-module-3",            amount = 2},
        {type = "item", name = "tesla-turret",                   amount = 2},
        {type = "item", name = "simulac-data-tap-filled",        amount = 1},
      },
      results = {{type = "item", name = "personal-combat-roboport-destroyer", amount = 1}},
    },
  })

  data:extend({{
    type            = "recipe",
    name            = "simulac-data-tap",
    enabled         = false,
    allow_quality   = true,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "nickel-plate",        amount = 5},
      {type = "item", name = "lithium-battery",     amount = 25},
      {type = "item", name = "jammed-data-collector", amount = 1},
    },
    results = {{type = "item", name = "simulac-data-tap", amount = 1}},
  }})
end

if mods["planet-rabbasca"] and require("__armor-adventure__.features").rabbasca then
  data:extend({
    {
      type            = "recipe",
      name            = "personal-warp-pylon-equipment",
      enabled         = false,
      energy_required = 10,
      categories      = {"armor-forging"},
      ingredients = {
        {type = "item", name = "rabbasca-warp-pylon",  amount = 2},
        {type = "item", name = "rabbasca-energetic-concrete", amount = 100},
        {type = "item", name = "haronite-plate",       amount = 10},
        {type = "item", name = "ancient-rabbits-foote",      amount = 1},
      },
      results = {{type = "item", name = "personal-warp-pylon-equipment", amount = 1}},
    },
    {
      type               = "recipe",
      name               = "personal-warp-pylon-quality-upgrade",
      enabled            = false,
      energy_required    = 60,
      categories         = {"crafting"},
      allow_productivity = false,
      allow_quality      = true,
      auto_recycle       = false,
      ingredients = {
        {type = "item", name = "rabbasca-warp-pylon", amount = 1},
        {type = "item", name = "rabbasca-warp-core",  amount = 5},
      },
      results = {{type = "item", name = "rabbasca-warp-pylon", amount = 1}},
    },
    -- Crafted at the Armor Forging Station after researching armor-adventure-rabbasca.
    -- Consumed by the vault-entry-extraction recipe in the vault-crafter.
    {
      type            = "recipe",
      name            = "vault-excavation-key",
      enabled         = false,
      energy_required = 30,
      categories      = {"armor-forging"},
      ingredients = {
        {type = "item", name = "vault-security-key",    amount = 5},
        {type = "item", name = "processing-unit",       amount = 10},
        {type = "item", name = "low-density-structure", amount = 20},
      },
      results = {{type = "item", name = "vault-excavation-key", amount = 1}},
    },
    -- Run in the vault-crafter (rabbasca-vault-extraction category) while a hack is active.
    -- Consumes the vault-excavation-key and produces a vault-entry-pass the player places to enter.
    {
      type            = "recipe",
      name            = "vault-entry-extraction",
      categories      = {"rabbasca-vault-extraction"},
      enabled         = false,
      energy_required = 60,
      ingredients = {
        {type = "item", name = "vault-excavation-key", amount = 1},
      },
      results = {{type = "item", name = "vault-entry-pass", amount = 1}},
    },
  })
end

data:extend({{
  type            = "recipe",
  name            = "pheromone-emitter",
  enabled         = false,
  energy_required = 5,
  ingredients = {
    {type = "item", name = "beacon",                  amount = 1},
    {type = "item", name = "steel-plate",             amount = 20},
    {type = "item", name = "electronic-circuit",      amount = 20},
    {type = "item", name = "captive-biter-spawner",   amount = 4},
  },
  results = {{type = "item", name = "pheromone-emitter", amount = 1}},
}})

-- Ablative Chitocarbon Shell: processed from Gigantic Chitinous Shell dropped by big worms.
data:extend({{
  type               = "recipe",
  name               = "nauvis-armor-piece",
  enabled            = false,
  energy_required    = 30,
  categories         = {"armor-forging"},
  allow_productivity = true,
  ingredients = {
    {type = "item", name = "gigantic-chitinous-shell", amount = 1},
    {type = "item", name = "carbon",                   amount = 100},
  },
  results = {{type = "item", name = "nauvis-armor-piece", amount = 1}},
}})

-- Cryovault Access Card: unlocked by cryo-core-acquired tech. Craftable in AFS, assembler 2/3, EM plant.
-- Warm fluoro is a byproduct and must not be boosted by productivity modules.
data:extend({{
  type               = "recipe",
  name               = "cryovault-access-card",
  enabled            = false,
  energy_required    = 300,
  categories         = {"advanced-crafting"},
  subgroup           = "armor-adventure-materials",
  allow_productivity = true,
  icon               = "__armor-adventure__/graphics/icons/cryovault-access-card.png",
  icon_size          = 64,
  ingredients = {
    {type = "item",  name = "electronic-circuit", amount = 20},
    {type = "item",  name = "advanced-circuit",   amount = 20},
    {type = "item",  name = "processing-unit",    amount = 30},
    {type = "fluid", name = "fluoroketone-cold",  amount = 1000},
  },
  results = {
    {type = "item",  name = "cryovault-access-card", amount = 1},
    {type = "fluid", name = "fluoroketone-hot",      amount = 500, ignore_productivity = true},
  },
}})

-- Thermodynamic Regulator: Aquilo field component. Cryo Core (from vault card reader) + lithium plates.
data:extend({{
  type               = "recipe",
  name               = "thermodynamic-regulator",
  enabled            = false,
  energy_required    = 30,
  categories         = {"armor-forging"},
  allow_productivity = true,
  ingredients = {
    {type = "item",  name = "lithium-plate",    amount = 20},
    {type = "item",  name = "cryo-core",        amount = 1},
    {type = "item",  name = "processing-unit",  amount = 50},
    {type = "fluid", name = "fluoroketone-cold", amount = 250},
    {type = "item",  name = "quantum-processor", amount = 25},
  },
  results = {{type = "item", name = "thermodynamic-regulator", amount = 1}},
}})

-- Aquilo elevator shaft construction machine (item recipe, unlocked by aquilo-scanning-complete).
data:extend({{
  type            = "recipe",
  name            = "aquilo-elevator-shaft",
  enabled         = false,
  energy_required = 10,
  subgroup        = "armor-adventure-machines",
  ingredients = {
    {type = "item", name = "concrete",          amount = 100},
    {type = "item", name = "steel-plate",       amount = 100},
    {type = "item", name = "tungsten-plate",    amount = 50},
    {type = "item", name = "electronic-circuit", amount = 50},
    {type = "item", name = "big-mining-drill",  amount = 5},
  },
  results = {{type = "item", name = "aquilo-elevator-shaft", amount = 1}},
}})

-- One excavation cycle for the elevator shaft machine.
-- ignored_by_productivity on both outputs: productivity modules speed up cycle
-- count but never produce extra stone or iron ore per cycle.
data:extend({{
  type            = "recipe",
  name            = "aquilo-elevator-dig",
  icon            = "__armor-adventure__/graphics/icons/aquilo-elevator-dig.png",
  icon_size       = 64,
  subgroup        = "armor-adventure-materials",
  order           = "z[aquilo-elevator-dig]",
  categories      = {"aquilo-elevator-construction"},
  enabled         = true,
  energy_required = 60,
  ingredients = {
    {type = "item", name = "steel-plate",   amount = 40},
    {type = "item", name = "concrete",      amount = 75},
    {type = "item", name = "copper-cable",  amount = 5},
  },
  results = {
    {type = "item", name = "stone",      amount = 25,  ignored_by_productivity = 25},
    {type = "item", name = "iron-ore",   amount = 1,   ignored_by_productivity = 1},
    {type = "item", name = "copper-ore", amount = 1,   ignored_by_productivity = 1},
    {type = "item", name = "ice",        amount = 100, ignored_by_productivity = 100},
  },
  allow_productivity = true,
}})

-- Dimensional Safety Hatch: unlocked by its own tech. PLACEHOLDER cost. Hidden for now.
data:extend({{
  type            = "recipe",
  name            = "dimensional-safety-hatch",
  enabled         = false,
  hidden          = true,
  energy_required = 1,
  categories      = {"armor-forging"},
  ingredients     = {
    {type = "item", name = "dimensional-matrix", amount = 3},
    {type = "item", name = "explosives",         amount = 3},
  },
  results         = {{type = "item", name = "dimensional-safety-hatch", amount = 1}},
}})

-- Prevent Castra Prime's Forge from re-categorizing our recipes.
-- Must be set here (data.lua stage) — Castra reads this flag in data-updates.lua,
-- before data-final-fixes.lua runs, so setting it there is always too late.
do
  local our_recipes = {
    "mech-armor-mk2", "promethium-armor-chassis", "promethium-armor-electronics",
    "demolisher-heart-split", "demolisher-heart-fragment-compress", "promethium-dust",
    "regenerative-plating", "personal-beacon-equipment",
    "pocket-dimension-generator", "armor-forging-station", "bio-interface",
    "pentapod-tissue-samples-from-biomass", "quantum-coil",
    "harvester", "neural-override-dart", "massive-lightning-collector",
    "massive-lightning-funnel-gem",
    "pheromone-emitter", "nauvis-armor-piece", "cryovault-access-card",
    "thermodynamic-regulator", "aquilo-elevator-shaft", "aquilo-elevator-dig",
    "personal-tesla-turret", "unstable-magnetized-data-core",
    "deosil-motion-data", "widdershins-motion-data", "vortex-data-card",
    "personal-time-stopper", "panglia-speed-microcosm", "panglia-speed-incubation",
    "personal-combat-roboport", "personal-combat-roboport-distractor",
    "personal-combat-roboport-destroyer", "simulac-data-tap",
    "personal-warp-pylon-equipment", "personal-warp-pylon-quality-upgrade",
    "vault-excavation-key",
    "vault-entry-extraction",
    "dimensional-safety-hatch",
  }
  for _, name in ipairs(our_recipes) do
    local r = data.raw["recipe"][name]
    if r then r.castra_prime_ignore = true end
  end
end
