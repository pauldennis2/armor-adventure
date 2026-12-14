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

## Logged 2026-12-13

4. **Low priority: dart quality probably does nothing.** `quests/gleba.lua` has a
   `DART_QUALITY_MULTIPLIER` (normal ×1 … legendary ×5 biomass from a harvested unit), but the
   quality is read from `event.source_entity` in the `mind-control-hit` script trigger. That's the
   shooter (the character, always normal quality), not the dart, so every dart likely counts as
   normal. Untested. To fix it, find a way to carry the ammo's quality to the hit, for example
   reading the quality of the ammo in the player's gun slot when the dart is fired, or giving each
   quality its own projectile. Then decide what quality should scale (biomass, follow speed, or the
   size of enemy it can control).
