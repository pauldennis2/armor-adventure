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
    key_sequence = "ALT + B",
    consuming = "game-only",
  },
  {
    type = "shortcut",
    name = "pocket-dimension-toggle",
    action = "lua",
    toggleable = true,
    associated_control_input = "pocket-dimension-toggle",
    icon = "__base__/graphics/icons/blueprint.png",
    small_icon = "__base__/graphics/icons/blueprint.png",
    technology_to_unlock = "pocket-dimension",
  },
  {
    type = "custom-input",
    name = "time-stopper-activate",
    key_sequence = "ALT + T",
    consuming = "game-only",
  },
  {
    type = "shortcut",
    name = "time-stopper-activate",
    action = "lua",
    toggleable = true,
    associated_control_input = "time-stopper-activate",
    icon = "__base__/graphics/icons/battery-mk2-equipment.png",
    small_icon = "__base__/graphics/icons/battery-mk2-equipment.png",
    technology_to_unlock = "personal-time-stopper",
  },
})
