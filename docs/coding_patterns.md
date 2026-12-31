# Coding Patterns

## Module Structure

```
control.lua     — hub: storage init + one registration per shared event, dispatching to modules
lib/
  armor.lua       — worn-armor helpers (worn_grid, find_equipment, find_player_for_grid, has_tech)
  surface_list.lua — which of our surfaces the remote view list shows
  exploration.lua — exploration mode: COVERED_TECHS and the reveal logic
equipment/
  rules.lua            — uniqueness groups, quality gate, AFS research gate, Promethium-only hint
  personal_beacon.lua  — personal beacon / biobeacon
  pocket_dimension.lua — pocket dimension
  time_stopper.lua     — personal time stopper
  warp_pylon.lua       — personal warp pylon (Rabbasca)
  combat.lua           — regenerative plating, Dimensional Safety Hatch, combat roboports
  forging_station.lua  — AFS crafting bonus, spilled AFS placement
  mk2_perks.lua        — armor perks: running-speed penalty, spark trail, personal fridge
  fusion_roboport.lua  — personal fusion roboport (Vesta)
quests/
  quests.lua    — dispatcher: quest event registrations, tick-59 handler, hooks for control.lua
  <planet>.lua  — one module per planet quest (aquilo, castra, fulgora, gleba, ...)
```

Feature modules export functions; they don't register events that other features also
use. `control.lua` registers those once and calls into each module.

---

## Surface-Driven Tick Registration

Planet quest work runs on `on_nth_tick(59)`. This handler is **registered and deregistered dynamically** rather than running a surface check inside a permanent handler.

> **Current state:** the dynamic registration below was replaced by an always-on handler
> (every quest module's `on_tick_59()` runs and early-returns when idle), because
> surface-change events can be suppressed by other mods. See the comment in `quests/quests.lua`.

**Why 59?** It's a dedicated slot used only by planet quests. `on_nth_tick(60)` belongs to `control.lua` (time stopper, personal fridge, warp pylon). Using different N values avoids Factorio's last-registration-wins overwrite.

**How it works:**

`quests.refresh()` is called whenever relevant state changes:
- A player changes surface (`on_player_changed_surface`)
- A tech is researched (`on_research_finished`)
- The mod configuration changes (`on_configuration_changed`)

`refresh()` scans all players and calls `script.on_nth_tick(59, handler_or_nil)`:
- No player on a quest surface → `nil` (deregistered, zero UPS cost)
- Players all on the same quest surface + tech researched → register that planet's handler
- Players on **different** quest surfaces → `nil` (split-party rule, see below)

Adding a new planet quest means:
1. Create `quests/<planet>.lua` with an `on_tick_59()` function
2. Add a `make_handler("surfacename")` branch in `quests/quests.lua`
3. Add the tech name to `QUEST_TECH_SURFACES` if there's a research gate

---

## The Split-Party Rule

In multiplayer, `on_nth_tick(N)` is global — there is no per-player handler. If player A is on Castra and player B is on Gleba simultaneously, whichever surface-change event fires last would overwrite the other player's quest handler, causing undefined behavior (e.g., the SIMULAC Commander losing its tick loop mid-fight).

**Rule: if any two players are on different quest surfaces, all quest handlers are disabled.**

This is intentional. Planet quests are cooperative. Never split the party.

---

## Factorio Event Ownership Rules

Each event type can only have **one handler per mod**. A second `script.on_event(...)` or `script.on_nth_tick(N, ...)` for the same event/N silently replaces the first — no error, no warning.

Current ownership:
| Handler | Owner |
|---|---|
| `on_nth_tick(1)` | `quests.lua` (lightning funnel drain, Castra SMF) |
| `on_nth_tick(3)` | `quests.lua` (Moshine train detection) |
| `on_nth_tick(4)` | `control.lua` → `mk2_perks` (spark trail) |
| `on_nth_tick(10)` | `control.lua` → `combat` (safety hatch invulnerability) |
| `on_nth_tick(20)` | `quests.lua` (Castra laser attack, funnel charge panel, Gleba follow) |
| `on_nth_tick(30)` | `control.lua` → `combat` (combat roboports) |
| `on_nth_tick(59)` | `quests.lua` (planet quests, Tenebris lights) |
| `on_nth_tick(60)` | `control.lua` → time stopper, fridge, warp pylon, fusion roboport, `quests.on_tick_60` (Rabbasca) |
| `on_nth_tick(3600)` | `quests.lua` (Castra meter drain) |
| built / mined / `on_entity_died` | `quests.lua` |
| `on_script_trigger_effect` | `quests.lua` |
| `on_pre_player_died` | `equipment/fusion_roboport.lua` |
| GUI events, `on_chunk_generated`, `on_player_changed_surface` | `control.lua`, which calls the `quests.lua` hooks |
| All others | `control.lua` |

When adding a new event registration, check this table first.
