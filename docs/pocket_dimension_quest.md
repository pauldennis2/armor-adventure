# Pocket Dimension Generator: quest design (WIP)

Status (2026-12-14): **design in progress, not built.** The PDG is hidden in-game for 0.5.0
(`pocket-dimension` and `pocket-dimension-roboport` techs, the PDG item and recipe, and the
promethium dust item and recipe are all `hidden = true`; the toggle shortcut is
`unavailable_until_unlocked`). The pocket dimension's runtime (`equipment/pocket_dimension.lua`)
is unchanged and still works where the tech is already researched.

## Decisions so far

- The PDG is a reward unlocked by the Promethium Armor itself, **not** tied to a planet mod.
- The quest takes place **in space**: a void/spacetime concept fits space platforms.
- Start simple; it can get more complicated or interesting later.
- **Quality must stay reachable.** A player should be able to get a legendary PDG with work and
  modules, without endless upcycling. That's why the time-limited intermediate is a **fluid**:
  fluids carry no quality, so the final quality depends only on the item ingredients and modules.
- Anti-refrigeration measures are **not** a concern for now. (My earlier assumption about how
  fridge mods work was wrong, per the user; don't rely on it.)

## Crafting chain (working draft)

Distances are measured on the Solar System Edge → Shattered Planet route, from the edge.

| Step | Recipe | Where | Notes |
|------|--------|-------|-------|
| 1 | Promethium asteroid chunk → 5 **Promethium Dust** | Crusher (space only) | **Built** (hidden). `promethium-dust` item + recipe; unlocks on `pocket-dimension` for now. Productivity allowed, no chunk return. Placeholder icon (tinted vanilla chunk); wants a custom `graphics/icons/promethium-dust.png`. |
| 2 | → **Void Energy** (fluid) | Assembler, **beyond ~55k** | Inputs TBD. Vacuum-only (recipe surface condition: pressure 0). |
| 3 | Promethium Dust + Void Energy → **Void Dust** | Space | Void Dust **spoils** (about 3 min). |
| 4 | Void Dust + low density structure + processing unit → **Dimensional Matrix** | **Within ~45k** | The time limit: void dust made out deep must be used after flying back inside. |
| 5 | Dimensional Matrix is a component of the **PDG** recipe | Armor Forging Station | The first matrix probably completes a trigger tech that unlocks the PDG. |

The gap between 45k and 55k is deliberate, so the two zones don't touch.

## Implementation notes

- **Space-only recipes:** a recipe surface condition (`pressure`, max 0). No script.
- **Distance gating:** there is **no event** for distance milestones. Poll once a second:
  loop over `game.forces.player.platforms`, and for each one compute km along the route =
  `platform.distance` (0–1 along `platform.space_connection`) × the connection's length. Cheap:
  few platforms, plain arithmetic. A platform on any other route, or parked at a planet, counts as "not out deep".
- **Making recipes obey the distance:** the script writes a custom surface property (e.g.
  `void-depth`) on each platform's surface with `LuaSurface.set_property`. Recipes then use normal
  `surface_conditions` on it, and machines stop and start by themselves. The mod already
  defines custom surface properties (`pocket-magnitude`, `pocket-construction-access`).
  **To verify:** that `set_property` works on platform surfaces and that running machines pick
  up the change live.
- **Fluids can't spoil.** If Void Energy should ever decay, a script must drain it. A cheaper
  option discussed: **wipe it when crossing the threshold**: detect the crossing in the poll
  above (compare with the side recorded last time), and only then find the fluid-holding
  entities on that platform and remove Void Energy (`LuaEntity.remove_fluid` /
  `LuaFluidBox.flush`, which empties the connected segment; **to verify**). The expensive part
  runs only once per crossing. Open question: which direction triggers the wipe (heading inward,
  or outward), now that Void Dust is the spoiling item.
- Native fluid tools if wanted: pipe **connection categories** (like fusion plasma) limit a fluid
  to machine-to-machine links; `max_pipeline_extent` caps how far it can be piped.

## Ideas parked for later

- **Rotating demands (sushi belt):** a "void anchor" container wants one item at a time in an
  unpredictable order (green circuits, then LDS, then iron plates…), and sends the current
  request out as a circuit signal so players can filter inserters from a sushi belt. A script
  polls about once a second. Don't switch an assembler's recipe from script: that ejects
  ingredients, which is messy on a platform.
- **Speed band:** a recipe that only runs while the platform holds a speed band (e.g. 340–360 km/s;
  ±1 km/s is too tight to be fun). Same surface property trick (`rift-velocity`). Need to
  check whether the hub can put the platform's speed on a circuit signal.

## Open questions

- Inputs for Void Energy (step 2) besides vacuum and distance.
- Exact thresholds (55k / 45k are placeholders) and Void Dust spoil time.
- Does the trigger tech fire on the first Dimensional Matrix, or on something else?
- Does `pocket-dimension-roboport` stay a plain research after the PDG?
- What the PDG recipe looks like around the matrix (currently a placeholder: fusion reactor
  equipment + steel).
- Tips-and-tricks walkthrough once built (same style as the planet walkthroughs).
