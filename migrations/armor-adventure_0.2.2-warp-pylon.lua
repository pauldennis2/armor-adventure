-- 0.2.2: personal warp pylons now register with Rabbasca through its "rabbasca-warpers"
-- mod-data. Pylons created before this were never registered; forgetting their last
-- registered position makes control.lua's 1-second handler register them.
storage.personal_warp_pylon_pos = {}
