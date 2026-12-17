data:extend({
  {
    type = "technology",
    name = "mech-armor-mk2",
    icon = "__armor-adventure__/graphics/entity/armor-crafting-station/base/armor-crafting-station-icon.png",
    icon_size = 640,
    prerequisites = {"mech-armor", "promethium-science-pack"},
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
      {type = "unlock-recipe", recipe = "armor-forging-station"},
    },
  },
  {
    type = "technology",
    name = "mech-armor-mk2-running-speed",
    hidden = true,
    icon = "__base__/graphics/technology/exoskeleton-equipment.png",
    icon_size = 256,
    prerequisites = {"forge-promethium-armor"},
    unit = {
      count = 10,
      ingredients = {{"electromagnetic-science-pack", 1}, {"promethium-science-pack", 1}},
      time = 60,
    },
    effects = {
      {type = "character-running-speed", modifier = 1.0},
    },
  },
  {
    type          = "technology",
    name          = "packable-forge",
    icon          = "__armor-adventure__/graphics/entity/armor-crafting-station/base/armor-crafting-station-icon.png",
    icon_size     = 640,
    prerequisites = {"mech-armor-mk2"},
    unit = {
      count       = 1000,
      ingredients = {
        {"automation-science-pack", 1},
        {"logistic-science-pack",   1},
        {"chemical-science-pack",   1},
        {"promethium-science-pack", 1},
      },
      time        = 60,
    },
    effects = {},
  },
})

data:extend({
  {
    type = "technology",
    name = "personal-beacon",
    icon = "__base__/graphics/technology/effect-transmission.png",
    icon_size = 256,
    prerequisites = {"forge-promethium-armor"},
    -- 10k of every Space Age science pack.
    unit = {
      count = 10000,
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
      {type = "unlock-recipe", recipe = "personal-beacon-equipment"},
    },
  },
})

data:extend({
  {
    type = "technology",
    name = "regenerative-plating",
    icon = "__armor-adventure__/graphics/icons/regenerative-plating.png",
    icon_size = 64,
    prerequisites = {"forge-promethium-armor"},
    unit = {
      count = 10000,
      ingredients = {
        {"automation-science-pack",   1},
        {"logistic-science-pack",     1},
        {"military-science-pack",     1},
        {"chemical-science-pack",     1},
        {"production-science-pack",   1},
        {"utility-science-pack",      1},
        {"space-science-pack",        1},
        {"agricultural-science-pack", 1},
        {"metallurgic-science-pack",  1},
        {"promethium-science-pack",   1},
      },
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "regenerative-plating"},
    },
  },
})

