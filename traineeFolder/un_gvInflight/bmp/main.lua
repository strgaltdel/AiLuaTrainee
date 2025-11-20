
--- The lua script "gVar" is licensed under the 3-clause BSD license (aka "new BSD")
---
-- Copyright (c) 2023, Udo Nowakowksi
-- All rights reserved.
--
-- Redistribution and use in source and binary forms, with or without
-- modification, are permitted provided that the following conditions are met:
--	 * Redistributions of source code must retain the above copyright
--	   notice, this list of conditions and the following disclaimer.
--	 * Redistributions in binary form must reproduce the above copyright
--	   notice, this list of conditions and the following disclaimer in the
--	   documentation and/or other materials provided with the distribution.
--
-- THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
-- ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
-- WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
-- DISCLAIMED. IN NO EVENT SHALL SPEEDATA GMBH BE LIABLE FOR ANY
-- DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
-- (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
-- LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
-- ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
-- (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
-- SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.


--  inflight gvar

--  May 2024
--  Rev 0.92a

-- 06/11    some debugging on supermode change
-- 06/14    1st step: cahce GV's for all FMs  
-- 07/01    added config menue, curve plausibility checks, gvar caching in all FMs
-- 07/02    extended error handling

--[[

opentopics:

config file reset & cache switch ??
config file BF input channel ??
config file trim & item selector ??

config handler >> page selector / mode selector
ext lua frame class




]]

-- **************************************************************************************************
-- suite "event-handler range" Feb 2023
-- event handler needs. first handler-Ids for buttons (e.g. 501..503 in modelfind / 3 buttons)
--
-- app                start         end      prefix
--
-- modelfind           500          520      MFind
-- announce            520          540                   ??? under construction
-- teleEl	                                                ??? under construction
-- picture	                   not used
-- setCurve                  	not used
-- **************************************************************************************************



local SIM_TRIM					= true						-- simulate Trims by switches (used in sim on PC; trim= SJ/SI)
--local SIM_TRIM					= false						--use trims

local DARK  = true
-- local mustRunCreate = true

local DEBUG1 <const> = false                -- itmHandle infos
local DEBUG2 <const> = false                 -- potValue infos


local RUNCRV   = false          -- enforce Curve mode
local swMode = "default"

local lkUp_crv = {
    {"X1","Y1"},
    {"X2","Y2"},
    {"X3","Y3"},
    {"X4","Y4"},
    {"X5","Y5"},
    }
-- *******************************************************
--   these constants can be customized by user preferences
-- *******************************************************

local gvar_set 			= 1								-- GVAR dataset number
local appConfigured             = false                 -- run config on 1st wakeup call

-- *******************************************************
--            declare "global" widget variables once 
-- *******************************************************
local TRIMRANGE <const>			= 35        -- trimrange +/- x percent	
--local THME <const>				= 1			-- config: 1=dark, 2=bright
local POTx <const>  			= 3			-- config: 3=slider left; look into lookupPot
local PotSrc					= nil
local SELECTOR <const> 			= 5			-- config: T6;  look into lookupSel
local RESETsw					= system.getSource({name="SA", category = CATEGORY_SWITCH})	
local MODE_SW <const>           = system.getSource({name="SA", category = CATEGORY_SWITCH})
local TrimCrv_SW <const>        = system.getSource({name="SD", category = CATEGORY_SWITCH})
-- local RESETsw					= system.getSource({name="SA", category = CATEGORY_SWITCH_POSITION})

local langVar                   ="de"

local WIDGET_Path  		        = "/scripts/un_gvInflight/"

-- local AUDIOPATH <const>         = WIDGET_Path .."audio/"..langVar.."/"
local AUDIOPATH <const>         = WIDGET_Path .."audio/de/"
local IMGPATH <const>           = WIDGET_Path .."bmp/"

local libPath <const>  			= "/scripts/libUNow/"
local widgetPath <const>  		= "/scripts/libUNow/widgets/"
local localPath <const>  		= "/scripts/libUNow/widgets/gvar"


local LABEL <const>  			= 2
local SOUNDFILE <const>  		= 3

	                                            -- some handler in "edit mode"
local IDLE <const> 				= 0				-- pot=zero, choose new item allowed			
local CHANGING <const> 			= 1             -- pot not zero, set new value
local SAVED <const> 			= 2             -- "save new value" executed, awaiting pot to be zero
local lkUpITH = { "IDLE", "CHANGING", "SAVED"}

local BOLD <const> 				= 2
local BOLDX <const> 			= 3
local BOLDXX <const> 			= 5

local PLAYNUM <const> 			= false							-- announce y Value of selected point
local CRVyOffset <const> 		= 10

local nextSound 				= 0								-- timestamp to play sound 
																
local DELAY_Call                = 2                             -- latency for gv selection call
																
local LEFT <const> 				= 1								-- trim position
local RIGHT <const>				= 2								-- trim position
local NEUTRAL <const>			= 0								-- trim position
																
																
local MODE_MOMENTARY <const> 	= 0								-- pt selector "momentary"
local MODE_TRIM <const>			= 1								-- .. via "Trim"
local MODE_LSW <const>			= 2								-- .. via "LSW"
local MODE_CRV <const>			= 3								-- .. curve Pnt selection (via input value)

local lkUpMode = {"GV MOMENTARY","GV Trim", "GV LSW", "MODE CURVE"  }
    

local GV_NEW <const>            = 0                             -- mode: change gvars (handler) 
local GV_ORIGIN <const>         = 1                             -- mode: use origin gvars settings
local GV_RESET <const>          = 2                             -- mode: reset gvars to origin values



local MAXITEMS <const>	        = 7                             -- max number of GVars to be displayed at once
local MAX_CRVPTS <const>		= 6			                    -- max numbers of points in a curve
local ACTIVELINE <const>        = 3

local invalidateAll              = false


local nilEdt <const>             = 0
local GvEdt <const>              = 1
local CrvEdt <const>             = 2

local numEntries                 = 0                            -- number of GVars in dataset

local frm = {}
local simGVar = {}





local vars  =  {}												-- hosts vars which (and depending function coding) may also be used in other scripts
local var 	=  {}												-- hosts data from actual selected GVar

local cacheGvItmActual = nil                                    -- last edited GV before switching into curve mode

--local errormode = 0
local ERROR_COMPATIBLE <const> = 1
local ERROR_CrvAUDIT <const> = 2

    



    
-- **************************************************************************************
-- *************************       start with functions        **************************
-- **************************************************************************************

local function round(var)
    return math.floor(var+0.5)
end



-- a little bit "abstraction" to be more lua dialect & HW independent 
local function playSignal(frequency,duration)
    system.playTone(frequency,duration)
end

local function playWav(soundfile)
    if pcall (function() system.playFile(soundfile) end) then
       -- OK
    else
        print("240 soundfile error",soundfile)
    end
--    
end

-- check GvEdit (true) or CurveEdit (false) Mode
local function getSuperMode(switch,oldMode)
    if switch:value() == 0 then

        return GvEdt
    elseif switch:value() > 0 then
        return CrvEdt 
    else
        return nilEdt
    end
end


local function getSourceVal(src)
    return src:value()
end


local function getGVar(gvar,src)
    --  print("read var")
    local value
    if pcall(function() value =src[gvar]:value() return end ) then
        return value
    else
        return -199
    end
end


local function setGVar(gvar,gvValue,src)
    if pcall(function()  src[gvar]:value(gvValue) return end ) then
        return gvValue
    else
        return -199
    end
end



local function evaluate_display()
    -- display handler
    
        local detectSys = system.getVersion()
        local DISP_X20 <const> 		= 1
        local DISP_X18 <const> 		= 2
        local DISP_HORUS <const> 	= 3
        --print("SYSTEM",detectSys.board)
        -- void
        if detectSys.board == "X12" or detectSys.board == "X10EXPRESS" then return(DISP_HORUS) end
        if detectSys.board == "X18S" or detectSys.board == "X18" then return(DISP_X18) end
        return(DISP_X20)
        
end

local function lkUpEdtMode(mode)

    if      mode == 0 then return "editMode"
    elseif  mode == 1 then return "original Vals"
    else    return "reset"
    end
end

local function defineTeleSize(display)
        local text_Xsml, text_sml, text_std, text_big
    --print("disp:", display)
        
        if display == 3 then		-- 3=Horus
            text_Xsml	= FONT_S
            text_sml	= FONT_STD
            text_std 	= FONT_STD
            text_big	= FONT_XXL
            
        elseif display == 2 then	-- 2=X18
            text_Xsml	= FONT_S
            text_sml	= FONT_L	-- value:0
--              text_sml	= 2000	-- value:0
            text_std 	= FONT_XL
    --		text_big	= FONT_XL	-- nip
            text_big	= FONT_XXL
        else						-- X20
            text_Xsml	= FONT_S
            text_sml 	= FONT_L
            --text_sml	= 2000	-- value:0
            text_std 	= FONT_XL
            text_big	= FONT_XXL
        end
        -- print("FONT:",FONT_XS, FONT_S,FONT_STD,FONT_L,FONT_XL, FONT_XXL)
    --   print("FONT:",text_Xsml, text_sml, text_std, text_big,"DISPLAY",display)
        return text_Xsml, text_sml, text_std, text_big
end








    -- set array of actual GVar parameters
local function setValArray(array,index,src)
 --   print("start setval array",array)
 --   print("array example", array[1][LABEL])
 if array[index] == nil then
    appconfigured = false
    return    


 end

 local tmpPending = var.annPending

    var = {
          itmActual		    = index,																-- actual item index
          itmLast           = index,                                                                -- last item (needed to eval var announcement)
          itmLabel		    = array[index][LABEL]	,							            	-- actual item label
  --		itmActualshadow = nil 																-- used by trim button handling (prprocessing)
          itmSwValue		= false,																-- actual selector value
          itmSwLastValue	= false,																-- former selector value
          itmSwTime		    = 0,
          itmChngeActive	= false,
          itmActualVal      = getGVar(array[index][LABEL], src),
          itmOldVal		    = getGVar(array[index][LABEL], src),                                -- value when change mode started ("unchanged" )
          itmLastVal        = getGVar(array[index][LABEL], src),								-- value in last loop (needed to invalidate)
          itmHandle		    = IDLE	,										            	    -- start condition
          itmTrimDir		= NEUTRAL,	
          pot2ZeroPending   = true,														-- used by trim button handling (direction handler)
          sound			    = array[index].wav,															-- item corresponding sound file
        --  image			    = "xx.png",															-- item corresponding image 
          PotNeutral		= true	,															-- trim pot neutral ?
          PotVal			= 0	,																-- pot value in percent
          direction         = array[index].direction,
          annPending        = tmpPending ,
          }
       --   print("764 setVal array called, itmOldVal:",var.itmOldVal)
   --       print("426 set var.direction "..index.." to",var.direction)
          print("    >>>>  var array was set for",var.itmLabel)
          print("    >>>>  actual,old,lastVal:", var.itmActualVal, var.itmOldVal  ,var.itmLastVal)
  end


local function checkMasterMode(switch,lastmode,sound) 
    local retValue = GV_RESET
    local swValue = switch:value()
    local doAction = false
   -- print("270 switch:",swValue)
    if  swValue < 0 then                    -- edit mode
        if lastmode ~= GV_NEW then            
            doAction = true                 -- ensure restore of "edit" array
            playWav(sound.edit)
          --  swMode = "Original"
         --   print("274 >>>>>>>> enter edit detected")
        end  
       -- retValue = GV_NEW
        return GV_NEW,doAction
    elseif swValue == 0 then                -- run with original gvars
        if lastmode ~= GV_ORIGIN then            
            doAction = true                 -- ensure backup of "edit" array
            playWav(sound.original)
     --       swMode = "Edit"
      --      print("280 >>>>>>>> enter origin detected")
        end
       -- retValue = GV_ORIGIN
        return GV_ORIGIN,doAction
    else                                    -- reset to original gvars
        if lastmode ~= GV_RESET then        -- declare first "reset" run
            doAction = true                 -- ensure reset only on 1st run
            playWav(sound.reset)
     --       swMode = "Reset"
     --       print("286 >>>>>>>> enter oReset detected")
        end
    end
    return retValue,doAction
end
    
    

    

local function initTheme(choice)
	-- print("*************************    themes    **********************************    ////////////////////////////////" )
	theme ={}
	local themeTemplate={}

	themeTemplate[1]= {								-- dark
	-- colors
			-- monochrome
		c_backgrAll 	= lcd.RGB(  0,   0,   0),		-- background universal
		c_backgrWid 	= lcd.RGB( 70,  70,  70),		-- background widgets
		c_backgrEDT		= lcd.RGB(130,  130, 140),
		c_frontAll	 	= lcd.RGB(255, 255, 255),		-- frontend universal color
			-- color
		c_backgrTop 	= lcd.RGB(100,  10,  10),		-- background topbar
		c_light1		= lcd.RGB(255, 255,   0),


		
	-- Text	
			-- monochrome
		c_textStd		= lcd.RGB(255, 255, 255),
		c_textHeader	= lcd.RGB(140, 140, 140),
		c_textInvert	= lcd.RGB(0,   0,   0),
		c_textgrey1		= lcd.RGB(130, 130, 130),
		c_textgrey2		= lcd.RGB(170, 170, 170),
		c_textdark		= lcd.RGB(190, 190, 190),
		-- color
		c_textRed		= lcd.RGB(255,  30,  30),
		c_textGreen		= lcd.RGB(  0, 160,   0),	
		c_textAlarm		= lcd.RGB(255,  30,  30),
		-- buttontext
		c_textindOn		= lcd.RGB( 30,  100,  30),
	--	c_textindOn		= lcd.RGB( 230,  80,  80),
		c_textindOff	= lcd.RGB(170,  170, 170),
		c_textindAlarm	= lcd.RGB(210,   40,  40),
    --    c_backgrEDT	    = lcd.RGB(200,  200, 200),
		
	-- Buttons	
		c_ButWhite		= lcd.RGB(230, 230, 230),
		c_ButRed		= lcd.RGB(230,  10,   10),
		c_ButBluestd	= lcd.RGB( 50,  50, 200),
		c_ButBlueBright	= lcd.RGB(150, 180, 255),
		c_ButGreen		= lcd.RGB(  50, 220,   50),		
		c_ButOrange		= lcd.RGB(255, 070, 070),		
		c_ButGrey		= lcd.RGB(180, 180, 180),
	
	-- div stati	
		c_statusOKOK	= lcd.RGB( 30, 240,  30),
		c_statusOK		= lcd.RGB(  0, 100,   0),
		c_statusPrewarn	= lcd.RGB(255, 200,  40),		
		c_statusWarn	= lcd.RGB(180,  90,  90),
		c_statusAlarm	= lcd.RGB(255,  10,  10),

	-- "indicators"
		c_indOff		= lcd.RGB(100, 100, 100),
		c_indOn			= lcd.RGB( 30, 240,  30),
		c_indWarn		= lcd.RGB(255,  10,  10),
		c_indAlarm		= lcd.RGB(255,  10,  10),
		}	
	
	
	themeTemplate[2] = {									-- bright
	-- colors
			-- monochrome
		c_backgrAll 	= lcd.RGB(255, 255, 255),
		c_backgrWid 	= lcd.RGB(180, 180, 180),
		c_backgrEDT		= lcd.RGB(190, 190, 190),
		c_frontAll	 	= lcd.RGB(  0,   0,   0),		
			-- color
		c_backgrTop 	= lcd.RGB(150, 230, 230),
		c_light1		= lcd.RGB(255, 100,  80),

		
	-- Text	
			-- monochrome
		c_textStd		= lcd.RGB( 0,   0,   0),
		c_textHeader	= lcd.RGB(90, 90, 90),		
		c_textInvert	= lcd.RGB(255, 255, 255),
		c_textgrey1		= lcd.RGB(30, 30, 30),
		c_textgrey2		= lcd.RGB( 90,  90,  90),
		c_textdark		= lcd.RGB(140, 140, 140),
			-- color
		c_textRed		= lcd.RGB(215,  10,  10),
		c_textGreen		= lcd.RGB(  0, 160,   0),	
		c_textAlarm		= lcd.RGB(255,  30,  30),
		-- buttontext
		c_textindOn		= lcd.RGB( 30, 100,  30),
		c_textindOff	= lcd.RGB(170, 170, 170),
		c_textindAlarm	= lcd.RGB(210,  40,  40),		
		
		
	-- Buttons	
		c_ButWhite		= lcd.RGB(30, 30, 30),
		c_ButRed		= lcd.RGB(160,   20,  20),
		c_ButBluestd	= lcd.RGB( 50,  50, 200),
		c_ButBlueBright	= lcd.RGB(30, 30, 200),
		c_ButGreen		= lcd.RGB(  0, 140,   0),		
		c_ButOrange		= lcd.RGB(255, 100, 000),			
		c_ButGrey		= lcd.RGB(180, 180, 180),
		
	-- div stati	
		c_statusOKOK	= lcd.RGB( 30, 240,  30),
		c_statusOK		= lcd.RGB(  0, 100,   0),
		c_statusPrewarn	= lcd.RGB(255, 200,  40),		
		c_statusWarn	= lcd.RGB(180,  90,  90),
		c_statusAlarm	= lcd.RGB(255,  10,  10),

	-- "indicators"
		c_indOff		= lcd.RGB(100, 100, 100),
		c_indOn			= lcd.RGB( 30, 240,  30),
		c_indWarn		= lcd.RGB(255,  10,  10),
		c_indAlarm		= lcd.RGB(255,  10,  10),

		
		}
	
		topBackground = nil								-- reset topbar background bmp

	return (themeTemplate[choice])

end







																			-- ************************************************
																			-- ***		      lcd equivalents  			*** 
																			-- ***         for rel. addressed drawings		***
																			-- ***				within a frame/widget		***
																			-- ***  frme.x	> x Position of frame  		***
																			-- ***  frme.y  > y position of frame			***
																			-- ***  frme.w  > frame widht  					***
																			-- ***  frme.h	> frame height  				***																	
																			-- ************************************************
local frame = {} 


															
function frame.drawFilledRectangle(xRel,yRel,wRel,hRel, frme)
	local xx   = round(xRel/100*frme.w + frme.x)
	local yy   = round(yRel/100*frme.h + frme.y)
	local wid  = round(wRel/100*frme.w)
	local heig = round(hRel/100*frme.h )
	lcd.drawFilledRectangle(xx, yy, wid, heig)	
end


function frame.drawFilledCircle(xRel,yRel,radiusRel,frme)
	local xx   		= round(xRel/100*frme.w + frme.x)
	local yy   		= round(yRel/100*frme.h + frme.y)
	local radius  	= round(radiusRel/100*frme.w)

	lcd.drawFilledCircle(xx, yy, radius)	
end



function frame.drawFilledRectangleRnd(xRel,yRel,wRel,hRel, frme, rnd)
	
	local radius = round(rnd/100*frme.h)			-- radius dep. from frame height
	local xx   	= round(xRel/100*frme.w + frme.x)
	local x1   	= round(xx+radius)
	local yy   	= round(yRel/100*frme.h + frme.y)
	
	local wid  = round(wRel/100*frme.w)
	local heig = round(hRel/100*frme.h )

	lcd.drawFilledCircle((xx+radius),		(yy+radius),		radius)			-- upper left
	lcd.drawFilledCircle((xx+radius),		(yy+heig-radius),	radius)
	lcd.drawFilledCircle((xx+wid-radius),	(yy+radius),		radius)			-- upper right
	lcd.drawFilledCircle((xx+wid-radius),	(yy+heig-radius),	radius)	
	
	lcd.drawFilledRectangle(xx, 		yy+radius,			wid, 			heig-2*radius)	
	lcd.drawFilledRectangle(xx+radius,	yy, 				wid-2*radius, 	2*radius)
	lcd.drawFilledRectangle(xx+radius,	yy+heig-2*radius+1, wid-2*radius, 	2*radius)	

	return xx,yy,wid,heig
	
end



function frame.drawRectangle(xRel,yRel,wRel,hRel, frme)
	local xx   = round(xRel/100*frme.w + frme.x)
	local yy   = round(yRel/100*frme.h + frme.y)
	local wid  = round(wRel/100*frme.w)
	local heig = round(hRel/100*frme.h )
	lcd.drawRectangle(xx, yy, wid, heig)	
end

function frame.drawRectangle2(xRel,yRel,wRel,hRel, frme, thick)
	local xx   = round(xRel/100*frme.w + frme.x)
	local yy   = round(yRel/100*frme.h + frme.y)
	local wid  = round(wRel/100*frme.w)
	local heig = round(hRel/100*frme.h )
	
	for i=0,thick-1 do
		lcd.drawRectangle(xx+i, yy+i, wid-2*i, heig-2*i)
	end
end

function frame.drawLine(xRel,yRel,x2Rel,y2Rel, frme,thick)
	local xx   = xRel/100*frme.w + frme.x
	local yy   = yRel/100*frme.h + frme.y
	local x2   = x2Rel/100*frme.w + frme.x
	local y2   = y2Rel/100*frme.h + frme.y
	if thick == nil then thick = 0 end
	lcd.drawLine(xx, yy, x2, y2)
	for i= 0,thick-1 do
		local tmp =1
		if i/2 == math.floor(i/2) then tmp = -1 end
		local x1 =tmp*math.floor(i/2+0.5)
		lcd.drawLine(xx+x1, yy, x2+x1, y2)
		
	end
end



function frame.drawText(xRel,yRel,text,flags, frme)
	if flags == nil then
		flags = LEFT
	end
	
	if frme.w ~= nil then							-- supress "jump start" before widgetinit finished
		local xx   = xRel/100*frme.w + frme.x
		local yy   = yRel/100*frme.h + frme.y

        lcd.drawText(xx,yy,text,flags)	

	end
	

end



function frame.drawNumber(xRel,yRel,value,unit,decimals, flags, frme)
	if unit==nil then
		unit=0
	end
	if decimals == nil then
		decimals = 0
	end
	
	if flags == nil then
		flags = RIGHT
	end
	if frme.w ~= nil then	
		local xx   = round(xRel/100*frme.w + frme.x)
		local yy   = round(yRel/100*frme.h + frme.y)
		lcd.drawNumber(xx,yy,value,unit,decimals, RIGHT)
	end
end



function frame.drawBitmap(xRel,yRel,bitmap,wRel,hRel, frme)
	local xx   = math.floor(xRel/100*frme.w + frme.x)
	local yy   = math.floor(yRel/100*frme.h + frme.y)
	local wid  = math.floor(wRel/100*frme.w)			-- prevent calc failure in ethos
	local heig = math.floor(hRel/100*frme.h)
	lcd.drawBitmap(xx, yy, bitmap, wid, heig)
end

function frame.drawImage(xRel,yRel,bitmap,wid,hei, frme)
	local xx   = math.floor(xRel/100*frme.w + frme.x)
	local yy   = math.floor(yRel/100*frme.h + frme.y)
--	local wid  = math.floor(wRel/100*frme.w)
	--local wid  = math.floor(wRel/100*frme.w)			-- prevent calc failure in ethos
	--local heig = math.floor(hRel/100*frme.h)
	lcd.drawBitmap(xx, yy, bitmap, wid, hei)
end

function frame.drawBitmapNative(xRel,yRel,bitmap, frme)
	local xx   = math.floor(xRel/100*frme.w + frme.x)
	local yy   = math.floor(yRel/100*frme.h + frme.y)
	lcd.drawBitmap(xx, yy, bitmap)
end

function frame.drawMask(xRel,yRel,mask, frme)
	local xx   = xRel/100*frme.w + frme.x
	local yy   = hRel/100*frme.h + frme.y
	lcd.drawMask(xx, yy, mask)
end

-- check, if you can get valid points
local function checkCurvePoint(crv,index,value)
    local flag = false
    local xA,yA = crv:point(index)
    if pcall(function() xA = xA *1 end)  then                        -- this is a src,not a value, so convert 
        --OK, is number
    else  
        -- is src
        yA = yA:value()
    end  
    print("686 >>>>>>>>>>>>>>>>>>>    Ypoint0 =",yA)
    if yA == value then 
        flag = true 
    else
        print("690 >>>>>>>>>>>>>>>>>>>      !!!! error:  curve point not OK",yA)

    end

    return flag
end


-- ************************************************
-- check if  curve fullfill requirements
-- ************************************************

local function cvAudit(crv)
    local errorHandler = 0
    -- check if overall shape of curve is OK:
    local flag1 = false
    local flag2 = false
    print("674: CRVsrc",crv)
    print("674: CRVname",crv:name())
    local nP=crv:pointsCount()
    print("671 >>>>>>>>>>>>>>>>>>>   cvAudit number of curve points:",nP)

    -- (a)  1st y value must be zero
    local flag1 = checkCurvePoint(crv,0,0)

    -- (b) number of points must not exceed MAX_CRVPTS
    if nP <= MAX_CRVPTS then 
        flag2 = true
    else
        print("697 >>>>>>>>>>>>>>>>>>>      !!!! error: curve exceeds nuimbe rof points limit",nP)
    end

    -- (c)  last y value must be zero
    local flag3 = checkCurvePoint(crv,nP-1,-100)

    local resultShaping = flag1 and flag2 and flag3

    if not(resultShaping) then 
        print("707 *******************************     CRV AUDIT ERROR    ***************")
        errorHandler = ERROR_CrvAUDIT 
    end

    

    return errorHandler
end



local function notCompatible(widget)

   -- print("1463  curve not compatible")
    local w,h = lcd.getWindowSize()

    lcd.color(COLOR_BLACK)
    lcd.drawFilledRectangle(0,0,w,h)

    local yDelta = 20

    lcd.color(COLOR_RED )
    lcd.font(FONT_XXL)
    lcd.drawText(w/2, h/2-yDelta, "Curve not compatible !",CENTERED)
    lcd.drawText(w/2, h/2+yDelta, "(100% VAR defined ?)",CENTERED)

end


-- ************************************************
-- draw info in case curve is inplausible
-- ************************************************

local function drawCrvInplausible(area)
    local w,h = lcd.getWindowSize()

    lcd.color(COLOR_BLACK)
    lcd.drawFilledRectangle(0,0,w,h)

    local yDelta = 20

    lcd.color(COLOR_RED)
    lcd.font(FONT_XXL)
    lcd.drawText(w/2, h/2-yDelta,"ERROR: Curve doesn't match", CENTERED)
    lcd.drawText(w/2, h/2+yDelta," BF typical curve", CENTERED)

end


-- ************************************************
-- set curve environment in case new index was choosen
-- ************************************************

local function refreshCrvData(widget,index)
    widget.gvar.curve=  model.getCurve(index-1 )                 -- offset 1: handler <> ethos index	
    widget.gvar.curveName = widget.gvar.curve:name()
    print("710 >>>>>   refresh",widget.gvar.curveName )
    return 
end



-- ************************************************
-- "helper" for "getCurves()" to sum up existent curves
-- ************************************************
local function entryExists(entry)
    if entry ~= nil then 
       return(true) 
    else
       return(false)
    end
   
end


local function getCurveList(widget)
    local curveList = {}
    local index = 0

    for i=1,64 do												-- choice list must start using 1 !!
        curveList[i]={}
        local input =  model.getCurve(i-1)					-- try to get a curve

        if entryExists(input) then								-- successfull ?
            curveList[i][1]=input:name()
            curveList[i][2]=i										-- choice list must start using 1 !! >> in curve you will have to substract value by !
          --  print(">>>>>>>>>>>>>>>>>>>>>>>>>>>>>>        674 curve:",curveList[i][1])
        else
        --print("nil",i)
        end
    end

    return curveList

end



-- **********************  crv specific

---------------
-- define curve drawing area
---------------	
local function defCrvArea()

        local Cv = {}

        Cv.xLeft 		= 5						-- left border
        Cv.xRight 		= 95					-- right border
        Cv.xWidth 		= (Cv.xRight-Cv.xLeft)	-- centerline

        Cv.yUp			= 0						-- startline drawing area
        Cv.yDwn			= 70					-- endline
        Cv.yCntr		= (Cv.yDwn-Cv.yUp)/2	-- y centerline
        Cv.yWidth		= Cv.yDwn-Cv.yUp

        Cv.thickness = 1
        Cv.PotNeutral	= false

        Cv.scaleX 		= Cv.xWidth/100
        Cv.scaleY 		= Cv.yWidth/100
    return Cv
end

---------------
-- draw curve-point
---------------	
local function drawPoint(xA,yA,n,frameX,color)
    if n-1 == var.itmActual then
        if var.itmHandle == CHANGING then
          --  lcd.color(RED)													-- we are in edit mode
             lcd.color(color.crvPntActive)												-- we are in edit mode
        else
         --   lcd.color(ORANGE)					
            lcd.color(color.crvPntOK)		
        end
        frame.drawFilledCircle(xA,yA, 1.6,frameX )
    else
        --lcd.color(GREEN)
        lcd.color(color.crvPntStd)	
        frame.drawFilledCircle(xA,yA, 1.2,frameX )
    end


end

local function src2val(srcX,srcY)
    return srcX:value(),srcY:value()
end

---------------
-- draw curve
---------------	
	
local function drawCurve(Cv, crv, frameX,color)
    --print("783 drw crv width ",frameX.w)
	local i,xA,yA,xB,yB 
	
	-- center lines
	--lcd.color(theme.c_textdark)
    lcd.color(color.centrLines)
	frame.drawLine(Cv.xLeft, CRVyOffset + Cv.yCntr,	Cv.xRight,		CRVyOffset + Cv.yCntr,		frameX)			-- x axis
	frame.drawLine(50,		 CRVyOffset + Cv.yUp,		50,			CRVyOffset + Cv.yDwn,		frameX)			-- y axis
	
	

	local nP=crv:pointsCount()
	for i=0,nP-2 do
		xA,yA = crv:point(i)
        if pcall(function() xA = xA *1 end)  then                        -- this is a src,not a value, so convert 
            --OK, is number
        else  
            -- is src
            xA,yA = src2val(xA,yA)
        end  
		xA = 		 50	+ xA/2*Cv.scaleX							-- calc relative x Pos
		yA = Cv.yCntr	- yA/2*Cv.scaleY +CRVyOffset

		xB,yB = crv:point(i+1)
        if pcall(function() xb = xb *1 end)  then                        -- this is a src,not a value, so convert 
            --OK, is number
        else  
            -- is src
            xB,yB = src2val(xB,yB)
        end  
		xB = 		50	+ xB/2*Cv.scaleX							-- calc relative x Pos
		yB = Cv.yCntr	- yB/2*Cv.scaleY +CRVyOffset
		
		--lcd.color(theme.c_light1)
		lcd.color(color.lines)
		frame.drawLine(xA,yA,xB,yB,frameX)							-- draw line
		frame.drawLine(xA,yA+0.4,xB,yB+0.4,frameX)	

		drawPoint(xA,yA,i,frameX,color)								-- crv points

	end
	
	i=nP-1
	drawPoint(xB,yB,i+1,frameX,color)									-- edit point
		
	
end

---------------
-- draw cursor
---------------	
local function drawCursor(x,y,x2,y2, frameX, thickness,color)
	if thickness == BOLDXX then										-- draw cursor
		lcd.color(RED)
	elseif thickness == BOLDX then
		lcd.color(ORANGE)
	else
		lcd.color(WHITE	)								-- clean white / black
	end	
	frame.drawLine(x,y+CRVyOffset,x2,y2+CRVyOffset, frameX, thickness)		
end

---------------
-- dump original values
---------------	
local function dumpArrayOrg(array,labelArray)
    local flag = false
    for i= 1,20 do  -- scan flight modes
        if pcall (function() flag = (array[i] ~= nil) end) then
            if flag then
               local infoline ="FM"..tostring(i)..":     "
                for j = 1,#array[i] do
                    infoline = infoline .. tostring(array[i][j]).."   "
               end
                print("   ",infoline)
            end
   --       else
        end
    end
end




---------------
-- fill info area

-- Cv = drawing area  
-- index = active edit-point
-- gvar struct
-- theme
-- widget frame
---------------	

local function drawCrvInfo(Cv,varIndex, gvar ,frameX,color)

    local crv = gvar.curve
    crvName = gvar.curveName

    local row 	= (100-Cv.yDwn)/2+Cv.yDwn-1						-- calc y coord of y-row
    local row2 	= row +7			                        	-- row2

    --lcd.color(RED)
    lcd.color(color.crvName)
    frame.drawText(50,0,crvName,CENTERED,frameX)											-- curve name 	
--    lcd.color(theme.c_textStd)
--    lcd.color(theme.c_textgrey1	)
    lcd.color(color.text_std	)
    if varIndex ~=nil then
        local index = varIndex+1                                -- // Offset curve dependent, typical 1
    -- print("836", Cv,index, gvar ,frameX)
        
        local src_Cv_X = nil
        local src_Cv_Y = nil
        src_Cv_X, src_Cv_Y = crv:point(index)	                    -- get var sources 
        local cv_X = src_Cv_X:value()                               -- read var X
        local cv_Y = src_Cv_Y:value()                               -- read var Y

        if varIndex < 4 then                                                                        -- curve point
            frame.drawText(20, row, "Pnt ".. tostring(varIndex)	,nil,frameX)				        -- point #
            frame.drawText(50, row, "X: " .. tostring(cv_X)				,nil,frameX)				-- point X coord
            --   if var.itmHandle == CHANGING then lcd.color(ORANGE) end
            if var.itmHandle == CHANGING then lcd.color(color.crvText_edt) end
            frame.drawText(50, row2, "Y: " .. tostring(cv_Y)			,nil,frameX)				-- point Y coord
        
        else                                                                                        -- elev. trim var
            frame.drawText(20, row, "elev. Trim",nil,frameX)
            --if var.itmHandle == CHANGING then lcd.color(ORANGE) end
            if var.itmHandle == CHANGING then lcd.color(color.crvText_edt) end
            frame.drawText(50, row2, "Value: " .. tostring(var.itmActualVal)			,nil,frameX)	
        end
    else
        frame.drawText(20, row, "no editable crv point"	,nil,frameX)				-- point #
    end

end

            
---------------
-- Define config string
---------------

function conf_SetCurve()
    widgetconfLine["curve01"]="!curv1,void"						-- no special configuration
end



-- --------------------------------------
--      handle announcements which
--         should be delayed
-- --------------------------------------
local function armAnnouncent(soundfile)
    print("654 run armAnn")
    local ArmSound = {}
        ArmSound.preLoadTime	= os.clock()					-- store time when announcementwas selected
        ArmSound.wav			= soundfile						-- store wav to play
        ArmSound.checkAnn		= true							-- flag announcement imminent, so wait for some delay in main loop..
    return ArmSound
end

-- --------------------------------------
--      reset announcement (delayed)
-- --------------------------------------
local function  reset_Ann()
    local ArmSound = {}
        ArmSound.preLoadTime	=	0 							-- time when announcement was selcted 
--		ArmSound.wav			= 	""							-- which wav to play
        ArmSound.checkAnn		=  	false						-- reset flag 
    return ArmSound
end


-- --------------------------------------
--      get point selector value (via momentary / LSW)
-- --------------------------------------
local function  getSelectorVal(switch,mode)
    local newValue
    if 		mode == MODE_MOMENTARY then
        newValue  = getSwitch(switch)
    elseif	mode == MODE_TRIM then								-- needs separate function
        newValue  = getTrim(switch)
    else
        newValue  = getLSwitch(switch)
    end
    return newValue
end


-- --------------------------------------
--      get point selector value (trim)
-- --------------------------------------

local function  getTrim_Val(switch)
    --print("178 enter getTrimval",switch)
    local valLeft
    local valRight
            
    if SIM_TRIM then
            -- sim "substitude" switch SC/SB:
            local srcLeft  = system.getSource({category = CATEGORY_SWITCH, name = "SJ"})
            local srcRight = system.getSource({category = CATEGORY_SWITCH, name = "SI"})
            

            valLeft  = srcLeft:value()
            valRight = srcRight:value()
         --  print("664 in sim mode SC,SB lft/rght:", valLeft,valRight)
            if valLeft > 0   then
          --      valLeft = 1024				-- sim trim left
          --      valRight = 0
			    valLeft = 100				-- sim trim left
                valRight = -100
            elseif valRight > 0 then
                valRight = 100			-- sim trim right
                valLeft = -100
            else
                valRight = -100
                valLeft = -100
            end		
    else
            if switch == trimA then
                member1 =  8				-- trim5 left
                member2 =  9				-- trim5
            else
                member1 = 10				-- trim6 left
                member2 = 11	
            end
        
            local srcLeft  = system.getSource({category = CATEGORY_TRIM_POSITION, member = member1})
            local srcRight = system.getSource({category = CATEGORY_TRIM_POSITION, member = member2})
            
            --local valLeft  = srcLeft:value() > 0				-- in case app logic demands for boolean
            --local valRight = srcRight:value() > 0
            
            valLeft  = srcLeft:value()
            valRight = srcRight:value()
    end
		--	print("1004 ",valLeft,valRight)
    return valLeft,valRight
end

-- --------------------------------------
-- get potvalue (relative, max = 100%, considers deadzone)
-- --------------------------------------
local function getPotVal(Pot)
    local deadzone = 4									-- deadzone in percent
    local position = Pot:value()/10.24
    if DEBUG1 then print("798 check potNeutral was called",math.abs(position),deadzone,math.abs(position) < deadzone ) end
    if math.abs(position) < deadzone then 					
        return 0,true									-- within deadzone / neutral = true
    else
        position=(position/math.abs(position))*(math.abs(position)-deadzone)/((100-deadzone))*100		-- calc percent value (deadzone!)
        return position,false
    end

end



---------------
-- dump curve-points
---------------	
local function dumpGVars(array)
    for i=1, #array do
        print("GV:",array[i][1],array[i][2])
    end
end


---------------
-- list actual array
---------------	
local function list_GV(array,array_edit)
    for i=1,#array do
        local gv_label = array[i][2]
        local gv_value = array_edit[i]
        print("1040  ",gv_label,gv_value)
       -- setGVar(gv_label,gv_value,widget.gvar.src)
    end
end

---------------
-- set theme colors
---------------	
local function setColors(color,themeIndex)
    local theme =	initTheme(themeIndex)
    
      --  color.text_std     = theme.c_textgrey1
    color.text_std     = theme.c_textStd
    color.text_Hdr     = theme.c_textHeader
    color.flightMode   = theme.c_ButGreen
    color.gv_edtBackgr = theme.c_backgrEDT

    color.crvname      = theme.c_textRed
    color.crvText_edt  = theme.c_textRed
    color.crvPntStd    = theme.c_ButBlueBright
    color.crvPntActive = theme.c_ButRed  
    color.crvPntOK     = theme.c_ButGreen
    color.lines        = theme.c_ButWhite
    color.centrLines   = theme.c_textgrey1

    return color
end


---------------
-- backup original values (needed when curve mode selected, so save actual GVars)
---------------	
local function backupGVar2Org(widget, SrcArray, targetArray)
    
  --  print("-------------    store original / actual values  ----------")
  --  print("                     FM: ",widget.fModeNum,widget.fMode)
  --  print( system.getSource({category=CATEGORY_FLIGHT_VALUE, member=CURRENT_FLIGHT_MODE}):value())

    print("1094 start backup, #items:",widget.gvar.numItems,#SrcArray)  --  for i=1,widget.gvar.numItems do
    if targetArray == nil then targetArray = {} end
    for i=1,#SrcArray do
        local gv_label = SrcArray[i][2]
    --    print("1099 backup org",i,gv_label)
        targetArray[i] = getGVar(gv_label,widget.gvar.src)
    end
   -- print("1102 return backup")
    return targetArray
end


---------------
-- backup edited values (needed when run original values selected)
---------------	
local function backupGVar2Edit(widget)
    local FM = widget.fModeNum
  --  for i=1,widget.gvar.numItems do
    for i=1,#widget.gvar.array do
        local gv_label = widget.gvar.array[i][2]
        if pcall(function() print(#widget.gvar.array_edit[FM]) end) then 
        else
            widget.gvar.array_edit[FM] = {}
        end
        widget.gvar.array_edit[FM][i] = getGVar(gv_label,widget.gvar.src)
        print("776 backup edited",i,gv_label, widget.gvar.array_edit[i])
    end
end

---------------
-- restore original values
---------------	
local function restoreArray_org(widget,array,array_original)
    for i=1,widget.gvar.numItems do
        local gv_label = array[i][2]
        local gv_value = array_original[i]
        print("787 restore org",gv_label,gv_value,var.itmLabel , widget.gvar.src )
        setGVar(gv_label,gv_value,widget.gvar.src)

        if gv_label == var.itmLabel  then                                               -- active item "plausibility"
            print("set varVal "..gv_label.. "  to",gv_value)
            var.itmActualVal = gv_value
        end
    end
    
    -- play wav "Potnot zero"
    return 
end




---------------
-- check edit mode on supermode change
---------------	
local function checkEditMode(trimPot)
    var.PotVal,var.PotNeutral = getPotVal(trimPot)						        -- get value & status of Pot
    if var.PotNeutral then 
            return IDLE 
    end    

    return SAVED
end

---------------
-- restore changed values
---------------	
local function restore_GVedit(widget,array,array_edit)
    print("1105 Enter Restore GV")
    local gv_value = nil
    local empty = false
    if array_edit == nil then           -- init array (FM change ?)
        GV_empty = true
        array_edit ={}
    end
    for i=1,numEntries do
        local gv_label = array[i][2]

        if GV_empty then 
            array_edit[i] = getGVar(gv_label,widget.gvar.src)
            gv_value = array_edit[i]
        else
            local gv_label = array[i][2]
            gv_value = array_edit[i]
            -- print("1109 restore edited",gv_label,gv_value,var.itmLabel)
            setGVar(gv_label,gv_value,widget.gvar.src)
        end
    --    print("1183:", i,array[i][2],widget.gvar.src)
   --     print("1184 val:",gv_value)
        if gv_label == var.itmLabel  then                                               -- active item "plausibility"
         --   print("1113 set varVal "..gv_label.. "  to",gv_value)
            var.itmActualVal = gv_value
        end
    end
    --lcd.invalidate()
end



local function resetGV_all(widget, array, array_org, array_edit)	
    for i=1,#array_org do
        local gv_label = array[i][2]                        --get gvar label
        local gv_value = array_org[i]                       -- get gvar "original" value
        print("793 reset ",gv_label,gv_value)
        setGVar(gv_label,gv_value,widget.gvar.src)          -- set ethos gvar
        array_edit[i] = gv_value                            -- set edited values to original ones in "shadow" table
        if gv_label == var.itmLabel  then                                               -- active item "plausibility"
            var.itmActualVal = gv_value
        end
    end
    var.itmOldVal = var.itmActualVal
    var.itmLastVal = var.itmActualVal
 --   print("-- 1146 call resetAll  var.itmOldVal, var.itmLastVal, var.itmActualVal, var.PotVal, (read): ",var.itmOldVal, var.itmLastVal, var.itmActualVal, var.PotVal,getPotVal(widget.gvar.trimPot))
    
end


-- var.itmActualVal no longer needed ??
---------------
-- store original Y value as "base" for new one
---------------
local function storeOldValue()
  --  print("733 refresh base value",var.itmOldVal , var.itmActualVal)
    var.itmOldVal = var.itmActualVal							-- store old value
    print("886 set Old Val",var.itmOldVal)
end 


---------------
-- user triggered "save"
---------------
local function handleSaveValue(sound,GvMode)
        var.itmHandle 		= SAVED															-- reset some values
        var.itmSwTime 		= 0																-- reset "switch was triggered time"
        storeOldValue()
        if GvMode ~= CrvEdt then                    -- "set" not in curve edit mode
             playWav(sound.set)
        end
        system.playTone(1500,400)
        print("851: VALUE SAVED DUE TO CHANGED ITEM")
end 






-- ***********************************************
--   check if user triggered "save value" and flag Vars
--    e.g. var.itmHandle 		= SAVED	
-- ***********************************************
local function checkSaveVal(switch,runMode,selMode,sound)
  --  print("864 enter checksave in mode (0=idle, 1=change, 2=saved) // last & actual itm",var.itmHandle,var.itmLast , var.itmActual)
  --print("1166 ----------  entered in GVmode ",runMode,".. crvMode is: "..CrvEdt)
  local switchValue = 0
  if runMode == GvEdt then
        if selMode == MODE_MOMENTARY then
            if getSelectorVal(switch,mode) > 0 then 
                var.itmSwValue = true
            else
                var.itmSwValue  = false
            end
        elseif selMode == MODE_TRIM then

            local valLeft,valRight = getTrim_Val(switch)
            if(valLeft + valRight) > -10 then
                var.itmSwValue  = true
            else
                var.itmSwValue  = false
            end
    --       print("828 return trim val l , r , itmhandle , CHANGING",valLeft,valRight,var.itmHandle,CHANGING)
        end
        if var.itmHandle == CHANGING and var.itmSwValue and not(var.itmSwLastValue) then        -- trigger on "pressed" event by momentary or trim
            -- switch was pressed >> flag "save pending"
        --    if switchValue > 0  then											                -- we are in "change" mode and user triggered save switch >> save value
                handleSaveValue(sound,runMode)
            -- var.itmSwTime = os.clock()                                                      -- start time measurement
            -- print("927 save detected, called store value")
            --  print("timestamp itm",var.itmSwTime)
        end
        var.itmSwLastValue = var.itmSwValue

else                                                                -- we are in Curve Mode
        if var.itmLast ~= var.itmActual   then                              -- new point selected
         print("")
          handleSaveValue(sound, runMode)
          print("893 *************   CURVE save mode entered // handlesavevalue  itmHandle:", var.itmHandle)

       end
    end	
end
    

    
    
-- ***********************************************
--    standard routine for momentaries & LSW's
-- ***********************************************	

local function momentHandling(switch,Numitems,var,selMode,array,src)
    -- these limits are used for indizes 1..max (other variation: 0..max-1)
    local upperLimit  = Numitems
    local bottomLimit = 1
    local releaseTime = 0
        
    local newValue  = getSelectorVal(switch,selMode)

        if newValue > 0 then																	-- switch is activated
            if var.itmSwTime == 0 then															-- start time measurement	
                var.itmSwTime = os.clock()
                print("954 mom selector trigger detected, tme set",var.itmSwTime)
            end

        elseif var.itmSwTime > 0 and var.itmHandle == IDLE then									-- switch released & in "idle" mode:  so choose new item (new point)										-- switch released, value saved before >> select new item 																	-- momentary procedure
            local duration = os.clock() - var.itmSwTime
            var.itmSwTime 		= 0		
            if duration <0.8 then																-- short press >> next point
                if var.itmActual == upperLimit then
                    var.itmActual=1
                else												
                    var.itmActual= var.itmActual+1												-- increment
                end
            else																				-- long press >> prev. point
                if var.itmActual == bottomLimit then
                    var.itmActual =Numitems
                else												
                    var.itmActual = var.itmActual-1												-- decrement
                end
            end
			widget.gvar.snd = armAnnouncent(sound.pnt[var.itmActual+1])							-- "preload" call out
--			storeOldValue()																		-- remember "original" value as base point
          --  print("844 call setarray")
            setValArray(array,var.itmActual,src)		
            releaseTime = os.clock()
        elseif var.itmSwTime > 0 and var.itmHandle == SAVED then								-- switch released & in "saved" mode:  USER ERROR! Pot was not reset to neutral, so no action !
         --   print("975 mom handling Pot2zero")
            var.itmSwTime 		= 0
            playWav(sound.pod2zero)
            playSignal(2000,100)
        end	

        return releaseTime


end
    
-- ***********************************************
--    routine for Trims
-- ***********************************************	
local function trimHandling(switch,Numitems,var,selMode,gvArray,gvSound,ArmSound,src)      -- editMode= idle/edit/saved; selMode = mom vs trim
  --  print("901 enter trmhandling",gvSound,ArmSound)
		local releaseTime = 0
        local valLeft,valRight = getTrim_Val(switch)
        
        local newValue  = valLeft > 0 or valRight > 0													-- determine if trim is pressed
		--print("514 trmhandling handle 0=idle, 1=changing, 2=saved", var.itmHandle)
        
        if newValue and  var.itmSwTime == 0 and  var.itmHandle == IDLE then												-- trim is intially pressed, further investigation:
            if valLeft>0 then 
                var.itmTrimDir = LEFT															-- determine trim position left/right
            else
                var.itmTrimDir = RIGHT
            end
            system.playTone(2000,200)
    --		if var.itmSwTime == 0 then															-- start time measurement	
             var.itmSwTime = os.clock()
            --   print("1017 trm was pressed, tme set",var.itmSwTime)
    --		end

     --   elseif var.itmSwTime > 0 and var.itmHandle == IDLE then								-- trim was pressed & released & in "idle" mode (pod neutral):  so choose new item (new point)	
        elseif var.itmSwTime > 0 and not(newValue) and var.itmHandle == IDLE then		    	-- trim was pressed & released & in "idle" mode (pod neutral):  so choose new item (new point)	
            print("-------------   set annPending true")
            var.annPending = true
            --  print("1014 pressed at.., notPressed, idle ",var.itmSwTime , not(newValue), var.itmHandle == IDLE)
            var.itmSwTime 		= 0																-- reset time "counter"
            
            if var.itmTrimDir == RIGHT then														-- "right" pressed >> next point
                print("1019 RIGHT PRESSED, act item was",var.itmActual)
                if var.itmActual == Numitems then
                    var.itmActual=1
                else												
                    var.itmActual= var.itmActual+1												-- increment
                end
                print("now is",var.itmActual)
            else																				-- "LEFT" pressed >> prev. point
                print("1027 LEFT PRESSED, act item was",var.itmActual)
                if var.itmActual == 1 then
                    var.itmActual =Numitems
                else												
                    var.itmActual = var.itmActual-1												-- decrement
                end
                print("now is",var.itmActual)
            end
 --           ArmSound = armAnnouncent(gvArray[var.itmActual][3])							    -- "preload" call out
            storeOldValue()																		-- remember "original" value as base point
            var.itmTrimDir = NEUTRAL															-- reset handler
            releaseTime = os.clock()
          --  playWav(ArmSound.wav)
            print("1398 call setVal Array")
            setValArray(gvArray,var.itmActual,src)	                                                   -- init new array
            --print("901 trm released in idle mode, item# now",var.itmActual,gvArray[1][3])
            lcd.invalidate()
        elseif var.itmSwTime > 0 and var.itmHandle == SAVED and pot2ZeroPending then								-- switch released & in "saved" mode:  USER ERROR! Pot was not reset to neutral, so no action !
            print("1038 trim handling Pot2zero",var.itmSwTime ,var.itmHandle)
            var.itmSwTime 		= 0
            playWav(gvSound.pod2zero)
            playSignal(2000,100)
            var.itmTrimDir = NEUTRAL		
            var.pot2ZeroPending = false													-- reset handler
        end		
        if var.itmActual == nil or var.itmActual == 0 then var.itmActual =1 end         -- consistent values after modeChange
        var.itmLabel = gvArray[var.itmActual][2]	
        return releaseTime

end	
    

local function refresh_GV_Values()    

end
    
-- check compatibility: input "setp curve" <> compensation curve
local function checkXval(val,index,crv)
    local x,y = crv:point(index)
    if pcall(function() x = x *1 end)  then                        -- this is a src / Var,not a value, so convert 
        --OK, is number
    else  
        -- is src
        x = x:value()
    end  
    print("1512 compatibility: input <> curve-x",val, x)
    if x == val then                            -- Input value matches curve x coordinate (input matches target curve / compatibility check)
        return true
    else
        return false
    end
end
    
    -- GVAR: exchange pts <> gvar	
-- ***********************************************
--    select item using "momentary hold" ; short ++  long --
-- ***********************************************
local function itmSelect(widget,switch,Numitems,selMode)

	

    if widget.GvMode == CrvEdt and widget.crv.errorHandler == 0 then                                                          -- edit curve
        --   *******              curve point selection via input                 ****	
        local val = round(widget.gvar.curveInput:value()/1024*100)                                              -- read input (typically from an input channel for butterfly)

        if pcall(function() var.itmActual = widget.gvar.xLookUp[val] return end) then                           -- get index/item
               -- print("1539 actual item",val,var.itmActual)   
               if var.itmActual ~= nil then
                    print("1540 : val, lookupIdx, itmactual",val, widget.gvar.xLookUp[val],var.itmActual)
                    if checkXval(val,var.itmActual+1,widget.gvar.curve) then                                        -- check compatibility
                        print("1542 checkval OK")
                        if var.itmActual ~= nil and var.itmActual ~= var.itmLast then                                           -- run  change item detected, only if point was "snapped" 
                            --  print("1055 ******************  ITEM CHANGING !!  **************",var.itmLast, var.itmActual )
                
                            checkSaveVal(widget.gvar.Selector, widget.GvMode, widget.gvar.selMode, widget.gvar.gvSound)                           -- check Curve save
                            print("1440 call setval")
                            setValArray(widget.gvar.array, var.itmActual, widget.gvar.src)                                       -- init  var array
                        --    print("1062 set valarray got",lkUpITH[var.itmHandle+1])
                            var.itmHandle = SAVED
                        --    print("1064 var.handler =",lkUpITH[var.itmHandle+1],var.itmHandle)               
                        end
                    --[[ ]]
                    else
                        print("1559 >>>>>>>>>>>>>>>>>>>>>>>>       curve not compatible        <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<")
                        print("################################################################################################")
                        widget.crv.errorHandler = ERROR_COMPATIBLE
                    end
                end

        else
            print("1508 >>>>>>>>>>>>>>>>>>>>>>>>       curve not compatible        <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<")
            print("################################################################################################")
            widget.crv.errorHandler = ERROR_COMPATIBLE
        end


    elseif selMode == MODE_MOMENTARY or selMode == MODE_LSW then	         --   *******         momentaries                ****	           
		--	print("989 run itm select mom/lsw")
            momentHandling(switch,Numitems,var,selMode,widget.gvar.src)

     
        --   *******              Trims                 ****	
    elseif  selMode == MODE_TRIM then			                                                                           --  selMode == MODE_TRIM then
        local releaseTime =  trimHandling(switch,Numitems,var,selMode, widget.gvar.array, widget.gvar.gvSound, widget.gvar.ArmSound,widget.gvar.src)
        if releaseTime >0 then
            widget.gvar.snd.preLoadTime = releaseTime
        end


    end  

    
   -- print("1067 var.handler =",lkUpITH[var.itmHandle+1],var.itmHandle) 
    return var.itmActual
end
    

---------------
-- determine mode
---------------	
local function getEditHandler(sound,Pot,isNeutral,GvMode)
   -- print("check edt mode: (mode,idel,save)",var.itmHandle ,IDLE,SAVED)
   -- idle=0, changing=1, saved=2
   if DEBUG1 then print("1096 eval edit mode, got status,potneutral",var.itmHandle,isNeutral) end
    if var.itmHandle == SAVED and isNeutral and var.itmLast == var.itmActual then		-- changed from saved to ready
        if DEBUG1 then print("1096 handle saved, change 2 idle", 	var.itmHandle)	end								

             playWav(sound.go) 

        return IDLE
    elseif  var.itmHandle==IDLE  and not(isNeutral) then									-- change from idle to tuning
        if DEBUG1 then print("1102 change stus to changing ")	end	
        --playWav(sound.tune)
        return CHANGING

    elseif  var.itmHandle==CHANGING and isNeutral then
        return IDLE
    else
        if DEBUG1 then print("1106 return status",var.itmHandle)	end
        return var.itmHandle																-- no changes
    end
end	




local function checkA(widget)
    for i=1,#widget.gvar.array do
    print("tst",widget.gvar.array[i][LABEL])
    end


end

-- lookup table X Coordinate >> array index
local function setLkUp_crv(xArray)
    local table ={}
    for i=1,#xArray do
       -- table[i] ={xArray[i],i}
       table[xArray[i]] =i
        print("1082 set ",xArray[i],i)
    end
    return table
end

-- return coord. index from x-Value
local function getCrvPnt(val,array)
    return array[val][2]
end

-- dump curve infos
local function dumpCurve(array,xValarray,curve,name,src,input)
    print("  Curve name:",name)
    for i = 1,#array do
        local labelY=array[i][2]
        print("X/Y coord ",xValarray[i],getGVar(labelY,src),"", round(input:value()/1024*100))

    end

end

local function upLoadCurveSet(widget)	
    local tmpArray
    tmpArray, widget.gvar.StdCurveName, widget.gvar.curveInput = dofile(WIDGET_Path.."Curve_catalog.lua")	        -- get curve coordinates & Name
    if widget.gvar.curveName == nil then widget.gvar.curveName = widget.gvar.StdCurveName end
    widget.gvar.curve = model.getCurve(widget.gvar.curveName)                                   -- define curve object

    -- innit eror handler
    widget.crv.errorHandler = cvAudit(widget.gvar.curve)
    widget.crv.errorLast = 0

    if widget.crv.errorHandler == 0 then 
        

        widget.gvar.curveNumPoints  = widget.gvar.curve:pointsCount() -3                              -- eval number of points in curve (P1 & P2 = 0; Pend =100; so "-3")
        widget.gvar.xValarray ={}
        -- widget.gvar.curveNumPoints = crvPts
        local i=1
        for i =1,widget.gvar.curveNumPoints do                                                     -- fill gvar array
            local GV_Y = tmpArray[i][LABEL]
            widget.gvar.array[i]=tmpArray[i]
            widget.gvar.src[GV_Y]=system.getSource({name = GV_Y, category=CATEGORY_VARS })       -- built source 


            local GV_Y = lkUp_crv[i][1]
            local src_x = system.getSource({name = GV_Y, category=CATEGORY_VARS })
            widget.gvar.xValarray[i] = round(src_x:value())
        --  print("store xval ",i+2,widget.gvar.xValarray[i])
            
    --      print("1066 Cv LABEL",GVname)
            
        end

        -- last pnt = "elev Butfly"
        i = widget.gvar.curveNumPoints + 1
        local GV_eleTrim = "Elev BF"
        widget.gvar.array[i]        = {GV_eleTrim,			    GV_eleTrim, direction= -1}                                                           -- label GVar elev >> BF
        widget.gvar.src[GV_eleTrim] = system.getSource({name = GV_eleTrim, category=CATEGORY_VARS })       -- built source 
        widget.gvar.xValarray[i]    = 100                                                                  -- "simulate" Gvar at x=100 
        --print("--------------------       initial elev trim value",i,widget.gvar.xValarray[i],GV_eleTrim, widget.gvar.src[GV_eleTrim]:value() )
 
    else
        print("1636 >>>>>>>>>>>>>>>>>>>>>>>>       curve audit failed        <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<")
        print("                         error: ",widget.crv.errorHandler)
        print("################################################################################################")

    end


     return 
end


local function getSetNames(GVARdefinition)
    local GV = dofile(WIDGET_Path.."GV_sets.lua")
    local setnames = GV:getSetNames()
   -- local choices = {}

    return setnames
end

local function upLoadGVset(widget)	
	-- load basic definitions (labels, sound files, etc..)
    local dataset = widget.gvar.configSetList
    local GVARdefinition = widget.gvar.GVARdefinition
    --GVARdefinition = dofile(WIDGET_Path.."GV_catalog.lua")	
   -- print("1148 load GVARDEF",GVARdefinition["ail_out_diff"][1])

    local GV = dofile(WIDGET_Path.."GV_sets.lua")
    print("1542 load dataset",dataset,widget.gvar.configSetList)
    local tmparray, setnames = GV:getDataSet(dataset)

    widget.gvar.array 				= {}        -- clear array
    widget.gvar.setNames            = setnames
    numEntries = #tmparray
  --  local tmparray = gvarData(dataSet)
    for i =1,numEntries do
       -- print("1012",i)
        local itemLabel = tmparray[i]
  --      print("1132 sets",itemLabel)
  --      print("1133 gvarline",GVARdefinition[itemLabel][1])
        widget.gvar.array[i] = GVARdefinition[itemLabel]
  --     print("load pic",GVARdefinition[itemLabel],widget.gvar.array[i].img)
        local GVname = widget.gvar.array[i][LABEL]
  --       print("1545 UPLOAD GV LABEL",GVname)
        widget.gvar.src[GVname]=system.getSource({name = GVname, category=CATEGORY_VARS })       -- built source // waiting for var implementation

    end
    print("1560 ready uploadGVset")
    return true
end


--------------
-- load new set of vars during runtime
--------------

local function newVarSet(widget)
    local dataset = widget.gvar.configSetList
    print("292 upload new GVAR set (offset +1)",dataset)
    upLoadGVset(widget)	                                -- set 		widget.gvar.array														    -- load GV Dataset definition


    for i=1,20 do                                                       -- init array for all FM's 
        widget.gvar.array_GVorg[i] = nil
        widget.gvar.array_edit[i]  = nil
    end

    widget.gvar.numItems = #widget.gvar.array	
    setValArray(widget.gvar.array, 1, widget.gvar.src)                  -- init  var array, start with gvar item #1
    print("1582: FM",widget.fModeNum)
    widget.gvar.array_GVorg[widget.fModeNum] = backupGVar2Org(widget,  widget.gvar.array, widget.gvar.array_GVorg[widget.fModeNum] )				-- make a backup of values in case user screwed up the hole thing
 
    dumpArrayOrg(widget.gvar.array_GVorg, widget.gvar.array)
end



    -- on first call only !
function Curve_frontendConfigure(widget,appTxt,GVset)	
    upLoadCurveSet(widget,Curve_SET)																	 -- load GV Dataset definition
   -- print("1096 upload curve set")
    
    if widget.crv.errorHandler == 0 then
        --print("1099 backup curve set")
        widget.gvar.array_CurveOrg = backupGVar2Org(widget,  widget.gvar.array, widget.gvar.array_CurveOrg)															-- make a backup of values in case user screwed up the hole thing
        widget.gvar.numItems = #widget.gvar.array															-- number of items / GVars

        print("1608 call set Curve array")
        setValArray(widget.gvar.array,1,widget.gvar.src,1)												-- start with var parameters / values of first GVar

        widget.CvArea =  defCrvArea()
        widget.gvar.xLookUp = setLkUp_crv(widget.gvar.xValarray)                                        -- define lookup table for x values >> index
        print("1570 OK")
        return true
    end
    return false                -- curve error / doesnt match requirements
end

--[[
local function cacheGvArray(fMode)

    return
end


local function checkGvarArray_read(fMode, arrayOrg, arrayEdit)
    if pcall (function() print(#arrayOrg[fMode] ) end) then                 -- check if array exists
            -- it does
    else
        arrayOrg[fMode] == nil                                              -- init 
    end


    if arrayOrg[fMode] == nil then
        arrayOrg[fMode] = cacheGvArray(fMode)
        arrayEdit[fMode = arrayOrg[fMode]
    end
    return arrayOrg, arrayEdit
end
]]

    -- on first call only !
    -- load GVset
function GVar_frontendConfigure(widget,appTxt,GVset)	
    
   print("1612 upload set")
    upLoadGVset(widget,widget.gvar.configSetList)																	    -- load GV Dataset definition

   -- print("1614 backup set",#widget.gvar.array_GVorg[widget.fModeNum])
   widget.gvar.array_GVorg[widget.fModeNum] = backupGVar2Org(widget,  widget.gvar.array, widget.gvar.array_GVorg[widget.fModeNum] )				-- make a backup of values in case user screwed up the hole thing
    widget.gvar.numItems = #widget.gvar.array															-- number of items / GVars

    print("1651 call set array")
    setValArray(widget.gvar.array,1,widget.gvar.src,1)													-- start with var parameters / values of first GVar

    return true
end

local function lookupRowHeight(display)
    local height= {}
        
        height[1]		= {	[FONT_XS] = 14,		[FONT_S] = 16,		[FONT_STD] = 18, 	[FONT_L] = 20,	[FONT_XL] = 24,  	[FONT_XXL] = 28 }	-- row height X20
        height[2]		= {	[FONT_XS] = 14,		[FONT_S] = 16,		[FONT_STD] = 18, 	[FONT_L] = 18,	[FONT_XL] = 20, 	[FONT_XXL] = 24 }	-- row height X18	
        height[3]		= {	[FONT_XS] = 12,		[FONT_S] = 14,		[FONT_STD] = 16, 	[FONT_L] = 18,	[FONT_XL] = 20,  	[FONT_XXL] = 22 }	-- row height X12/X10

    return height[display]
end



-- onetime def of layout related parameter
local function defineGvLayout(frme)
    local layout    = {}                                                               -- precalced item positions  
    local inval     = {}                                                               -- precalced item invalidate positions 

    local frmTxt    = {}                                                               -- area of text GVar block 
    frmTxt.w = round(frme.w*0.4)                                                       -- width gvar presentation block
    frmTxt.h = round(frme.h*0.6)                                                       -- height gvar block

    frmTxt.x = round(frme.w*0.00)                                                      -- Textblock:left"start" tab
    frmTxt.y = round(frme.h*(0.5-0.7/2))                                               -- Textblock: y pos

    layout.frmTxt = frmTxt
    --[[
    layout.activeLine_w = round(frme.w*0.4)                                            -- width gvar presentation block
    layout.activeLine_h = round(frme.h*0.6)                                            -- height gvar block
--]]
    layout.activeLine_y = round(frme.h*(0.5-0.7/2))                                    -- y pos ..in % of frme
    layout.Tab1 = round(frme.w*0.00)                                                   -- left"start" tab ..in % of frme
    layout.Tab2 = 2                                                                    -- GV label tab ..in % of frme
    layout.Tab3 = 80                                                                   -- GV value tab ..in % of frme

    layout.rwHeight = 100/MAXITEMS                                                    -- rowheight.. 100=100%

    local frmBmp = {}
    frmBmp.x = round(frme.w*0.45)
    frmBmp.y = round(frme.h*0.1)
    frmBmp.w = round(frme.w*0.54)
    frmBmp.h = round(frme.h*0.7)

    layout.frmBmp = frmBmp
    layout.bmp_w    = 95										                        -- width of bmp in % 
    layout.bmp_h    =(layout.bmp_w*frmBmp.w)*0.66/frmBmp.h		                        -- height of images = 0.66 * width
--    local yImg	= 100-bmpHeight-2							                        -- image height = image.w * 0.66 (percent)		
    layout.bmp_y	= 50-layout.bmp_h/2		
    layout.bmp_x	=(100-layout.bmp_w)/2


    -- invalidate area:
    --  only area is active GV Value , which can be edited
    --local area = {}
    local wid_w,wid_h = lcd.getWindowSize()
    local x = round(frme.x*wid_w + ((layout.Tab3-20)*frme.w))
    local w = round(wid_w * 0.25)
    local y = round(frme.y*wid_h + (((ACTIVELINE-1)*layout.rwHeight )*frme.h))
    local h = round(wid_h*0.15)

    inval.GVvalue = {x,y,w,h}


    return layout,inval

end


-- ***************************
--     display dedicated (i) gvar & value
-- ***************************
--local function disp_GV(gvIndex,i,maxItems, fontSize,rwHeight,act_row,widget,frme)

local function disp_GV(gvIndex,i,act_row,widget,frme)

    local layout = widget.gvar.layout
    local gvlabel = widget.gvar.array[gvIndex][1]					            -- label to be displayed
    local gvValue = getGVar(widget.gvar.array[gvIndex][2],widget.gvar.src)		-- Value of GVar
   
  --  print("1276 got gvar.src value",gvlabel,gvValue)
    lcd.font(FONT_XL)
    lcd.color(widget.gvar.color.text_Hdr)
    frame.drawText(50,	2,	"set GVars inFlight",	CENTERED,frme)           -- print header


    local Ystart 	= 0										            -- yStart coordinate in %	//offset
    local Y  = Ystart  +(i-1)*layout.rwHeight                           -- calc Ypos startline
    local txtCol = widget.gvar.color.text_std                            -- std text: color  
    local yOffset = 0                                                   -- offset, lien dependent (active line is another height!)
  

    lcd.font(FONT_L)                                                       -- standard txt size
    if i > act_row then
        yOffset = MAXITEMS+1
    elseif i == act_row then
        yOffset = act_row
        gvValue = var.itmActualVal
        --print("1230 triggered actrow: Val, index, activeRow :",gvlabel,  gvValue,i,act_row)

 					            -- paint active GVar marker
        lcd.color(widget.gvar.color.gv_edtBackgr)						            -- paint active GVar marker
        frame.drawFilledRectangle(0,Y,100,layout.rwHeight+5, layout.frmTxt)
        frame.drawBitmap(layout.bmp_x, layout.bmp_y,widget.gvar.array[gvIndex].img,layout.bmp_w,layout.bmp_h,layout.frmBmp)

        local tmp ="aus"
        if newValue then 
            tmp="ein"
        end
        lcd.drawText(5,5,tmp)
        lcd.drawNumber(50,5,var.itmSwTime)

        lcd.font(FONT_XL)										-- set "active GVar" txt attributes 
        --txtCol = widget.theme.c_textStd
        txtCol = widget.gvar.color.text_std
    end
 
    Y  =  Y +yOffset										-- absolute Y coord	
    lcd.color(widget.gvar.color.text_std)
    -- lcd.color(txtCol)
    frame.drawText(layout.Tab2,	Y,	gvlabel,	LEFT,layout.frmTxt)
    frame.drawNumber(layout.Tab3,	Y, 	gvValue,	nil,nil,RIGHT,layout.frmTxt)


end

local function printMode(modus)
    -- print mode:
    local mode="new GVs"
    if      modus == 1 then mode = "original"
    elseif  modus == 2 then mode = "RESET" end
    lcd.drawText(2,380,mode)
end
        
        
local function drawGVblock(widget,frme)
    if var.itmActual == nil then var.itmActual = 1 end
    local numItems 		= math.min(widget.gvar.numItems,math.max(MAXITEMS,widget.gvar.numItems))		-- determine number of displays items
    local active_row = round(MAXITEMS/2)									-- which line should display active GV (revolver rotation)
    local delta = var.itmActual - active_row				                -- so eval delta to actual gv index
    local startRow = active_row - math.floor(widget.gvar.numItems/2)	    -- number of items dep. start line
    if startRow < 1 then startRow =1 end
    local endRow = startRow + numItems-1

    for i = startRow,endRow do                                              -- calc gvIndex; needed in case more GV's in array then to be on display
        gvIndex = i + delta
        if gvIndex < 1 then
            gvIndex = widget.gvar.numItems + gvIndex
        elseif gvIndex > widget.gvar.numItems then
            gvIndex = gvIndex - widget.gvar.numItems
        end
        disp_GV(gvIndex,i,active_row,widget,frme)            -- display GVars
  
    end

    printMode(widget.gvar.MasterMode)
  --  print("1699                                                               edt mode:",lkUpEdtMode(widget.gvar.MasterMode))
   --lcd.color(GREEN)
   lcd.color(widget.gvar.color.flightMode)
    frame.drawText(80,5,widget.fMode,nil,frme)
    frame.drawText(80,12,lkUpEdtMode(widget.gvar.MasterMode),nil,frme)
end
        
        
        

local function paint(widget)


    if appConfigured then
            if widget.GvMode == GvEdt then
                drawGVblock(widget,frm)	
            elseif widget.GvMode == CrvEdt then
                print(">> 1961 errormode",widget.crv.errorHandler)
                if widget.crv.errorHandler == ERROR_COMPATIBLE or widget.crv.errorLast == ERROR_COMPATIBLE then
                    notCompatible(widget)   
            
                elseif widget.crv.errorHandler == ERROR_CrvAUDIT  or widget.crv.errorLast == ERROR_CrvAUDIT then
                    drawCrvInplausible(widget.CvArea)
                else
                --    print("1658 print", widget.CvArea , var.itmActual ,  widget.gvar, frm)
                    drawCrvInfo(widget.CvArea, var.itmActual,    widget.gvar, frm, widget.gvar.color)
                    drawCurve  (widget.CvArea, widget.gvar.curve,             frm, widget.gvar.color)	
                end
            end
        
    end
    return
end
        
local function initCuveArray()
    local crv = {}
    crv.errorHandler   = 0     -- error handler in actual loop
    crv.errorLast   = 0     -- historical error handler

    return crv
end

local function create(widget)
print("***********************************                gvarinfl create               ***************************")
print("------------------------------------------------------------------------------------------------------------")
    local lookupPot={								-- !!! analog inputs; sequence / index MUST CORRESPOND TO FORM CHOICELIST // Config handler !!!!!  >> file suite_conf.lua
            "Pot1",								-- could be done more elegant, but so we have a tiny/easy choice List
            "Pot2",	
        --		"Pot3",	
        --		"Pot4",
            "Slider left",
            "Slider right",
            "L1",
            "L2"

            }

    local lookupSel = {							-- !!! MUST CORRESPOND TO FORM CHOICELIST  // Config handler !!!!!
            "SH",								-- keep in mind we ve three instances for ths definition: suite_conf.lua, this lookup table & itm Select function !!
            "SI",
            "SJ",
            "T5",
            "T6",
        --		"FSW 1/4",
        --		"FSW 2/5",
        --		"FSW 3/6",
            "LSW_curve"
            }


 


--	widget.gvar.actual_GV		= {1,"start"}							-- actual GV-index & GV-label
    
    local gvar = {}
        gvar.snd= {}
        gvar.snd.checkAnn 			= false						-- flag  announcement imminent
--		gvVar.snd.wav				= ""						-- which actual wav to play
        gvar.snd.preLoadTime		= 0 						-- time when point was selcted (you'll have to add a delay in case you browse through several points, so only last one should be played)
       
        gvar.ArmSound = {}                                      -- actual gvar soundfile & some addons
        
        gvar.trimPot			= system.getSource({name=lookupPot[POTx],category = CATEGORY_ANALOG})				-- trim 
        gvar.Selector			= lookupSel[SELECTOR]			        -- item selector
        gvar.SW_restore			= RESETsw					            -- restore switch
        gvar.numItems			= 0										-- number of GVars
        gvar.selmode            = nil                                   -- handler: 1=idle
        gvar.armReset 			= true									-- needed to inhibit repeatment of sounds
        gvar.selectorVal		= 0
        gvar.MasterMode         = GV_NEW                                -- actual mode (gvar: new, original, reset to original)
        gvar.MasterModeLast     = GV_NEW
        gvar.array				= {}                                    -- selected "catalog"-GV lines
        gvar.inval				= {}
									-- dataset of GV's to be changed inflight, defined in ded. config file
        gvar.array_GVorg 		= {}									-- hosts original gv  values (actual FM)
        gvar.array_CurveOrg     = {}									-- hosts original curve values (actual FM)
        gvar.array_edit			= {}									-- "shadow table", hosts edited/changed gv values (needed in "orgin mode" & curve mode)
        gvar.array_CrvEdit		= {}	    							-- "shadow table", hosts edited/changed Curve values (needed in "orgin mode" & GVedit mode)
        gvar.src	    		= {}	                                -- actual gvar table (can be original or active edited), sources
        gvar.gvSound            = {}                                    -- standard soundfiles like "go", "set"...
		gvar.varBac             = {}  									-- var backup in GVedit mode
        gvar.setNames           = {}                                    -- names of var datasets

        gvar.curve              = nil  
        gvar.StdCurveName       = nil                                   -- curve name if not set
        gvar.curveName          = nil                                   -- curve name
        gvar.configCurve        = nil                                   -- curve index from config handler
        
    local loadtheme
    if DARK then 
        loadtheme =	1
    else
        loadtheme =	2
    end



    for i=1,20 do                                                       -- init array for all FM's 
        gvar.array_GVorg[i] = nil
        gvar.array_edit[i]  = nil
    end


    local dispType = evaluate_display()

    gvar.txtSize = {}
    gvar.txtSize.Xsml, gvar.txtSize.sml, gvar.txtSize.std, gvar.txtSize.big =  defineTeleSize(dispType)
    





    gvar.configDark = true
    gvar.configSetList = 0              -- typically range 0..2 (three differents sets)
    gvar.configDark_Last = gvar.configDark
    gvar.configSetList_Last = gvar.configSetList   
    gvar.configCurve  = 1

    gvar.color = {}
    
    if gvar.configDark then
        gvar.color = setColors(gvar.color, 1)
    else
        gvar.color = setColors(gvar.color, 2)
    end

   -- print("1876 *************   -----------------    -----------------  ",gvar.configDark)

    local fMode = "default"
    local lastfMode = fMode
	gvar.GVARdefinition ={}
	gvar.GVARdefinition = dofile(WIDGET_Path.."GV_catalog.lua")

    gvar.setNames = getSetNames(gvar.GVARdefinition)
    
	appConfigured = false

    local crv = {}
    crv = initCuveArray()

    local curveList = getCurveList(widget)
       -- print("*** stage 2")
     --  GVar_frontendConfigure(widget)          -- upload arrays
   -- mustRunCreate = false

    return {gvar=gvar, fMode=fMode, fModeNum=nil, curveList = curveList, crv = crv, lastfMode=lastfMode }


end



local function configure(widget)
    --	print("-----------  build handler: run array")
    --[[
    if mustRunCreate then
        create(widget)
    end
    ]]
        local choices = {}
       -- for i =1,#widget.gvar.setNames do
       
       for i =1,3 do
            choices[i] = {widget.gvar.setNames[i],i}
            print("865 choices:",widget.gvar.setNames[i],i)
        end
        --form.clear()
        --print("867   *******  config handler:  setlist",widget.gvar.configSetList)
        --form.create()
        local line = form.addLine("Darktheme")
        form.addBooleanField(line, nil, function() return widget.gvar.configDark end, function(newValue) widget.gvar.configDark = newValue end)
        local line = form.addLine("GV Setlist")
        --  form.addChoiceField(line, nil, {{'Main set',0}, {'Minimal Set',1}, {'Wing-Flaps',2}},  function() return widget.gvar.configSetList end,     function(newValue) widget.gvar.configSetList = newValue end  )
        form.addChoiceField(line, nil, choices,  function() 
                            print("867   *******  config handler:  setlist",widget.gvar.configSetList) 
                            return  widget.gvar.configSetList 
                        end,     
    
                        function(newValue) 
                            widget.gvar.configSetList = newValue 
                            print("880 set list to",newValue)
                        end  
                        )
        
              --[[    ]]
        local line = form.addLine("curve List")
        form.addChoiceField(line, nil, widget.curveList,  function()  
                                                        return  widget.gvar.configCurve
                                                    end,     
    
                                                    function(newValue) 
                                                        widget.gvar.configCurve = newValue 
                                                        refreshCrvData(widget,newValue)
                                                        print("880 set curve to",newValue)
                                                    end  
                                                    )
      
    end
    


-- GV/Curve-mode independent config
local function configWidgetCommons(widget)
    frm.x, frm.y = 0,0
    print("size")
    frm.w,frm.h = lcd.getWindowSize()

    --local darkmode      = 1
    --local brightmode    = 2


   -- print("1437 create:",widget.gvar.txtSize.Xsml,widget.gvar.txtSize.sml,dispType,"frame w,h",frm.w,frm.h)

    if widget.gvar.Selector=="SH"  or widget.gvar.Selector=="SI" or widget.gvar.Selector=="SJ" then	--determine selector mode
        widget.gvar.selMode = MODE_MOMENTARY
    elseif widget.gvar.Selector=="T5" or widget.gvar.Selector=="T6" then
        widget.gvar.selMode = MODE_TRIM
    else
        widget.gvar.selMode = MODE_LSW
    end

   -- if widget.GvMode == CrvEdt then                                              -- enforce testing crv mode
   --     widget.gvar.selMode = MODE_CRV
   -- end
    print("declare wav")
    local pre <const> = "/scripts/libUNow/audio/de/"				-- sounds for widget
    local pre2 <const> = "/scripts/un_gvInflight/audio/de/"	 
    local gvSound = {}
        --gvSound.tune	    = pre .."tuning.wav"
        gvSound.set		    = pre2 .."set.wav"
        gvSound.go		    = pre2 .."go.wav"
        gvSound.pod2zero    = pre2 .."pod2zero.wav"
        gvSound.trim        = pre2 .."trim.wav"
        gvSound.edit        = pre2 .."edit.wav"
        gvSound.original    = pre2 .."original.wav"
        gvSound.reset       = pre2 .."reset.wav"
        gvSound.crow        = pre2 .."crow.wav"
    
    widget.gvar.gvSound = gvSound


    if system.getLocale() =="de" then
        lan = 1
    else
        lan = 2 																	-- not supported language, so has to be "en" 
    end
end


-- GV/Curve-mode independent config
local function configWidgetMode(widget)

    if widget.GvMode == GvEdt then           -- we are running in GV edit mode     
        print("********* init GV: GV mode detected      ---------------") 
        playWav(widget.gvar.gvSound.trim)
        appConfigured 		                    = GVar_frontendConfigure(widget)          -- upload arrays     
        widget.gvar.layout, widget.gvar.inval   = defineGvLayout(frm)                     -- and now the layout
    elseif widget.GvMode == CrvEdt then                                                                                  -- we are running in curveedit mode 
        print("********* init GV: Curve mode detected       -----------------") 
        playWav(widget.gvar.gvSound.crow)
        appConfigured 		                    = Curve_frontendConfigure(widget)          -- upload arrays  
    end

    widget.GvMode_last = widget.GvMode
end




 -- ***************************    "init"       *********************************************************
local function appConfigure(widget)

    --print("***********   run init on 1st wakeup  **********************")

    configWidgetCommons(widget)                 -- mode independent config

   -- print("*** stage 2")
    configWidgetMode(widget)                    -- Gv-edit / Curve-edit specific config 

end



-- ******************
-- calc new gv value
-- ******************
local function newGVvalue(OrigVal,LastVal,ActualVal, PotVal,sign, label, src)      
    if OrigVal > 25 then
        ActualVal 	= round(10*(OrigVal +   (0.01*TRIMRANGE*sign*PotVal* OrigVal/100)))/10			        -- "transform" PotVal to new value (1 digit res), for safety reasons: 35% range as limit ;  widget.gvar.chngePntVal = value at start of tuning !
    else
        ActualVal 	= round(10*(OrigVal +   0.12*sign*PotVal	         ))/10                   -- in case original value < 25 : trim range +/-12
    end
    if ActualVal ~= LastVal then
        --print("1505 store value in edit mode (pot,last,new)",label,PotVal ,LastVal, ActualVal )
        ActualVal = setGVar(label ,ActualVal ,src)
    --    var.itmLast    = var.itmActual						        -- save new value
    end

    return ActualVal,LastVal
end


local function resume_GVar(widget) 

    upLoadGVset(widget,widget.gvar.configSetList)	    
    local FM = widget.fModeNum															-- load GV Dataset definition
    restore_GVedit(widget, widget.gvar.array, widget.gvar.array_edit[FM])                           -- restore new edited values (we were in "original gvar" mode before)
    widget.gvar.numItems = #widget.gvar.array													-- number of items / GVars

    setValArray(widget.gvar.array,cacheGvItmActual,widget.gvar.src,1)			                                -- set array "var"	
    var.itmActual = cacheGvItmActual
    var.itmLast  = cacheGvItmActual

    var.itmHandle = checkEditMode(widget.gvar.trimPot)

end




-- mode detected: edit gvars

local function callEditGVars(widget,doAction,selmode)

    if doAction then                          
        local FM = widget.fModeNum	                                                
        restore_GVedit(widget, widget.gvar.array, widget.gvar.array_edit[FM])                       -- restore new edited values (we were in "original gvar" mode before)
       -- resume_GVar(widget)
    end

    var.PotVal,var.PotNeutral = getPotVal(widget.gvar.trimPot)						                 -- get value & status of Pot
   -- if var.PotNeutral then var.itmHandle = IDLE end                                                 -- ensure status in case user wants to change same GV in a 2nd turn
    if DEBUG1 then print("1494 got potneutral:",var.PotNeutral) end
    if DEBUG2 and var.PotVal ~=0 then print("1495 got potValue:",var.PotVal) end

    -- get actual "trim/tuning"-item number (here: point of curve you want to change)	
    if DEBUG1 then print("1504 call gethandler with neutral:",var.PotNeutral) end
    var.itmHandle = getEditHandler(widget.gvar.gvSound, widget.gvar.trimPot,    var.PotNeutral,widget.GvMode )		
    if DEBUG1 then print("1506 got handler (0=idle, 1=change, 2=saved",var.itmHandle) end

    --var.itmActual = itmSelect(widget, widget.gvar.Selector,  widget.gvar.numItems ,var, widget.gvar.selMode,widget.gvar.src)  !!curve
    --print("1886 itm actual, last",var.itmActual ,var.itmLast)
   -- print("1888: annPending",var.annPending)
    if var.annPending   then                                                  -- new gvar was selected, so check if announcement should be made
     --   print("******************  ITEM CHANGING !!  **************",var.itmLast, var.itmActual )
        if selMode ~= MODE_CRV then                  
          --  print("1894 timing: ",os.clock(), os.clock() - widget.gvar.snd.preLoadTime,DELAY_Call,( os.clock() - widget.gvar.snd.preLoadTime > DELAY_Call) )
            if os.clock() - widget.gvar.snd.preLoadTime > DELAY_Call then						-- wait some time, so "browsing" doesn't sproduce several callOuts
            --  print("1404 timing: ",os.clock(), os.clock() - widget.gvar.snd.preLoadTime,DELAY_Call )
                playWav(var.sound)
                var.annPending = false 
                --var.itmLast = var.itmActual
            end
        else                -- we are in curve mode, so supress change mode & wait until Pot is neutral

          -- print("1584, new selction in crvmode detected, change mode to SAVE" )
            var.itmHandle = SAVED
          --   checkSaveVal(widget.gvar.Selector,widget.gvar.selMode,widget.gvar.gvSound)  
        end

    end

   
    --[[
    if widget.gvar.snd.checkAnn then														-- announcement imminent, check if it should be triggered
        print("testann")
        if os.clock() - widget.gvar.snd.preLoadTime > DELAY_PNT then						-- wait some time, so "browsing" doesn't sound repeats
            playWav(var.sound)
            widget.gvar.snd = reset_Ann()													-- reset ann
        end	
    end
    ]]


				                -- determine working mode (handler:  idle / tuning / saved)	

    widget.gvar.armReset = true
    --print("1571 edt status actualitem, itmhandle / itmOrigVal / itmLastVal / itmactualVal  :",var.itmActual, lkUpITH[var.itmHandle+1], var.itmOldVal, var.itmLastVal, var.itmActualVal, var.itmHandle == CHANGING ,CHANGING)
    if widget.GvMode == GvEdt then 
        sign = var.direction
    else
        sign = -var.direction                       -- reverse "pot" in curve mode 
    end


    if var.itmHandle ~= SAVED then                                                           -- new value only when changing not blocked
      --  print("-- 1989 call newValue  var.itmOldVal, var.itmLastVal, var.itmActualVal, var.PotVal, (read): ",var.itmOldVal, var.itmLastVal, var.itmActualVal, var.PotVal,getPotVal(widget.gvar.trimPot))
        var.itmActualVal,var.itmLastVal = newGVvalue(var.itmOldVal, var.itmLastVal, var.itmActualVal, var.PotVal, sign, var.itmLabel, widget.gvar.src)

    end
    if var.itmLast    ~= var.itmActual then
        invalidateAll = true
    end
    checkSaveVal(widget.gvar.Selector, widget.GvMode, widget.gvar.selMode,widget.gvar.gvSound)                                                      -- check if user triggered "save value" and flag Vars

  --  var.itmLast    = var.itmActual
    
end



local function resume_Curve(widget) 
    print("2284 resume curve start")
    cacheGvItmActual = var.itmActual
    
    local FM = widget.fModeNum                                                                       -- we changed to curveEdit, so caching actual GV index needed

    widget.gvar.array_edit[FM] = backupGVar2Org(widget,  widget.gvar.array, widget.gvar.array_edit[FM])                                   -- backup edited GVs
    upLoadCurveSet(widget,Curve_SET)																	 -- load GV Dataset definition
    if widget.crv.errorHandler == 0 then
        widget.gvar.numItems = #widget.gvar.array	
        print("2135 call setval /resume curve")
        setValArray(widget.gvar.array,1,widget.gvar.src,1)				                                    -- set array "var"																   
    --   print("interim 2060")
        widget.CvArea =  defCrvArea()
    --   print("interim 2062")
        widget.gvar.xLookUp = setLkUp_crv(widget.gvar.xValarray)
        var.itmActual = 0
        var.itmLast  = 0
    --   print("pot:",widget.gvar.trimPot)
        var.itmHandle = checkEditMode(widget.gvar.trimPot)
        print("2069 Handle: ",var.itmHandle)
    else
        print("2306 !!!!!!!!!!!!!!!!!!!!!!!!                   Resume curve FALSE      !!!!!!!!!!!!!!!!")
    end
    return
end

----------------------------------------------
--   switched between GV <> curve, so re-init
-----------------------------------------------
local function callModeChange(widget)
    local cacheItmActual = var.itmActual
    print("------------------------------------------------    SUPERMODE CHANGING --------------------------",widget.GvMode_last .. ">>" .. widget.GvMode , widget.fMode )
        -- init var
        if widget.GvMode == GvEdt  then
          --  print("RUN GVAR EDIT")
            
            resume_GVar(widget)           

            playWav(widget.gvar.gvSound.trim)
        elseif widget.GvMode == CrvEdt  then
           -- print("RUN CURVE MODE")
            resume_Curve(widget)  
            playWav(widget.gvar.gvSound.crow)
        end

     --  var.itmActual = itmSelect(widget, widget.gvar.Selector,  widget.gvar.numItems , widget.gvar.selMode,widget.gvar.src) -- get actual item to edit
     --   var.itmLast = var.itmActual
        widget.GvMode_last = widget.GvMode

end


----------------------------------------------
--   GV Mode detected (not curve mode)
-----------------------------------------------
local function callGvMode(widget)

    -- determine Mode  (edit new gvar values; run with original vars; rest to original vars)
    local doAction = false                                                                          -- enforce backups / restore of arrays in case mastermode changed
    widget.gvar.MasterMode, doAction = checkMasterMode(MODE_SW, widget.gvar.MasterModeLast,widget.gvar.gvSound)         -- get mode (change gvars, run with origin gvars, reset to origin gvars)

    --  in mode "edit new gvar values":
    if widget.gvar.MasterMode == GV_NEW then
        callEditGVars(widget,doAction)

    -- in mode "run original GVars"
    elseif widget.gvar.MasterMode == GV_ORIGIN and widget.gvar.MasterMode ~= widget.gvar.MasterModeLast then
        if doAction then                                                              
            backupGVar2Edit(widget)                                                         -- backup changed values 
            restoreArray_org(widget, widget.gvar.array, widget.gvar.array_GVorg[widget.fModeNum])              -- restore orginal values
        end
                                                                                        

--[[]]
    -- in mode "reset to original GVars"
    else        -- master reset

        if doAction then														     -- must be true to ensure one time call, so: reset
           -- print(" **************    1376 wkUp mode RESET	")
            				-- execute reset
                resetGV_all(widget,widget.gvar.array, widget.gvar.array_GVorg[widget.fModeNum], widget.gvar.array_edit[widget.fModeNum])						-- execute reset
        --     
        --      playWav(widget.gvar.gvsound.reset)                                            --index fail !!
                widget.gvar.armReset = false													-- ensure one time call                                                                                   
        end

    end
    
    if widget.gvar.MasterMode ~= widget.gvar.MasterModeLast then lcd.invalidate() end
    widget.gvar.MasterModeLast  = widget.gvar.MasterMode			                        -- remember mode to detect chang		


    if var.itmLastVal ~= var.itmActualVal then					
    lcd.invalidate(widget.gvar.inval.GVvalue)
    --local w,h = lcd.getWindowSize()
    --lcd.invalidate(w*0.25,h*0.25,w/2,h/2)
    -- lcd.invalidate()
    --   print("1564 invalidate area!!",var.itmActualVal,     widget.gvar.inval.GVvalue)
        var.itmLastVal = var.itmActualVal
    elseif invalidateAll then
        lcd.invalidate()
        invalidateAll = false
    --   print("1569 invalidate ALL !!")
    end
    lcd.invalidate(5,5,120,20)               -- on demand status information // debug
                                                                                    

end

    -- GVAR: adopt...

-- **************************************************************************************
-- *************************      main function **************************
-- **************************************************************************************


-- function setCurve(frameX,page,layout,theme,touch,evnt,subConf,appConfigured,appTxt,widget)
local function wakeup(widget)

    if not lcd.isVisible() then
        -- print("widget not on screen")
        widget.GvMode_last = nilEdt
        widget.GvMode = nilEdt
        return
     end

     widget.fMode = system.getSource({category=CATEGORY_FLIGHT_VALUE, member=CURRENT_FLIGHT_MODE}):stringValue()
     widget.fModeNum = system.getSource({category=CATEGORY_FLIGHT_VALUE, member=CURRENT_FLIGHT_MODE}):value()
     widget.GvMode = getSuperMode(TrimCrv_SW)
    --print("2244 setlist (now/last):",widget.gvar.configSetList, widget.gvar.configSetList_Last)

    if widget.gvar.configSetList ~= widget.gvar.configSetList_Last then              --new GV setlist was selected
                print(" >>>>>>>>>>>>>>>>>>>>>>>>>>>>>                                       load new setlist",widget.gvar.configSetList)
                newVarSet(widget)
    end


    if widget.gvar.configDark ~= widget.gvar.configDark_Last then              --new theme was selected
        if widget.gvar.configDark then
            widget.gvar.color = setColors(widget.gvar.color, 1)
        else
            widget.gvar.color = setColors(widget.gvar.color, 2)
        end
    end

    widget.fMode = system.getSource({category=CATEGORY_FLIGHT_VALUE, member=CURRENT_FLIGHT_MODE}):stringValue()
    widget.fModeNum = system.getSource({category=CATEGORY_FLIGHT_VALUE, member=CURRENT_FLIGHT_MODE}):value()
    widget.GvMode = getSuperMode(TrimCrv_SW)

    local tmpmode

    local swval = TrimCrv_SW:value()
    if  widget.GvMode == GvEdt then 
        tmpmode = "GVAR-set EDIT"
    elseif widget.GvMode == CrvEdt then
        tmpmode = "Curve EDIT"
    else 
        tmpmode = "NO EDIT"
    end
 

    

    -- check if widget is configured; if not do config (1st loop)
    if not(appConfigured) then	
        appConfigure(widget)
        lcd.invalidate()                                                                            -- enforce full screen refresh
    end	
    
    if widget.fMode ~= widget.lastfMode then                                                    -- new flight mode
        system.playTone(1500,400)

        setValArray(widget.gvar.array, var.itmActual, widget.gvar.src)                          -- refresh actual GVar params
        if widget.gvar.array_GVorg[widget.fModeNum] == nil then                                 -- get original array on demand 
            widget.gvar.array_GVorg[widget.fModeNum] = backupGVar2Org(widget,  widget.gvar.array, widget.gvar.array_GVorg[widget.fModeNum] )	
        --    print("2272",#widget.gvar.array_GVorg[widget.fModeNum],#widget.gvar.array_GVorg)
        end
       -- print("2274",#widget.gvar.array_GVorg[widget.fModeNum],#widget.gvar.array_GVorg)

        var.itmHandle = SAVED            -- we have to ensure neutral pod trim posi !
        dumpArrayOrg(widget.gvar.array_GVorg, widget.gvar.array)

    end
    
    if widget.GvMode_last ~= widget.GvMode  then         -- mode change detected   
        callModeChange(widget)
       -- print("2152 pre",var.itmActual, var.itmLast, var.itmActualVal )       
    end
    var.itmActual = itmSelect(widget, widget.gvar.Selector,  widget.gvar.numItems , widget.gvar.selMode,widget.gvar.src) -- get actual item to edit





    -- we are running in gvMode
    if widget.GvMode == GvEdt then
        callGvMode(widget)
    -- here we have curve edit mode 
    elseif widget.GvMode == CrvEdt then                                        

       -- dumpCurve(widget.gvar.array, widget.gvar.xValarray, widget.gvar.curve, widget.gvar.curveName, widget.gvar.src, widget.gvar.curveInput)
        if var.itmActual ~= nil then            -- run  only if point was "snapped"
           callEditGVars(widget,doAction)
           var.itmLastVal = var.itmActualVal
        end  
    end
    widget.lastfMode = widget.fMode         --flight mode
    widget.GvMode_last = widget.GvMode      -- curve / GVedit

    widget.gvar.configDark_Last = widget.gvar.configDark
    widget.gvar.configSetList_Last = widget.gvar.configSetList  

    if widget.crv.errorHandler > 0 then                     -- cache error handler
        widget.crv.errorLast = widget.crv.errorHandler
    end

    lcd.invalidate()
end

----------------------------
-- read widget config 
-- item#1   color theme
-- item#2   var setlist
-- item#3   curve number
----------------------------
local function read(widget)
    -- #1
    widget.gvar.configDark      = storage.read("theme")
    if widget.gvar.configDark == nil then 
        widget.gvar.configDark = true 
        storage.write("theme",      widget.gvar.configDark )
    end

    -- #2
    widget.gvar.configSetList   = storage.read("setlistIdx")
    if widget.gvar.configSetList == nil  then 
        widget.gvar.configSetList = 1
        storage.write("setlistIdx", widget.gvar.configSetList )
    end

    -- #3
    widget.gvar.configCurve   = storage.read("curveNum")
    if widget.gvar.configCurve == nil  then 
        widget.gvar.configCurve = 1
        storage.write("curveNum", widget.gvar.configCurve)
    end


    -- aftermath
    print("2529 ***************************************    read data fnishes     -----------------------")
    refreshCrvData(widget,widget.gvar.configCurve)      -- refresh curve data



end



local function write(widget)
    storage.write("theme",      widget.gvar.configDark )
    storage.write("setlistIdx", widget.gvar.configSetList )
    storage.write("curveNum", widget.gvar.configCurve)
end


local function event(widget, category, value, x, y)

	return true
end






local function init()
   -- system.registerWidget({key="GVst1", name="GVinflight", create=create, paint=paint, wakeup=wakeup, event=event})
    system.registerWidget({key="GVst1", name="GVinflight", create=create, paint=paint, wakeup=wakeup, configure=configure, title=false, read = read, write = write} )
--system.registerWidget({key="GVst1", name="GVinflight", create=create, paint=paint, wakeup=wakeup, configure=configure, title=false} )

end


return {init=init}