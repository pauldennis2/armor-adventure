-- Switches for integrations that aren't ready for release. Read in both the data stage
-- (prototypes/*.lua, data-final-fixes.lua) and the control stage (control.lua, quests/).
-- A switched-off integration defines no prototypes and runs no script, even when the
-- other mod is installed.
return {
  -- Rabbasca: vault quest, Ancient Rabbit's Foote, personal warp pylon.
  -- Off since 2026-12-14: not ready for primetime.
  rabbasca = false,
}
