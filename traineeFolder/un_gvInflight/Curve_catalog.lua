local crvName = "el BF std"

local input = "CH60"                                            -- input for Butterfly curve (where curves are switched)



local  crv_Y = {
--    display text              GV label ethos      trim reverse ?
        {"crv Y1",			    "Y1", direction=1},
        {"crv Y2",			    "Y2", direction=1},
        {"crv Y3",			    "Y3", direction=1},
        {"crv Y4",			    "Y4", direction=1},
        {"crv Y5",			    "Y5", direction=1},
        {"crv Y6",			    "Y6", direction=1},
        {"crv Y7",			    "Y7", direction=1},
         }

local src = system.getSource({name=input, category = CATEGORY_CHANNELS})       -- input src

return crv_Y ,crvName , src

