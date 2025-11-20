--                                  sensID    frameID   dataID    value
-- otx push:   sportTelemetryPush( 0x0D ,     0X10 ,    0x0010 , channelValue ) 


local srcCh     = nil
local sensor    = {} 																	-- SPORT sensor
local oldValue  = 9999


local sens_ID   = 0x0D
local app_ID    = 0x0010

local rxId      = 0               -- rx number
local write_ID  = 0x0031          -- writeID


local timeNext = os.clock()
local timeUntil = os.clock() +0.2

sensor = sport.getSensor({appIdStart=0x009, appIdEnd=0x0010})
-- sensor = sport.getSensor({appIdStart=0x0420, appIdEnd=0x0430})
 --sensor = sport.getSensor({appIdStart=0x0100, appIdEnd=0x0120}) -- vario

local function sportTelemetryPop()
  local frame = sensor:popFrame()
  if frame == nil then
    return nil, nil, nil, nil
  end
  return frame:physId(), frame:primId(), frame:appId(), frame:value()
end

local function taskName()
    return "request sensors"
  end
   
  local function taskInit()
   -- print("Task Init ...")





  end
   
  local function taskWakeup()
    local timeNow = os.clock()

    if timeNow > timeNext then
     
      local a,b,c,d = sportTelemetryPop()
      print(os.clock(),"request",a,b,c,d )
      if timeNow > timeUntil then
        timeNext = timeNow + 1.2
        timeUntil = timeNext + 0.4
      end
    end
    
  end
   
  local function taskEvent(event)
 --   print("Task Event", event)
  end  
   
  local function init()
    system.registerTask({key="oxsSet2", name=taskName, init=taskInit, wakeup=taskWakeup, event=taskEvent})
  end
   
  return {init=init}