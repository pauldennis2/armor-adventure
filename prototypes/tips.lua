-- Tips and tricks: an "Armor Adventure" category (a title entry with indented entries
-- under it). Text lives in locale [tips-and-tricks-item-name/description].
--
-- The quest walkthroughs (one per planet) spell out a quest, so they only exist when
-- exploration mode is off: with it on, finding out how a quest works is part of the game.
--
-- Style for the text:
--   * Rich-text links ([item=…], [technology=…], [planet=…], [fluid=…], [recipe=…]), never
--     a plain name next to its link.
--   * Link only the first mention of a thing in an entry; later mentions are plain text
--     ("The [planet=gleba] component is … only work on Gleba.").
--   * Keep some mystery: no exact thresholds or rates ("close to it", "a very high speed").

local EXPLORATION_MODE = settings.startup["armor-adventure-exploration-mode"].value

local CATEGORY = "armor-adventure"

local function tip(name, order, trigger)
  return {
    type     = "tips-and-tricks-item",
    name     = name,
    category = CATEGORY,
    order    = order,
    indent   = 1,
    trigger  = trigger or {type = "time-elapsed", ticks = 1},
  }
end

local function researched(tech)
  return {type = "research", technology = tech}
end

data:extend({
  {
    type  = "tips-and-tricks-item-category",
    name  = CATEGORY,
    order = "z-[armor-adventure]",
  },
  {
    type     = "tips-and-tricks-item",
    name     = CATEGORY,
    category = CATEGORY,
    order    = "a",
    is_title = true,
    trigger  = {type = "time-elapsed", ticks = 1},
  },
  tip("armor-adventure-getting-started", "b"),
  tip("armor-adventure-exploration-mode", "c"),
  tip("armor-adventure-packing", "d", researched("mech-armor-mk2")),
})

-- Quest walkthroughs: base planets in the overview's order (e-*), then planet mods
-- alphabetically (m-*). Each appears once its quest becomes available.
if not EXPLORATION_MODE then
  data:extend({
    tip("armor-adventure-nauvis-quest",   "e-a", researched("armor-adventure-nauvis")),
    tip("armor-adventure-vulcanus-quest", "e-b", researched("mech-armor-mk2")),
    tip("armor-adventure-gleba-quest",    "e-c", researched("armor-adventure-gleba")),
    tip("armor-adventure-fulgora-quest",  "e-d", researched("armor-adventure-fulgora")),
    tip("armor-adventure-aquilo-quest",   "e-e", researched("armor-adventure-aquilo")),
  })
  if mods["castra-prime"] then
    data:extend({
      tip("armor-adventure-castra-quest", "m-castra", researched("castra-simulac-investigation")),
    })
  end
  if mods["Moshine"] then
    data:extend({
      tip("armor-adventure-moshine-quest", "m-moshine", researched("magnetic-data-agitation")),
    })
  end
  if mods["panglia_planet"] then
    data:extend({
      tip("armor-adventure-panglia-quest", "m-panglia", researched("forge-promethium-armor")),
    })
  end
  if mods["tenebris-prime"] then
    data:extend({
      tip("armor-adventure-tenebris-quest", "m-tenebris", researched("shadow-goggles")),
    })
  end
end
