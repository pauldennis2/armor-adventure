# Factorio 2.1 Migration Notes

Research notes for porting Armor Adventure from Factorio 2.0 to 2.1. No code changed yet.

## Sources

All from the local install, which is **2.1.27**:

- `C:\Program Files (x86)\Steam\steamapps\common\Factorio\data\changelog.txt`: the Modding and
  Scripting sections of 2.1.7 (the first 2.1 release, where most breaking changes landed) through 2.1.27.
- `C:\Program Files (x86)\Steam\steamapps\common\Factorio\doc-html\prototype-api.json`
  (and `runtime-api.json`): the offline API docs, used to confirm field shapes and defaults.
- Vanilla 2.1 prototypes in `data\base` and `data\space-age`, used to confirm which recipe categories still exist.

## Summary

The port is mostly mechanical. Nearly all the work is on the prototype side. Breaking changes that hit this mod:

| # | Change | Where | Count |
|---|--------|-------|-------|
| 1 | `RecipePrototype::category` removed → `categories` (array) | `prototypes/recipe.lua` | ~35 recipes |
| 2 | Product `probability` → `independent_probability` | `prototypes/recipe.lua`, `data-final-fixes.lua` | 3 |
| 3 | `result_is_always_fresh` / `reset_freshness_on_craft` moved from recipe onto each product | `prototypes/recipe.lua` | 2 |
| 4 | `MineEntityTechnologyTrigger::entity` → `entities` (array) | `prototypes/technology.lua` | 7 |
| 5 | `defines.inventory.assembling_machine_input` removed → `crafter_input` | `quests/*.lua` | 3 |
| 6 | `info.json` `factorio_version` / dependency versions | `info.json` | 1 |

Plus one companion-mod break that the port exposes: the Rabbasca remote interface (see below).

## Required changes, in detail

### 1. Recipe categories (prototype stage)

2.1 removed `category` and `additional_categories` from `RecipePrototype`. They're replaced by
`categories`, an array of `RecipeCategoryID`.

- The default is `{"crafting"}`. The array can't be empty.
- The character now crafts `{"crafting", "hand-crafting"}`, so recipes with no category stay
  handcraftable, as before. Recipes in `armor-forging` and similar categories stay AFS-only, as intended.
- All categories this mod uses still exist in 2.1: `crafting`, `crafting-with-fluid`, `advanced-crafting`
  (base), `metallurgy` (space-age), and `recycling` (moved from base to the quality/recycler mod,
  which space-age always loads). The mod's own categories and the companion-mod categories are
  unaffected (`harvesting`, `cosmic_incubator`, `data-processing`, `rabbasca-vault-extraction`,
  `aquilo-elevator-construction`, `armor-forging`). Moshine 1.2.14 still defines `data-processing`.
- Removed combined categories (`crafting-with-fluid-or-metallurgy`, `metallurgy-or-assembling`,
  `organic-or-*`, `electronics*`, etc.): **none used by this mod.**

Fix: replace every `category = "x"` with `categories = {"x"}`. Affected lines in
`prototypes/recipe.lua`: 14, 30, 76, 88, 101, 117, 130, 142, 154, 181, 196, 208, 264, 282, 299,
320, 337, 354, 370, 389, 412, 429, 446, 482, 496, 513, 526, 557, 573, 596, 633.

Ignore `prototypes/tips.lua:10,24`. Those are tips-and-tricks categories, which aren't recipes.

Note that 2.1 also renamed the Space Age **recipes** `molten-iron` and `molten-copper` to
`iron-ore-melting` and `copper-ore-melting`. Only the recipes were renamed; the **fluid**
`molten-iron` (used in `recipe.lua:340`) is unchanged. This mod never references the recipes by
name, so no change is needed.

### 2. Product probability

`ProductPrototype` became `ProductPrototypeBase`. `probability` was replaced by
`independent_probability`; there's also a new `shared_probability` range, which we don't need.

- `prototypes/recipe.lua:82`: demolisher-heart-fragment-large recycling, 0.25
- `prototypes/recipe.lua:94`: demolisher-heart-fragment-small recycling, 0.25
- `data-final-fixes.lua:101`: pentapod-tissue-samples recycling override, 0.25

Not affected: `prototypes/equipment.lua:83` (`ptc.action.probability`) is a trigger probability,
which isn't a recipe product, and `entity.lua:848` (`autoplace.probability_expression`).

### 3. Freshness flags moved to products

`RecipePrototype::reset_freshness_on_craft` and `result_is_always_fresh` were moved to
`ItemProductPrototype` (`reset_freshness_on_craft`, `always_fresh`).

- `prototypes/recipe.lua:360` (deosil-motion-data) and `:376` (widdershins-motion-data): move
  `reset_freshness_on_craft = true` into the result entry. This matters for the 1-second spoil
  window in the Moshine vortex quest, so test it.

### 4. Research triggers

`MineEntityTechnologyTrigger::entity` became `entities`, a required array with at least one element.

`prototypes/technology.lua`: 204, 256, 378, 389, 424, 501, 566.
`{type = "mine-entity", entity = "x"}` → `{type = "mine-entity", entities = {"x"}}`.

`craft-item` triggers (188, 318) are unchanged.

### 5. Crafter inventory defines (runtime)

`defines.inventory.assembling_machine_input`, `furnace_source` and `rocket_silo_input` were removed.
Use `defines.inventory.crafter_input` instead (the same applies to output, modules and trash).

- `quests/aquilo.lua:437`
- `quests/gleba.lua:159`
- `quests/moshine.lua:107`

This would be a **runtime crash** the first time each quest path runs, not a load-time error,
so it's easy to miss in a quick smoke test.

### 6. info.json