data:extend({
  {
    type = "technology",
    name = "pocket-dimension",
    icon = "__armor-adventure__/graphics/icons/pocket-dimension-generator.png",
    icon_size = 64,
    prerequisites = {"forge-promethium-armor"},
    -- 25k of every Space Age science pack.
    unit = {
      count = 25000,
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
      {type = "unlock-recipe", recipe = "promethium-dust"},
      {type = "unlock-recipe", recipe = "void-energy"},
      {type = "unlock-recipe", recipe = "void-dust"},
      {type = "unlock-recipe", recipe = "dimensional-matrix"},
      {type = "unlock-recipe", recipe = "pocket-dimension-generator"},
    },
  },
  {
    -- Hidden for now (2026-12-17).
    type = "technology",
    name = "dimensional-safety-hatch",
    hidden = true,
    icons = {{icon = "__armor-adventure__/graphics/icons/pocket-dimension-generator-256.png",
              icon_size = 256, tint = {r = 0.6, g = 0.9, b = 1, a = 1}}},
    prerequisites = {"pocket-dimension"},
    -- 10k of every Space Age science pack.
    unit = {
      count = 10000,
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
      {type = "unlock-recipe", recipe = "dimensional-safety-hatch"},
    },
  },
  {
    -- Pocket Dimension Construction. Hidden for now (2026-12-17).
    type = "technology",
    name = "pocket-dimension-roboport",
    hidden = true,
    icon = "__base__/graphics/technology/construction-robotics.png",
    icon_size = 256,
    prerequisites = {"pocket-dimension"},
    -- 25k of the Nauvis packs except military, plus Vulcanus, Fulgora and promethium.
    unit = {
      count = 25000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"metallurgic-science-pack",     1},
        {"electromagnetic-science-pack", 1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
  },
})

if mods["Moshine"] then
  data:extend({
    {
      type = "technology",
      name = "magnetic-data-agitation",
      icon = "__armor-adventure__/graphics/icons/unstable-magnetized-data-core.png",
      icon_size = 64,
      prerequisites = {"forge-promethium-armor"},
      unit = {
        count = 30,
        ingredients = {
          {"datacell-raw-data",        1},
          {"datacell-ai-model-data",   1},
          {"datacell-equation",        1},
          {"datacell-solved-equation", 1},
        },
        time = 400000,
      },
      effects = {
        {type = "unlock-recipe", recipe = "unstable-magnetized-data-core"},
        {type = "unlock-recipe", recipe = "vortex-data-card"},
      },
    },
    {
      type             = "technology",
      name             = "personal-tesla-turret",
      icon             = "__space-age__/graphics/icons/teslagun.png",
      icon_size        = 64,
      prerequisites    = {"magnetic-data-agitation"},
      research_trigger = {type = "craft-item", item = "vortex-data-card", count = 1},
      effects = {
        {type = "unlock-recipe", recipe = "personal-tesla-turret"},
      },
    },
  })
end

if mods["panglia_planet"] then
  data:extend({
    {
      type             = "technology",
      name             = "time-fracking",
      icon             = "__armor-adventure__/graphics/icons/essence_of_speed_sm.png",
      icon_size        = 64,
      prerequisites    = {"forge-promethium-armor"},
      research_trigger = {type = "mine-entity", entities = {"panglia-essence-node"}},
      effects = {
        {type = "unlock-recipe", recipe = "panglia-speed-microcosm"},
        {type = "unlock-recipe", recipe = "panglia-speed-incubation"},
      },
    },
    {
      type = "technology",
      name = "personal-time-stopper",
      icon = "__armor-adventure__/graphics/icons/personal-time-stopper.png",
      icon_size = 64,
      prerequisites = {"time-fracking"},
      unit = {
        count = 30,
        ingredients = {
          {"datacell-raw-data",       1},
          {"datacell-ai-model-data",  1},
          {"datacell-solved-equation", 1},
          {"datacell-dna-sequenced",  1},
        },
        time = 400000,
      },
      effects = {
        {type = "unlock-recipe", recipe = "personal-time-stopper"},
      },
    },
  })
end

data:extend({
  {
    type = "technology",
    name = "personal-fridge",
    icon = "__space-age__/graphics/technology/agriculture.png",
    icon_size = 256,
    prerequisites = {"forge-promethium-armor"},
    unit = {
      count = 10000,
      ingredients = {
        {"automation-science-pack",   1},
        {"logistic-science-pack",     1},
        {"chemical-science-pack",     1},
        {"production-science-pack",   1},
        {"utility-science-pack",      1},
        {"space-science-pack",        1},
        {"agricultural-science-pack", 1},
        {"cryogenic-science-pack",    1},
        {"promethium-science-pack",   1},
      },
      time = 60,
    },
  },
})

data:extend({
  {
    type             = "technology",
    name             = "big-demolisher-hunt",
    icon             = "__armor-adventure__/graphics/icons/demolisher-heart.png",
    icon_size        = 64,
    prerequisites    = {"mech-armor-mk2"},
    research_trigger = {type = "mine-entity", entities = {"big-demolisher-remains"}},
    effects = {},
  },
  {
    type = "technology",
    name = "armor-adventure-vulcanus",
    icon = "__space-age__/graphics/icons/metallurgic-science-pack.png",
    icon_size = 64,
    prerequisites = {"big-demolisher-hunt"},
    unit = {
      count = 10000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"metallurgic-science-pack",     1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "demolisher-heart-split"},
      {type = "unlock-recipe", recipe = "demolisher-heart-fragment-compress"},
      {type = "unlock-recipe", recipe = "promethium-armor-chassis"},
    },
  },
  {
    type = "technology",
    name = "armor-adventure-gleba",
    icon = "__space-age__/graphics/technology/agriculture.png",
    icon_size = 256,
    prerequisites = {"mech-armor-mk2"},
    unit = {
      count = 10000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"agricultural-science-pack",    1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "harvester"},
      {type = "unlock-recipe", recipe = "neural-override-dart"},
    },
  },
  {
    type             = "technology",
    name             = "dissection-analysis-complete",
    icon             = "__space-age__/graphics/technology/agriculture.png",
    icon_size        = 256,
    prerequisites    = {"armor-adventure-gleba"},
    research_trigger = {type = "craft-item", item = "pentapod-tissue-samples"},
    effects = {
      {type = "unlock-recipe", recipe = "bio-interface"},
    },
  },
  {
    type = "technology",
    name = "armor-adventure-fulgora",
    icon = "__space-age__/graphics/icons/electromagnetic-science-pack.png",
    icon_size = 64,
    prerequisites = {"mech-armor-mk2"},
    unit = {
      count = 10000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"electromagnetic-science-pack", 1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "massive-lightning-collector"},
      {type = "unlock-recipe", recipe = "promethium-armor-electronics"},
    },
  },
  {
    type = "technology",
    name = "armor-adventure-aquilo",
    icon = "__space-age__/graphics/icons/cryogenic-science-pack.png",
    icon_size = 64,
    prerequisites = {"mech-armor-mk2"},
    unit = {
      count = 10000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"cryogenic-science-pack",       1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {},
  },
  {
    type             = "technology",
    name             = "aquilo-scanning-complete",
    icon             = "__base__/graphics/technology/radar.png",
    icon_size        = 256,
    prerequisites    = {"armor-adventure-aquilo"},
    research_trigger = {type = "mine-entity", entities = {"aquilo-signal-source"}},
    effects          = {
      {type = "unlock-recipe", recipe = "aquilo-elevator-shaft"},
    },
  },
  {
    type             = "technology",
    name             = "nauvis-defense-complete",
    icon             = "__base__/graphics/technology/military.png",
    icon_size        = 256,
    prerequisites    = {"armor-adventure-nauvis"},
    research_trigger = {type = "mine-entity", entities = {"gigantoid-remains"}},
    effects = {
      {type = "unlock-recipe", recipe = "nauvis-armor-piece"},
    },
  },
  {
    type     = "technology",
    name     = "armor-adventure-nauvis",
    icon     = "__base__/graphics/technology/military.png",
    icon_size = 256,
    prerequisites = {"mech-armor-mk2"},
    unit = {
      count = 10000,
      ingredients = {
        {"automation-science-pack",      1},
        {"logistic-science-pack",        1},
        {"chemical-science-pack",        1},
        {"military-science-pack",        1},
        {"production-science-pack",      1},
        {"utility-science-pack",         1},
        {"space-science-pack",           1},
        {"promethium-science-pack",      1},
      },
      time = 60,
    },
    effects = {
      {type = "unlock-recipe", recipe = "pheromone-emitter"},
    },
  },
  {
    type             = "technology",
    name             = "cryo-core-acquired",
    icon             = "__armor-adventure__/graphics/icons/cryo-core.png",
    icon_size        = 64,
    prerequisites    = {"aquilo-scanning-complete"},
    research_trigger = {type = "mine-entity", entities = {"vault-card-reader"}},
    effects          = {
      {type = "unlock-recipe", recipe = "cryovault-access-card"},
      {type = "unlock-recipe", recipe = "thermodynamic-regulator"},
    },
  },
  {
    type = "technology",
    name = "forge-promethium-armor",
    icon = "__armor-adventure__/graphics/entity/armor-crafting-station/base/armor-crafting-station-icon.png",
    icon_size = 640,
    prerequisites = {
      "armor-adventure-vulcanus",
      "armor-adventure-gleba",
      "armor-adventure-fulgora",
      "cryo-core-acquired",
      "nauvis-defense-complete",
      "dissection-analysis-complete",
    },
    unit = {
      count = 100000,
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
      {type = "unlock-recipe", recipe = "mech-armor-mk2"},
    },
  },
})

