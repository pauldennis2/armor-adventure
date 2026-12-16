-- luacheck config for a Factorio 2.x mod (Lua 5.2). Run from the repo root:
--   C:\Users\aaeam\tools\luacheck.exe .
std = "lua52"
max_line_length = false
exclude_files = {"dist/", ".claude/"}

-- Globals Factorio provides in every stage.
read_globals = {
  "log", "localised_print", "serpent", "table_size", "helpers", "util", "defines",
  "settings", "mods", "feature_flags",
  table = {fields = {"deepcopy", "compare"}},
  string = {fields = {"split"}},
}

-- Data stage (data*.lua, prototypes/). kg/tons come from the base game's lualib,
-- create_spidertron from base's entities.lua; Rabbasca and PlanetsLib are globals set by
-- those mods.
local data_stage = {
  globals      = {"data"},
  read_globals = {"kg", "tons", "create_spidertron", "Rabbasca", "PlanetsLib"},
}
files["data.lua"]             = data_stage
files["data-updates.lua"]     = data_stage
files["data-final-fixes.lua"] = data_stage
files["prototypes/"]          = data_stage
files["settings.lua"]         = data_stage

-- Control stage. storage and game are written through (storage.x = ..., player.opened = ...),
-- so they are globals rather than read globals.
local control = {
  globals      = {"storage", "game"},
  read_globals = {"script", "rendering", "prototypes", "remote", "commands"},
}
files["control.lua"]         = control
files["features.lua"]        = control
files["equipment/"]          = control
files["lib/"]                = control
files["quests/"]             = control
files["migrations/"]         = control
