-- ************************************************
-- **        background announcements            **
-- **                                            **
-- **    .. anns, which are triggered by a more  **
-- **       complex logic then typical LSW's     **
-- **               can built                    **
-- ************************************************

--[[

Top Speed: 
model triggers measurement by exceeding a predifend speed, after leaving this threshold Topspeed during this "fly by" will be announced

Timer:
When certain flight times are reached, a time announcement is triggered

Altitude: 
During the passage of certain levels, acoustic signals are generated, with the number and pitch reflecting altitude as well as descent/climb status.

]]

-- class:
local ann = {}

local MINUTE = "/audio/de/male/system/minute.wav"
local MINUTES = "/audio/de/male/system/minuten.wav"
local MINUTE_SYS = "/audio/de/female/system/minute.wav"
-- ***************************
--          init metatable class "ann"
-- ***************************
setmetatable(ann, ann)
ann.__index = ann

function ann:__call(tab)
    local obj = {}
    obj.tab = tab or {}
    setmetatable(obj, ann)
    return obj
end


-- ***************************
--         topSpeed
--          init
-- ***************************
function ann:SpeedInit(speedSensor)
   -- local SpdSens = system.getSource({name = "GPS Speed", category = CATEGORY_TELEMETRY_SENSOR})
   local SpdSens = system.getSource({name = "Throttle", category = CATEGORY_ANALOG})
    local spd = {}
            spd.Max     = 0         -- max section speed
            spd.MaxTme  = 0         -- timestamp of max speed
 --           spd.Actual  = 0       -- actual speed
            spd.delay   = 5         -- time during no new Top Speed 
            spd.threshold = 150     -- only active > x km/h
            spd.sensor  = SpdSens
    return spd
end



-- ***************************
--         topSpeed
--          measure
-- ***************************
function ann:SpeedMeas(spd)
    local speed = spd.sensor:value()
    if speed > spd.threshold and speed > spd.Max then
        spd.Max     = speed
        spd.MaxTme  = os.clock()    
    end
    return spd
end

-- ***************************
--         topSpeed
--          Callout
-- ***************************
function ann:SpeedCallOut(value)
    if pcall(function() system.playNumber(value) return end) then
            -- ok
    else
            --print("class bgAnn 82: couldn't play speed value")
    end
end

-- ***************************
--         topSpeed
--     check announcement
-- ***************************
function ann:SpeedCheck(spd)
    local speed = math.floor(spd.sensor:value()+0.5)
    if spd.Max > 0 and speed < spd.threshold and (os.clock()-spd.MaxTme) > spd.delay then     -- left meas. window
        -- announcement
        print(":::::::::::::::::::::::::::::::::::::::::::::::::::   TopSpeed",spd.Max)
        ann:SpeedCallOut(spd)
        spd.Max     = 0
        spd.MaxTme  = os.clock()
    end
    return spd
end


-- ***************************
--         topSpeed
--     complete sequence
-- ***************************
function ann:Speed(spd)
    spd = ann:SpeedMeas(spd)
    spd = ann:SpeedCheck(spd)
    return spd
end



-- ***************************
--         timer
--     select tmr
-- ***************************
function ann:Timertmr(index)
    local tmr = {}
    -- trigger announcement in second

    -- fine res, app. 60 Minutes
    tmr[1] = {    180,    300,    480,  600,    780,    900,    1080,   1200,   1380, 1500, 1680,   1800,   2100,   2280,   2400,   2700,   2880,   3000,   3300,   3480,   3600,   3780,   3900,   4080,   4200  }
    -- mid res, every 5 Minutes
    tmr[2] = {    300,    600,    900,   1200,   1500,    1800,   2100,   2400,   2700,   3000,   3300,   3600,   3900,   4200   }
    -- individual
  --  tmr[3] = {     180,  360, 600,    780,    900,    1200,   1500,   1800,   2100       }
    tmr[3] = {     3, 15,  26,  40,    60,  90,  120,    1200,   1500,   1800,   2100       }
    local tmrTmp = tmr[index]
    tmrTmp.num = #tmr[index]

    return tmrTmp
end


-- ***************************
--         timer
--     select timer
-- ***************************
function ann:TimerChoice(tmr,tmrIndex)
    local timer = model.getTimer(0)
    return timer
end


-- ***************************
--         timer
--         Init
-- ***************************
function ann:TimerInit()
    local tmr = {}
    tmr.table = ann:Timertmr(1)           -- get tmr 
    tmr.timer = ann:TimerChoice(tmr,1)    -- chose timer
    tmr.num = #tmr
    tmr.lastAnn = 0                       -- last given announcement
    tmr.nextAnn = tmr.table[1]      -- next scheduled ann (first one)
    tmr.nextIndex = 1                     -- next pending ann
    return tmr
end

-- ***************************
--         timer
--         reset loop (timer was resettet)
-- ***************************
function ann:TimerRstLoop(tmr)
    tmr.lastAnn = 0                       -- last given announcement
    tmr.nextAnn = tmr.table[1]      -- next scheduled ann (first one)
    tmr.nextIndex = 1                     -- next pending ann
    return tmr
end



-- ***************************
--         timer
--        CallOut
-- ***************************
function ann:TimerCallOut(value)
    system.playNumber(value)
    if value < 2 then
    --    system.playFile(MINUTE)
	    system.playFile(MINUTE_SYS)
    else
        system.playFile(MINUTES)
    end

end

-- ***************************
--         timer
--     check announcement pending
-- ***************************
function ann:Timer(tmr)
    local tme = tmr.timer:value()
    if tmr.lastAnn > tme then 
        tmr = ann:TimerRstLoop(tmr)                             -- reset data
    else                                                        -- check for next ann
        if tme > tmr.nextAnn then                               -- ann pending
            local val = math.floor(tmr.table[tmr.nextIndex]/60+0.5)
            print(">>>>>>>>>>>>    <<<<<<<<<<<<<<<<<   !!!!!!!!!!!!!   TIMER ANN",val)
            ann:TimerCallOut(val)
            tmr.lastAnn   = tmr.table[tmr.nextIndex]
            tmr.nextIndex = tmr.nextIndex +1
            tmr.nextAnn   = tmr.table[tmr.nextIndex]

        end
    end

    return tmr
end



return ann