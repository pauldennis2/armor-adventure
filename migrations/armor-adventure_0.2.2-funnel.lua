-- 0.2.2: the Massive Lightning Funnel was reworked into a funnel + hidden crafter pair
-- (quests/fulgora.lua). Drop the old tracking tables; storage.funnels is rebuilt by a
-- full scan on the next tick, which also gives pre-0.2.2 funnels their crafter.
storage.mlc_entity    = nil
storage.mlc_entities  = nil
storage.mlf2_pairs    = nil
storage.mlf2_viewers  = nil
storage.funnels       = nil

-- Remove GUI panels from development builds of the rework.
for _, player in pairs(game.players) do
    for _, child in pairs(player.gui.relative.children) do
        if child.name:find("^aa_mlf2") then child.destroy() end
    end
end
