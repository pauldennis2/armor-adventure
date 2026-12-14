-- Tips and tricks: an "Armor Adventure" category (a title entry with indented entries
-- under it). Text lives in locale [tips-and-tricks-item-name/description].
--
-- The quest walkthroughs (Gleba, Moshine) spell out a quest, so they only exist when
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

if not EXPLORATION_MODE then
  data:extend({
    tip("armor-adventure-gleba-quest", "g-a", researched("armor-adventure-gleba")),
  })
  if mods["Moshine"] then
    data:extend({
      tip("armor-adventure-moshine-quest", "m-a", researched("magnetic-data-agitation")),
    })
  end
end