if mods["planet-rabbasca"] and require("__armor-adventure__.features").rabbasca then
  data:extend({
    {
      type = "technology",
      name = "armor-adventure-rabbasca",
      icon = "__base__/graphics/technology/radar.png",
      icon_size = 256,
      prerequisites = {"forge-promethium-armor"},
      unit = {
        count = 5000,
        ingredients = {
          {"automation-science-pack",  1},
          {"logistic-science-pack",    1},
          {"chemical-science-pack",    1},
          {"military-science-pack",    1},
          {"production-science-pack",  1},
          {"utility-science-pack",     1},
          {"space-science-pack",       1},
          {"athletic-science-pack",    1},
          {"promethium-science-pack",  1},
        },
        time = 60,
      },
      effects = {
        {type = "unlock-recipe", recipe = "vault-excavation-key"},
        {type = "unlock-recipe", recipe = "vault-entry-extraction"},
      },
    },
    {
      type             = "technology",
      name             = "conquer-the-vault",
      icon             = "__base__/graphics/technology/military.png",
      icon_size        = 256,
      prerequisites    = {"armor-adventure-rabbasca"},
      research_trigger = {type = "mine-entity", entities = {"ancient-rabbits-foote"}},
      effects          = {},
    },
    {
      type = "technology",
      name = "personal-warp-pylon",
      icon = "__rabbasca-assets__/graphics/by-hurricane/conduit-icon.png",
      icon_size = 64,
      prerequisites = {"conquer-the-vault", "interplanetary-construction-1"},
      unit = {
        count = 10000,
        ingredients = {
          {"automation-science-pack",  1},
          {"logistic-science-pack",    1},
          {"chemical-science-pack",    1},
          {"military-science-pack",    1},
          {"production-science-pack",  1},
          {"utility-science-pack",     1},
          {"space-science-pack",       1},
          {"athletic-science-pack",    1},
          {"promethium-science-pack",  1},
        },
        time = 60,
      },
      effects = {
        {type = "unlock-recipe", recipe = "personal-warp-pylon-equipment"},
        {type = "unlock-recipe", recipe = "personal-warp-pylon-quality-upgrade"},
      },
    },
  })
