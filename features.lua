-- Switches for integrations that aren't ready for release. Read in both the data stage
-- (prototypes/*.lua, data-final-fixes.lua) and the control stage (control.lua, quests/).
-- A switched-off integration defines no prototypes and runs no script, even when the
-- other mod is installed.
return {
  -- Rabbasca: vault quest, Ancient Rabbit's Foote, personal warp pylon.
  -- Off for 0.5.0 and 0.6.0: not ready yet.
  rabbasca = false,

  -- Cerys: Personal Radiative Heater. Hidden for 0.6.0 (2026-12-17); a potential 0.7.0
  -- feature. Its runtime (equipment/radiative_heater.lua) finds no prototypes and idles.
  radiative_heater = false,

  -- Promethium Spidertron: hidden for 0.6.0 (2026-12-17); likely 0.7.0. Its prototypes still
  -- exist (hidden), so the equipment category and runtime are unchanged; nobody can build one.
  promethium_spider = false,

  -- Promethium Warpotron (Rabbasca Underground): shipped in 0.7.0 (2026-12-23). Hidden like the
  -- spider while off. Doesn't need the spider switch.
  promethium_warpotron = true,
}
