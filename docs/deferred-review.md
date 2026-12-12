# Deferred Review Items

Concerns logged for later review. Not urgent; revisit after the Factorio 2.1 port.

## Logged 2026-12-11

1. **Rabbasca icon dependency.** The uncommitted warp-pylon changes in `prototypes/item.lua` and
   `prototypes/technology.lua` reference `__rabbasca-assets__/graphics/by-hurricane/conduit-icon.png`,
   but `info.json` only declares `? planet-rabbasca`. Confirm that planet-rabbasca always pulls in
   rabbasca-assets; if not, add `? rabbasca-assets` (or guard with `mods["rabbasca-assets"]`) so the
   icons can't fail to load.

2. **Stale build.** `dist/` only contains `armor-adventure_0.2.0.zip`, while `info.json` is at 0.2.1.
   Rebuild with `build.sh` before any release.

## Found during 2.1 load test (2026-12-11)

3. **Mod doesn't load without Panglia.** `prototypes/shortcuts.lua:32`: the `time-stopper-activate`
   shortcut is defined unconditionally, but its `technology_to_unlock = "personal-time-stopper"` only
   exists under `mods["panglia_planet"]`. Loading base + space-age + armor-adventure alone fails with
   "technology with name 'personal-time-stopper' does not exist". Wrap the custom-input and shortcut in
   `if mods["panglia_planet"]` (and check control.lua handles the input not existing).

4. **Large demolisher fragment recycling is overwritten.** The recycler mod auto-generates a reverse
   recipe for `demolisher-heart-fragment-compress` (5 small → 1 large) named
   `demolisher-heart-fragment-large-recycling`, which replaces ours. In-game it gives 1.25 small
   fragments instead of "25% chance of itself". The small-fragment one is fine. Fix: add
   `auto_recycle = false` to the compress recipe (`prototypes/recipe.lua`, ~line 61). This may predate
   2.1; couldn't verify against 2.0's code.
