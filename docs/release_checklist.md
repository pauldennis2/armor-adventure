# Release checklist

Only run this when asked to, or for a particular reason: as of 2026-12-29 the mod isn't being
prepared for public release. For a public release, run it every time. This step exists because 0.5.0 shipped a load error that
only happened without Panglia: the time stopper's shortcut was always defined, but the
technology it unlocks from only existed with Panglia. Every test ran with the full mod
list, so nobody saw it.

## Branches

- `main` is exactly what's released. `build.sh` refuses to build from anything else.
- `dev` holds unreleased work. It's checked out in `armor-adventure/`, which the Factorio
  mods folder links to, so it's what the game loads.
- Hotfix: in a second worktree on `main` (e.g. `git worktree add ../armor-adventure-main main`),
  fix, release as below, then merge `main` into `dev`.
- Feature release: merge `dev` into `main`, release as below.
- Tag every release: `git tag v<version>` on the release commit.

## Steps

1. On `main`: bump `info.json` and `changelog.txt`, then commit. The check tests `HEAD`,
   which is what `build.sh` ships.
2. Run the release check, 5 to 15 minutes with a large mod list. The game can stay open.

   ```
   powershell -ExecutionPolicy Bypass -File tools\release-check.ps1
   ```

3. It must end with `RELEASE CHECK PASSED`. Fix any failure, commit and rerun.
4. `git tag v<version>`, `./build.sh`, then upload `dist/armor-adventure_<version>.zip`.
5. Merge `main` into `dev`.

Options:

| Option | Use |
|---|---|
| `-Source worktree` | Test uncommitted changes, during development |
| `-Source dist\armor-adventure_X.zip` | Test the exact zip you're about to upload |
| `-Quick` | Only the "no optional mods" and "full mod list" setups, about 2 minutes |
| `-Ticks N` | Run each map for N ticks instead of 600 |

## What it checks

- **luacheck**: undefined or misspelled globals (W111/W113) fail the check. Unused-variable
  warnings are counted, not fatal.
- **Every optional-dependency setup.** For each `?` dependency in `info.json` that is
  enabled in your mod list:
  - `only-X`: X on, all other optional dependencies off. This catches content that uses
    X but is guarded on another mod, or not guarded at all.
  - `without-X`: X off, everything else on. This catches content that silently needs X.
  - `none` (no optional mods) and `full` (your mod list as is).

  Turning a mod off also turns off the mods that require it and the libraries only it
  needed, so each run looks like a player who never installed it.
- **Each setup is loaded and played briefly**: `--create` loads all prototypes and runs
  `control.lua`, event registration and `on_init`, then `--benchmark` runs 600 ticks of
  the tick handlers.

Logs for every run are in `%TEMP%\armor-adventure-release-check\logs\<setup>.<create|ticks>.log`.

## What it doesn't check

- **Optional mods you don't have installed.** It lists them as `Not tested`. Install them
  or review their guards by hand.
- **Player actions.** A benchmark has no player, so equipping gear, shortcuts, GUIs and
  quest steps don't run. An error there needs a playtest without the mod in question.
- **Mod settings and `features.lua` flags.** It uses your current settings only.
- **Other mods' bugs.** If the failing prototype isn't ours (the log's `Source:` line names
  it), check whether that mod fails without ours before treating it as our bug.

## Writing guarded code

Most of these bugs are a prototype that references another prototype which only exists
with some mod. Rules:

- Anything that names a mod-specific prototype (`technology_to_unlock`, `prerequisites`,
  recipe ingredients, `unlock-recipe` effects, `place_as_equipment_result`, ...) goes
  inside the same `if mods["X"]` block as what it references, or one that implies it.
  Panglia implies Moshine, because Panglia requires it.
- In control code, guard every call that takes a prototype name: `insert`,
  `get_item_count`, `create_entity`, `set_shortcut_toggled`, event filters,
  `script.on_event("custom-input")`, `technologies[...]`. Use `script.active_mods[...]`,
  or test `prototypes.<type>[name]` first. Comparing names (`eq.name == "..."`) is always
  safe.
- `armor.has_tech` is safe with a missing tech, but `force.technologies[name].researched`
  is not.
