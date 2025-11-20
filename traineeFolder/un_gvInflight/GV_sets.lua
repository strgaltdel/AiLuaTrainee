local GV={}

local setnames = {
    "Standard",
    "Mains",
    "Wing",
    }


function GV:getSetNames()
    return setnames
end

function GV:getDataSet(dataSet)


    local data      = {}


    -- set standard
    data[1] = {
        "ail_out_diff",
        "ail_inp_rate",
        "ail_inp_xpo",
        "elevator_inp_rate",
    --    "elevator_inp_xpo",
        "elev_by_motor",
        "elev_by_crow",

        }

    --  simple input settings
    data[2] = {
            "ail_out_diff",
            "elevator_inp_rate",
            "elevator_inp_xpo",
            "ail_inp_rate",
            "ail_inp_xpo",
        --    "v_diff",
            }

    -- flap settings
    data[3] = {
            "ail2_cmb_in",
            "cmb2_ail_out",
            "snap_fin_up",
            "snap_fin_dwn",
            "snap_aout_up",
            "snap_aout_dwn",
            }

      --  print("return dataset",dataSet)
    return data[dataSet], setnames

end

return GV