- `factorio_version`: `"2.0"` → `"2.1"`. That makes the release 2.1-only; keep 0.2.x as the 2.0 line if desired.
- `base >= 2.1.0`, `space-age >= 2.1.0`.
- Optional: 2.1 adds the `+` dependency modifier ("optional but recommended, enabled by default").
  We probably don't want it for the planet mods, but it's available.
- Optional: 2.1.18 added `migrates_from` (to take over another mod's storage). Not needed.

## Companion mods

All companion mods have 2.1 builds in the mods folder: castra-prime 0.9.5, castra-prime-assets 1.1.0,
Moshine 1.2.14, panglia_planet 0.8.2, planet-rabbasca 0.24.4, rabbasca-assets 2.5.0, apia 0.5.2.

Spot-checked cross-mod names against those zips. These are all present: Moshine items and
categories (`datacell-raw-data`, `raw-data`, `datacell-empty`, `magnet`, `ai-tier-10`,
`data-processing`, `processing-grid`, `moshine-processes`, `accepted_seeds`); Panglia
(`panglia_branbalite_slurry`, `cosmic_incubator`); Castra (`castra-enemy-tank`, `castra_prime_ignore`,
atom-forge sprites); apia biosynthesizer sprites; Rabbasca (`rabbasca-warp-pylon`, `rabbasca-warp-core`,
`only_on_harenic_surface`, `conduit-icon.png`).

**Problem: Rabbasca remote interface.** planet-rabbasca 0.24.4 doesn't define a
`rabbasca_warp_pylons` remote interface. Its only remote interface is `rabbasca_warp_inventory`;
`register_pylon` exists only as an internal module function. As a result:
- `control.lua:1260` and `:1443` are guarded, so the personal warp pylon silently does nothing.
- `control.lua:1247` calls `remote.call("rabbasca_warp_pylons", "unregister_pylon", ...)` **unguarded**.
  That will error as soon as it runs. It needs the same guard regardless of the port.
- Working notes mention "until/unless our PR is merged." It looks unmerged as of 0.24.4.
  We need a decision: wait on the PR, find another hook, or gate the feature off when the interface is missing.
- **Resolved (2026-12-12):** Rabbasca has a supported hook, the `rabbasca-warpers` mod-data. Entity names in
  `data.pylons` are treated as warp pylons: registered on `script_raised_built`, re-registered on
  `script_raised_teleported`, unregistered via `on_object_destroyed`. `data-final-fixes.lua` adds our pylon there;
  `control.lua` creates it with `raise_built` and raises a teleport event after each 10 tiles of movement.

## Verified not affected

Searched, and either not used by this mod or already in the new form:

- Fluid API rework (`LuaEntity::fluidbox`/`LuaFluidBox` removed, `remove_fluid` → `extract_fluid`,
  `set_fluid` signature): not used.
- `LuaEntity::active` and `minable` writes removed: not used at runtime. The `minable = nil` lines are prototype data.
- `LuaRecipe(Prototype)::category` reads, `LuaGroup`, `game.create_profiler`, `defines.default_icon_size`,
  quick-bar slot API, `pipette_entity`, `neighbours`, display panel and control-behavior renames,
  `fuel_category`: not used.
- `FluidBox::minimum_temperature`/`maximum_temperature`/`hide_connection_info`: not set. The AFS
  fluid box (`entity.lua:194`) uses only `production_type`/`filter`/`volume`/`pipe_connections`.
- Graphics-set field moves (circuit_connector layers, generator/mining-drill pictures, container
  `picture` → Sprite4Way): the mod only deep-copies vanilla entities and replaces
  `graphics_set.animation`, so it inherits the 2.1 shapes.
- `tool` item type still exists (used at `item.lua:371` for panglia-essence-of-speed).
- `CustomInputPrototype` key names: `"ALT + B"` and `"ALT + T"` are standard.
- Module quality effect values were divided by 10 in 2.1: the mod defines no module or beacon effects.

## Behavior changes to test

These aren't load errors, but they can change how the mod plays:

- **`LuaPlayer::teleport()` no longer exits remote view.** Quest teleports (pocket dimension
  `control.lua:951/958/990`, Aquilo depot `aquilo.lua:418/425`, Rabbasca vault `rabbasca.lua:445/458/465`,
  safe-surface `control.lua:183`) could leave a player who triggers them from remote view stuck in
  remote view. Possibly add an explicit `player.exit_remote_view()` (to be verified against the runtime docs).
- **`FluidIngredientPrototype::fluidbox_multiplier` now defaults to 3.** The AFS will buffer up to
  3× a recipe's fluid. The thermodynamic regulator needs 250 cold fluoroketone, so 750 is under the
  1000 volume and should be fine.
- **Quality rework** (`next_probability` ×10, `chain_probability`, quality effects /10): affects
  how quality rolls in the AFS and harvester feel, but no code changes. Recheck the "legendary craft" balance.
- **Recipe category changes inside companion mods** (e.g. Castra's forge re-categorizing): the
  `castra_prime_ignore` flag still exists in Castra 0.9.5, but confirm our recipes stay where intended.
- Agricultural towers gained module support in 2.1 (Moshine's processing-grid is one). Probably harmless.

## Suggested order of work

1. `info.json` version bump.
2. Prototype fixes (1–4) in one pass. These are load-blocking, so the game won't start until they're done.
3. Runtime defines fix (5) and guard `control.lua:1247`.
4. Load-test: launch with the mod plus all companions enabled and fix any remaining prototype errors.
   Then load a 2.0 save to check for migration issues.
5. Playtest each quest path that touches changed code: Aquilo depot and elevator, Gleba harvester,
   Moshine vortex (freshness), Vulcanus recycling probabilities, every mine-entity trigger tech,
   and teleports from remote view.
6. Decide the Rabbasca warp-pylon approach.
