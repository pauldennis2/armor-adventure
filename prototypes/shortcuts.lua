data:extend({
  -- Fires on the game's "open GUI" control (left-click) even for entities that have no
  -- GUI of their own. Used to open the Massive Lightning Funnel's hidden crafter,
  -- since a lightning attractor can't be opened.
  {
    type                       = "custom-input",
    name                       = "armor-adventure-open-gui",
    key_sequence               = "",
    linked_game_control        = "open-gui",
    consuming                  = "none",
    include_selected_prototype = true,
  },
  -- Ctrl-click on the Massive Lightning Funnel: inserts held modules into its hidden
  -- crafter, or with an empty hand takes its gems.
  {
    type                       = "custom-input",
    name                       = "armor-adventure-fast-transfer",
    key_sequence               = "",
    linked_game_control        = "fast-entity-transfer",
    consuming                  = "none",
    include_selected_prototype = true,
  },
  {
    type = "custom-input",
    name = "pocket-dimension-toggle",
    key_sequence = "ALT + Q",
    consuming = "game-only",
  },
  {
    type = "shortcut",
    name = "pocket-dimension-toggle",
    action = "lua",
    toggleable = true,
    associated_control_input = "pocket-dimension-toggle",
    icon = "__armor-adventure__/graphics/icons/pocket-dimension-generator.png",
    small_icon = "__armor-adventure__/graphics/icons/pocket-dimension-generator.png",
    technology_to_unlock = "pocket-dimension",
    unavailable_until_unlocked = true,
  },
  {
    type = "custom-input",
    name = "time-stopper-activate",
    key_sequence = "ALT + T",
    consuming = "game-only",
  },
})

-- The time stopper's tech only exists with Panglia (prototypes/technology.lua), and a
-- shortcut naming a missing technology_to_unlock fails to load. The custom-input above
-- stays unconditional so control.lua's script.on_event registration always resolves.
if mods["panglia_planet"] then
  data:extend({
    {
      type = "shortcut",
      name = "time-stopper-activate",
      action = "lua",
      toggleable = true,
      associated_control_input = "time-stopper-activate",
      icon = "__armor-adventure__/graphics/icons/personal-time-stopper.png",
      small_icon = "__armor-adventure__/graphics/icons/personal-time-stopper.png",
      technology_to_unlock = "personal-time-stopper",
    },
  })
end

data:extend({
  -- Promethium Spidertron / Warpotron locator: prints where each one is (clickable GPS
  -- tags). Hotkey unbound by default; set it under Controls.
  {
    type         = "custom-input",
    name         = "armor-adventure-locate-spiders",
    key_sequence = "",
    consuming    = "none",
  },
  {
    type                     = "shortcut",
    name                     = "armor-adventure-locate-spiders",
    action                   = "lua",
    associated_control_input = "armor-adventure-locate-spiders",
    icon                     = "__base__/graphics/icons/spidertron.png",
    icon_size                = 64,
    small_icon               = "__base__/graphics/icons/spidertron.png",
    small_icon_size          = 64,
  },
  -- Armor Forging Station locator: prints where one placed station is. Same hotkey rule.
  {
    type         = "custom-input",
    name         = "armor-adventure-locate-forging-station",
    key_sequence = "",
    consuming    = "none",
  },
  {
    type                     = "shortcut",
    name                     = "armor-adventure-locate-forging-station",
    action                   = "lua",
    associated_control_input = "armor-adventure-locate-forging-station",
    icon                     = "__armor-adventure__/graphics/icons/armor-forging-station.png",
    icon_size                = 64,
    small_icon               = "__armor-adventure__/graphics/icons/armor-forging-station.png",
    small_icon_size          = 64,
  },
})

data:extend({
  -- Right-click the personal beacon in the armor grid to open the floating beacon's module
  -- slots. Right-click has no default action on equipment, and the handler ignores
  -- anything else under the cursor.
  {
    type                       = "custom-input",
    name                       = "armor-adventure-open-personal-beacon",
    key_sequence               = "mouse-button-2",
    consuming                  = "none",
    include_selected_prototype = true,
  },
})
