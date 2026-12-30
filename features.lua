-- Switches for integrations that aren't ready for release. Read in both the data stage
-- (prototypes/*.lua, data-final-fixes.lua) and the control stage (control.lua, quests/).
-- A switched-off integration defines no prototypes and runs no script, even when the
-- other mod is installed.
return {
  -- Rabbasca: vault quest, Ancient Rabbit's Foote, personal warp pylon.
  -- Off for 0.5.0 and 0.6.0: not ready yet.
  rabbasca = false,

  -- Cerys: Personal Radiative Heater. Off for 0.6.0 and 0.7.0, on since 0.8.0 (2026-12-29).
  radiative_heater = true,

  -- Promethium Spidertron: hidden for 0.6.0 (2026-12-17); likely 0.7.0. Its prototypes still
  -- exist (hidden), so the equipment category and runtime are unchanged; nobody can build one.
  promethium_spider = false,

  -- Promethium Warpotron (Rabbasca Underground): shipped in 0.7.0 (2026-12-23). Hidden like the
  -- spider while off. Doesn't need the spider switch.
  promethium_warpotron = true,

  -- Phase Mirror: hidden for 0.9.0 (2026-12-29). Works; undecided how it should be built and
  -- whether it belongs to a planet.
  phase_mirror = false,

  -- Point Laser Defense: hidden for 0.9.0 (2026-12-29). Works; meant to be tied to our own
  -- planet-lumos mod later, whose theme (miniaturization) it fits.
  point_laser_defense = false,

  -- Shield Matrix: built and hidden (2026-12-29). Works; not decided when it ships.
  shield_matrix = false,
}