end

if mods["castra-prime"] then
  data:extend({
    {
      type = "technology",
      name = "castra-simulac-investigation",
      icon = "__armor-adventure__/graphics/icons/simulac-data-tap.png",
      icon_size = 64,
      prerequisites = {"forge-promethium-armor"},
      unit = {
        count = 10000,
        ingredients = {
          {"automation-science-pack",  1},
          {"logistic-science-pack",    1},
          {"chemical-science-pack",    1},
          {"military-science-pack",    1},
          {"production-science-pack",  1},
          {"utility-science-pack",     1},
          {"space-science-pack",       1},
          {"battlefield-science-pack", 1},
          {"promethium-science-pack",  1},
        },
        time = 60,
      },
      effects = {
        {type = "unlock-recipe", recipe = "simulac-data-tap"},
      },
    },
    {
      type             = "technology",
      name             = "operation-data-tap",
      icon             = "__armor-adventure__/graphics/icons/pcr-destroyer.png",
      icon_size        = 64,
      prerequisites    = {"castra-simulac-investigation"},
      research_trigger = {type = "mine-entity", entities = {"simulac-core-remains"}},
      effects = {
        {type = "unlock-recipe", recipe = "personal-combat-roboport"},
        {type = "unlock-recipe", recipe = "personal-combat-roboport-distractor"},
        {type = "unlock-recipe", recipe = "personal-combat-roboport-destroyer"},
      },
    },
  })
end

-- Exploration mode: cover all quest techs (except mech-armor-mk2) with ??? shadow
-- techs until their prerequisites are researched. The shadow has the same position
-- in the tree but an impossibly large cost so it can never be researched normally.
-- Runtime logic in control.lua swaps shadow → real when all prereqs are met.
if settings.startup["armor-adventure-exploration-mode"].value then
  local to_cover = {
    "packable-forge",
    "armor-adventure-nauvis",
    "nauvis-defense-complete",
    "big-demolisher-hunt",
    "armor-adventure-vulcanus",
    "armor-adventure-gleba",
    "armor-adventure-fulgora",
    "armor-adventure-aquilo",
    "aquilo-scanning-complete",
    "cryo-core-acquired",
    "forge-promethium-armor",
    "dissection-analysis-complete",
  }
  if mods["Moshine"]         then table.insert(to_cover, "magnetic-data-agitation") end
  if mods["Moshine"]         then table.insert(to_cover, "personal-tesla-turret") end
  if mods["panglia_planet"]  then table.insert(to_cover, "time-fracking") end
  if mods["panglia_planet"]  then table.insert(to_cover, "personal-time-stopper") end
  if mods["planet-rabbasca"] and require("__armor-adventure__.features").rabbasca then
    table.insert(to_cover, "armor-adventure-rabbasca")
    table.insert(to_cover, "conquer-the-vault")
    table.insert(to_cover, "personal-warp-pylon")
  end
  if mods["castra-prime"]    then table.insert(to_cover, "castra-simulac-investigation") end
  if mods["castra-prime"]    then table.insert(to_cover, "operation-data-tap") end
  if mods["skewer_planet_vesta"] then table.insert(to_cover, "personal-fusion-roboport") end
  if mods["tenebris-prime"]  then table.insert(to_cover, "shadow-gem") end

  local shadows = {}
  for _, tech_name in ipairs(to_cover) do
    local real = data.raw.technology[tech_name]
    if real then
      real.enabled               = false
      real.visible_when_disabled = false
      shadows[#shadows + 1] = {
        type                  = "technology",
        name                  = tech_name .. "-covered",
        icon                  = real.icon,
        icon_size             = real.icon_size,
        icons                 = real.icons,
        localised_name        = {"", "???"},
        localised_description = {"", "Complete the prerequisites to reveal the details of this research."},
        prerequisites         = real.prerequisites,
        unit = {
          count       = 100000000,
          ingredients = {{"promethium-science-pack", 1}},
          time        = 60,
        },
        effects = {},
      }
    end
  end
  if #shadows > 0 then data:extend(shadows) end
end
