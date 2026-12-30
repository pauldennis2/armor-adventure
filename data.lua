require("prototypes.groups")
require("prototypes.item")
require("prototypes.equipment")
require("prototypes.recipe")
require("prototypes.void")             -- Pocket Dimension Generator materials
require("prototypes.fusion_roboport")  -- before technology: its tech must exist for exploration-mode covering
require("prototypes.tenebris")         -- likewise (the shadow-gem trigger tech)
require("prototypes.cerys")            -- Personal Radiative Heater (Cerys only)
require("prototypes.resistance_field_generator")
require("prototypes.matrix_laser_defense")
require("prototypes.shield_matrix")
require("prototypes.prismatic_laser")     -- after the matrix laser (Planet Crucible only)
require("prototypes.battle_equipment")  -- Phase Mirror, Kinetic Reservoir
require("prototypes.promethium_core")  -- after equipment: copies the tesla turret
require("prototypes.promethium_spider") -- after all equipment: adds its category to the whitelist
require("prototypes.promethium_warpotron") -- after the spider: copies its stats (Rabbasca Underground only)
require("prototypes.technology")
require("prototypes.entity")
require("prototypes.mirror_images")    -- after entity (armor animation) and the Warpotron
require("prototypes.battle_effects")   -- shockwave and mirror image beam
require("prototypes.shortcuts")
require("prototypes.tips")
require("prototypes.tiles")

-- Items placed as equipment of another name: give them an explicit localised name.
-- Recipe generators in other mods (the recycler's, Panglia's crushing, macerating) name
-- such an item "equipment-name.<item name>", which doesn't exist; an explicit name wins.
-- Runs here, before those generators' data-updates. Our items only (our subgroups).
for name, item in pairs(data.raw["item"]) do
  local eq = item.place_as_equipment_result
  if eq and eq ~= name and not item.localised_name and not item.place_result
     and item.subgroup and item.subgroup:find("^armor%-adventure%-") then
    item.localised_name = {"item-name." .. name}
  end
end
