-- The Phase Mirror's images (runtime: equipment/battle_kit.lua): short-lived copies of the
-- Promethium Armor's wearer and of the Promethium Warpotron, there to be shot at.
-- Loaded after prototypes/entity.lua (the armor's animation) and the Warpotron.

local RESISTANCES = {
  {type = "physical",  decrease = 50, percent = 70},
  {type = "explosion", decrease = 50, percent = 70},
  {type = "laser",     decrease = 10, percent = 70},
  {type = "electric",  decrease = 10, percent = 70},
  {type = "acid",      percent = 80},
  {type = "fire",      percent = 100},
}

local function make_image(proto, name, health)
  proto.name                    = name
  proto.localised_name          = {"entity-name.mirror-image"}
  proto.localised_description   = nil
  proto.max_health              = health
  proto.resistances             = table.deepcopy(RESISTANCES)
  proto.hidden                  = true
  proto.hidden_in_factoriopedia = true
  proto.minable                 = nil
  proto.alert_when_damaged      = false
  proto.flags                   = {"placeable-off-grid", "not-blueprintable", "not-deconstructable",
                                   "not-repairable", "not-flammable", "not-in-kill-statistics"}
  data:extend({proto})
end

local character = table.deepcopy(data.raw["character"]["character"])
for _, animation in ipairs(character.animations) do
  if animation.armors and animation.armors[1] == "mech-armor-mk2" then
    -- The only animation, and not tied to an armor: the image wears nothing.
    local only = table.deepcopy(animation)
    only.armors = nil
    character.animations = {only}
    break
  end
end
character.character_corpse = nil  -- nothing left behind
make_image(character, "mirror-image-character", 5000)

local warpotron = data.raw["spider-vehicle"]["promethium-warpotron"]
if warpotron then
  local image = table.deepcopy(warpotron)
  image.equipment_grid       = nil
  image.guns                 = nil
  image.inventory_size       = 0
  image.trash_inventory_size = 0
  image.corpse               = nil
  image.allow_passengers     = false
  make_image(image, "mirror-image-warpotron", 10000)
end
