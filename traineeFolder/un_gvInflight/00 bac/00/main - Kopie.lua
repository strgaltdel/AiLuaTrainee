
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


--  gvar
--  suite edition
--  Jun 2023
--  Rev 1.12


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

local DEBUG1 <const> = false                -- itmHandle infos
local DEBUG2 <const> = false                 -- potValue infos

-- *******************************************************
--   these constants can be customized by user preferences
-- *******************************************************

local SIM_TRIM					= true							-- simulate Trims by switches (used in sim on PC; trim= SJ/SI)

local GVAR_SET <const>			= 1								-- GVAR dataset
local appConfigured             = false                         -- run config on 1st wakeup call

-- *******************************************************
--            declare "global" widget variables once 
-- *******************************************************

local THME <const>				= 1			-- config: 1=dark, 2=bright
local POTx <const>  			= 3			-- config: 3=slider left; look into lookupPot
local PotSrc					= nil
local SELECTOR <const> 			= 5			-- config: T6;  look into lookupSel
local RESETsw					= system.getSource({name="SB", category = CATEGORY_SWITCH})	
local MODE_SW <const>           = system.getSource({name="SB", category = CATEGORY_SWITCH})
-- local RESETsw					= system.getSource({name="SA", category = CATEGORY_SWITCH_POSITION})

local langVar                   ="de"

local libPath <const>  			= "/scripts/libUNow/"
local widgetPath <const>  		= "/scripts/libUNow/widgets/"
local localPath <const>  		= "/scripts/libUNow/widgets/gvar"

local IMGPATH <const>           = "/scripts/gvInflight/bmp/"
local AUDIOPATH <const>         = "/scripts/gvInflight/audio/"..langVar.."/"

local LABEL <const>  			= 2
local SOUNDFILE <const>  		= 3

	                                            -- some handler in "edit mode"
local IDLE <const> 				= 0				-- pot=zero, choose new item allowed			
local CHANGING <const> 			= 1             -- pot not zero, set new value
local SAVED <const> 			= 2             -- "save new value" executed, awaiting pot to be zero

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

local GV_NEW <const>            = 0                             -- mode: change gvars (handler) 
local GV_ORIGIN <const>         = 1                             -- mode: use origin gvars settings
local GV_RESET <const>          = 2                             -- mode: reset gvars to origin values

local MAXITEMS <const>	        = 7                             -- max number of GVars to be displayed at once
local ACTIVELINE <const>        = 3

local invalidateAll              = false

local frm = {}
local simGVar = {}





local vars  =  {}												-- hosts vars which (and depending function coding) may also be used in other scripts
local var 	=  {}												-- hosts data from actual selected GVar

-- GVAR catalog : 
local GVARdefinition ={
--   array item label        display text              ethos label             soundfile                                       bitmap                                   -- slider direktion;
--                                                                                                                                                                              -1=inverse

--   inputs
    elevator_inp_rate   =   {"Höhe Rate",			    "elev-up"		    , wav = AUDIOPATH.."ele_wght.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_mt.png"),       direction = -1},
    elevator_inp_xpo    =   {"Höhe Xpo",				"elev-Xpo"		    , wav = AUDIOPATH.."ele_i_xpo.wav",		    img =lcd.loadBitmap(IMGPATH .. "ail_dif.png"),     direction = 1},	
    ail_inp_rate        =   {"Quer Rate",			    "Ail AilOut wght"	, wav = AUDIOPATH.."ail_mn_wght.wav",		img =lcd.loadBitmap(IMGPATH .. "ail_dif.png"),     direction = 1},    
    ail_inp_xpo         =   {"Quer Expo",			    "Ail-Xpo"		    , wav = AUDIOPATH.."ail_i_xpo.wav",		    img =lcd.loadBitmap(IMGPATH .. "ail_dif.png"),     direction = 1},

--  input finetrim
    ail_out_diff        =   {"Diff.",			        "Ail AilOut dif"    , wav = AUDIOPATH.."ail_mn_diff.wav",		img =lcd.loadBitmap(IMGPATH .. "ail_dif.png") ,    direction = -1},
    v_diff              =   {"Diff V Ltw",				"V Diff"		    , wav = AUDIOPATH.."v_diff.wav",		    img =lcd.loadBitmap(IMGPATH .. "ail_dif.png") ,    direction = 1},	

--  elevator compensation trims
    elev_by_camber      =   {"Höhe Wölb",		    	"elev Camber"		, wav = AUDIOPATH.."ele_cmbr.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_flp.png") ,     direction = 1},	
    elev_by_motor       =   {"Höhe Motor",		    	"elev Motor"		, wav = AUDIOPATH.."ele_mot.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_mt.png") ,      direction = 1},   	
    elev_by_crow        =   {"Höhe ButFl",		        "elev Bf"		    , wav = AUDIOPATH.."ele_bf.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_cro.png") ,     direction = 1},
    elev_by_spoiler     =   {"Höhe Stör",		        "elev AirBrak"	    , wav = AUDIOPATH.."ele_bf.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_cro.png") ,     direction = 1},    	

--  aux inputs
    snap_fin_up         =   {"snap flp up",			    "Snap FlpIn up"		, wav = AUDIOPATH.."snapflap.wav",	        img =lcd.loadBitmap(IMGPATH .. "snapflap.png") ,   direction = 1},
    snap_fin_dwn        =   {"snap flp dwn",			"Snap FlpIn dwn"	, wav = AUDIOPATH.."snapflap.wav",	        img =lcd.loadBitmap(IMGPATH .. "snapflap.png") ,   direction = 1},
    snap_aout_up        =   {"snap ail up",			    "Snap AilOut up"	, wav = AUDIOPATH.."snapflap.wav",	        img =lcd.loadBitmap(IMGPATH .. "snapflap.png") ,   direction = 1},
    snap_aout_dwn       =   {"snap ail dwn",	        "Snap AilOut dwn"	, wav = AUDIOPATH.."snapflap.wav",	        img =lcd.loadBitmap(IMGPATH .. "snapflap.png") ,   direction = 1},


--  additional flap rates
    ail2_cmb_in         =   {"Flaperon innen",			"Ail FlpIn wght",    wav = AUDIOPATH.."ail_fi_wght",		    img =lcd.loadBitmap(IMGPATH .. "flp(ail).png") ,   direction = 1},
    cmb2_ail_out        =   {"Wölb Q aussen",		    "Cmb AilOut",		 wav = AUDIOPATH.."cmb_ao_wght.wav",		img =lcd.loadBitmap(IMGPATH .. "ail(flp).png") ,   direction = 1},
 
	 }




        
-- **************************************************************************************
-- *************************    simulate 1.5x gvar lua funcs     **************************
-- **************************************************************************************		




-- later on config via dedicated file:
local function gvarData(dataSet)

    local data      = {}

    -- set standard
    data[1] = {
        "ail_out_diff",
        "elevator_inp_rate",
        "elevator_inp_xpo",
        "ail_inp_rate",
        "ail_inp_xpo",
        "elev_by_motor",
        "elev_by_crow",

        }

    --  simple input settings
    data[2] = {

            "elevator_inp_rate",
            "elevator_inp_xpo",
            "ail_inp_rate",
            "ail_inp_xpo",
            "ail_out_diff",
            "v_diff",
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
    --[[ old demo:
        data[1] = {
            {"Diff.",			        "Diff"			, AUDIOPATH.."diff.wav",		img =lcd.loadBitmap(IMGPATH .. "ail_dif.png")},
            {"Höhentrm Wölb",			"Cmb 2 Ele"		, AUDIOPATH.."mot2ele.wav",		img =lcd.loadBitmap(IMGPATH .. "el_flp.png")},		
            {"Höhentrm ButFl",		    "BFl 2 Ele"		, AUDIOPATH.."bfl2ele.wav",		img =lcd.loadBitmap(IMGPATH .. "el_cro.png")},	
            {"Höhentrm Motor",			"Mot 2 Ele"		, AUDIOPATH.."mot2ele.wav",		img =lcd.loadBitmap(IMGPATH .. "el_mt.png")},
            {"Diff V Ltw",				"V Diff"		, AUDIOPATH.."vdiff.wav",		img =lcd.loadBitmap(IMGPATH .. "ail_dif.png")},		
            {"Höhentrm Stör",			"Brk 2 Ele"		, AUDIOPATH.."brk2ele.wav",		img =lcd.loadBitmap(IMGPATH .. "ail_dif.png")},    
            {"Quer Expo",			    "Ail Xpo"		, AUDIOPATH.."brk2ele.wav",		img =lcd.loadBitmap(IMGPATH .. "ail_dif.png")},
            }
    ]]


        print("return dataset",dataSet)
    return data[dataSet]
end



-- demo values as long as not method for reading VARS

simGVar = {
    ["Ail AilOut dif"]		=	03 ,
    ["elev Camber"]	        =	04 ,
    ["elev Bf"]         	=	05 ,
    ["elev-up"]	            =	06 ,
    ["elev-Xpo"]		    =	07 ,
    ["Ail AilOut wght"]	    =	08 ,
    ["Ail-Xpo"]	            =	09 ,
    ["snapflap"]	        =	01 ,
    ["Ail Xpo"]	            =	12, 
    ["Brk 2 Ele"]	        =	02 
}




    



    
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


local function getSourceVal(src)
    return src:value()
end


local function getGVar(gvar,src)
    --    print("248 :gotVar",gvar,src[gvar]:value(),src)
        return src[gvar]:value()
end


local function setGVar(gvar,gvValue,src)
  --  print("****  253 set:",gvar,gvValue,src)
    src[gvar]:value(gvValue)
    local savedVar = src[gvar]:value()
    if savedVar ~= gvValue  then                        -- GV limits reached
    --    playSignal(3000,80)
        var.itmActualVal =  savedVar                -- refresh in case limits were reache
    end
--    print(">>>> result was ",var.itmActualVal)
    return true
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
  --  print("750 start index",index)
 --   print("start setval array",array)
 --   print("array example", array[1][LABEL])
    var = {
          itmActual		    = 1,																-- actual item index
          itmLast           = 1,                                                                -- last item (needed to eval var announcement)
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
          image			    = "xx.png",															-- item corresponding image 
          PotNeutral		= true	,															-- trim pot neutral ?
          PotVal			= 0	,																-- pot value in percent
          direction         = array[index].direction
          }
       --   print("764 setVal array called, itmOldVal:",var.itmOldVal)
          print("374 set var.direction "..index.." to",var.direction)
  end


local function checkMasterMode(switch,lastmode) 
    local retValue = GV_RESET
    local swValue = switch:value()
    local doAction = false

    if  swValue < 0 then                    -- edit mode
        if lastmode == GV_ORIGIN then            
            doAction = true                 -- ensure restore of "edit" array
            print("292 enter edit detected")
        end  
        retValue = GV_NEW
    elseif swValue == 0 then                -- run with original gvars
        if lastmode == GV_NEW then            
            doAction = true                 -- ensure backup of "edit" array
            print("298 enter origin detected")
        end
        retValue = GV_ORIGIN
    else                                    -- reset to original gvars
        if lastmode ~= GV_RESET then        -- declare first "reset" run
            doAction = true                 -- ensure reset only on 1st run
            print("304 enter oReset detected")
        end
    end
    return retValue,doAction
end
    
    

    

local function initTheme(choice)

    --theme ={}
    local themeTemplate={}
    
    themeTemplate[1]= {								-- dark
    -- colors
            -- monochrome
        c_backgrAll 	= lcd.RGB(  0,   0,   0),		-- background universal
        c_backgrWid 	= lcd.RGB( 70,  70,  70),		-- background widgets
        c_backgrEDT		= lcd.RGB(120, 120, 120),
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
        c_textindOff	= lcd.RGB(170,  170, 170),
        c_textindAlarm	= lcd.RGB(210,   40,  40),
        
    -- Buttons	
        c_ButRed		= lcd.RGB(230,   0,   0),
        c_ButBluestd	= lcd.RGB( 50,  50, 200),
        c_ButBlueBright	= lcd.RGB(100, 100, 200),
        c_ButGreen		= lcd.RGB(  0, 180,   0),		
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
        c_backgrEDT		= lcd.RGB(120, 120, 120),
        c_frontAll	 	= lcd.RGB(  0,   0,   0),		
            -- color
        c_backgrTop 	= lcd.RGB(150, 230, 230),
        c_light1		= lcd.RGB(255, 100,  80),

        
    -- Text	
            -- monochrome
        c_textStd		= lcd.RGB( 0,   0,   0),
        c_textHeader	= lcd.RGB(110, 110, 110),		
        c_textInvert	= lcd.RGB(255, 255, 255),
        c_textgrey1		= lcd.RGB(130, 130, 130),
        c_textgrey1		= lcd.RGB( 90,  90,  90),
        c_textdark		= lcd.RGB(140, 140, 140),
            -- color
        c_textRed		= lcd.RGB(255,  30,  30),
        c_textGreen		= lcd.RGB(  0, 160,   0),	
        c_textAlarm		= lcd.RGB(255,  30,  30),
        -- buttontext
        c_textindOn		= lcd.RGB( 30, 100,  30),
        c_textindOff	= lcd.RGB(170, 170, 170),
        c_textindAlarm	= lcd.RGB(210,  40,  40),		
        
        
    -- Buttons	
        c_ButRed		= lcd.RGB(230,   0,   0),
        c_ButBluestd	= lcd.RGB( 50,  50, 200),
        c_ButBlueBright	= lcd.RGB(100, 100, 200),
        c_ButGreen		= lcd.RGB(  0, 180,   0),		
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
frame = {} 






															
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
                valLeft = 1024				-- sim trim left
                valRight = 0
            elseif valRight > 0 then
                valRight = 1024			-- sim trim right
                valLeft = 0
            else
                valRight = 0
                valLeft = 0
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
-- backup original values
---------------	
local function backupGVar2Org(widget,array)
    print("749 start backup, #items:",widget.gvar.numItems,#array)
  --  for i=1,widget.gvar.numItems do
    for i=1,#array do
        local gv_label = array[i][2]
        print("751 backup org",i,gv_label)
        widget.gvar.array_org[i] = getGVar(gv_label,widget.gvar.src)
    end
end


---------------
-- backup edited values
---------------	
local function backupGVar2Edit(widget)

  --  for i=1,widget.gvar.numItems do
    for i=1,#widget.gvar.array do
        local gv_label = widget.gvar.array[i][2]
        widget.gvar.array_edit[i] = getGVar(gv_label,widget.gvar.src)
        print("776 backup edited",i,gv_label, widget.gvar.array_edit[i])
    end
end

---------------
-- restore oiginal values
---------------	
local function restoreArray_org(widget,array,array_original)
    for i=1,widget.gvar.numItems do
        local gv_label = array[i][2]
        local gv_value = array_original[i]
        print("787 restore org",gv_label,gv_value,widget.gvar.src)
        setGVar(gv_label,gv_value,widget.gvar.src)
    end
    -- play wav "Potnot zero"
    return 
end

---------------
-- restore changed values
---------------	
local function restore_GVedit(widget,array,array_edit)
    for i=1,#array_edit do
        local gv_label = array[i][2]
        local gv_value = widget.gvar.array_edit[i]
        print("801 restore edited",gv_label,gv_value)
        setGVar(gv_label,gv_value,widget.gvar.src)
    end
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
local function handleSaveValue(sound)
        var.itmHandle 		= SAVED															-- reset some values
        var.itmSwTime 		= 0																-- reset "switch was triggered time"
        storeOldValue()
        playWav(sound.set)
        system.playTone(1500,400)
end 






-- ***********************************************
--   check if user triggered "save value" and flag Vars
-- ***********************************************
local function checkSaveVal(switch,selMode,sound)
    --print("905 enter checksave in mode (0=idle, 1=change, 2=saved)",var.itmHandle)
    local switchValue = 0
    
    if selMode == MODE_MOMENTARY then
        --switchValue = getSelectorVal(switch,mode)
        if getSelectorVal(switch,mode) > 0 then 
            var.itmSwValue = true
        else
            var.itmSwValue  = false
        end
    elseif selMode == MODE_TRIM then

        local valLeft,valRight = getTrim_Val(switch)
       -- print(" 923   check trims ",valLeft,valRight)
        if(valLeft + valRight) > 0 then
            var.itmSwValue  = true
        else
            var.itmSwValue  = false
        end
 --       print("828 return trim val l , r , itmhandle , CHANGING",valLeft,valRight,var.itmHandle,CHANGING)
    end	
    --print("927 checksaveval",var.itmHandle, var.itmSwValue , var.itmSwLastValue, selMode)
    if var.itmHandle == CHANGING and var.itmSwValue and not(var.itmSwLastValue) then        -- trigger on "pressed" event by momentary or trim
        -- switch was pressed >> flag "save pending"
    --    if switchValue > 0  then											                -- we are in "change" mode and user triggered save switch >> save value
            handleSaveValue(sound)
           -- var.itmSwTime = os.clock()                                                      -- start time measurement
           -- print("927 save detected, called store value")
          --  print("timestamp itm",var.itmSwTime)
    end
    var.itmSwLastValue = var.itmSwValue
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
            print("844 call setarray")
            setValArray(array,var.itmActual,src)		
            releaseTime = os.clock()
        elseif var.itmSwTime > 0 and var.itmHandle == SAVED then								-- switch released & in "saved" mode:  USER ERROR! Pot was not reset to neutral, so no action !
            print("975 mom handling Pot2zero")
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
            
    --		if var.itmSwTime == 0 then															-- start time measurement	
             var.itmSwTime = os.clock()
            --   print("1017 trm was pressed, tme set",var.itmSwTime)
    --		end

     --   elseif var.itmSwTime > 0 and var.itmHandle == IDLE then								-- trim was pressed & released & in "idle" mode (pod neutral):  so choose new item (new point)	
        elseif var.itmSwTime > 0 and not(newValue) and var.itmHandle == IDLE then		    	-- trim was pressed & released & in "idle" mode (pod neutral):  so choose new item (new point)	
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
          --  print("899 call setVal Array")
            setValArray(gvArray,var.itmActual,src)	                                                -- init new array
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
        var.itmLabel = gvArray[var.itmActual][2]	

        return releaseTime

end	
    
    
    
    
    -- GVAR: exchange pts <> gvar	
-- ***********************************************
--    select item using "momentary hold" ; short ++  long --
-- ***********************************************
local function itmSelect(widget,switch,Numitems,var,selMode)

	
         --   *******         momentaries                ****	 

    if selMode == MODE_MOMENTARY or selMode == MODE_LSW then	          
		--	print("989 run itm select mom/lsw")
            momentHandling(switch,Numitems,var,selMode,widget.gvar.src)

     
        --   *******              Trims                 ****	
    else 			                                                                           --  selMode == MODE_TRIM then
        local releaseTime =  trimHandling(switch,Numitems,var,selMode, widget.gvar.array, widget.gvar.gvSound, widget.gvar.ArmSound,widget.gvar.src)
        if releaseTime >0 then
            widget.gvar.snd.preLoadTime = releaseTime
        end
    end
    return(var.itmActual)
end
    

---------------
-- determine mode
---------------	
local function getEditHandler(sound,Pot,isNeutral)
   -- print("check edt mode: (mode,idel,save)",var.itmHandle ,IDLE,SAVED)
   -- idle=0, changing=1, saved=2
   if DEBUG1 then print("1096 eval edit mode, got status,potneutral",var.itmHandle,isNeutral) end
    if var.itmHandle == SAVED and isNeutral and var.itmLast == var.itmActual then		-- changed from saved to ready
        if DEBUG1 then print("1096 handle saved, change 2 idle", 	var.itmHandle)	end								
        playWav(sound.go)
        return IDLE
    elseif  var.itmHandle==IDLE  and not(isNeutral) then									-- change from idle to tuning
        if DEBUG1 then print("1102 change stus to changing ")	end	
        playWav(sound.tune)
        return CHANGING
    else
        if DEBUG1 then print("1106 return status",var.itmHandle)	end
        return var.itmHandle																-- no changes
    end
end	




local function checklimits(value,minimum,maximum)
    if value > maximum then
        return maximum
    elseif value < minimum then
        return minimum
    end
    
    return value

end

local function checkA(widget)
    for i=1,#widget.gvar.array do
    print("tst",widget.gvar.array[i][LABEL])
    end


end



local function upLoadGVset(widget,dataSet)	
	-- load basic definitions (labels, sound files, etc..)
    local tmparray = gvarData(dataSet)
    for i =1,#tmparray do
       -- print("1012",i)
        local itemLabel = tmparray[i]
        print("1132 sets",itemLabel)
        print("1133 gvarline",GVARdefinition[itemLabel][1])
        widget.gvar.array[i] = GVARdefinition[itemLabel]
        local GVname = widget.gvar.array[i][LABEL]
        print("1139 GV LABEL",GVname)
        widget.gvar.src[GVname]=system.getSource({name = GVname, category=CATEGORY_VARS })       -- built source // waiting for var implementation
       -- print("1014 read GVAR",GVname,widget.gvar.src[GVname]:value())
        -- local xsrc =system.getSource({name = GVname })
        -- local xsrc =system.getSource({name = "Diff", category= CATEGORY_VARS })
       --  print("1082 read GVAR",GVname,  CATEGORY_VARS  )
    end
    --	backupGVar2Org(widget.gvar.array)																	-- save original values to array "org"
    --	checkA()
    return true
end





    -- GVAR: ?? investigate
    -- load GVset
function GVar_frontendConfigure(widget,appTxt,GVset)	
    
    local pre <const> = "/scripts/libUNow/audio/de/"				-- sounds for widget
    local gvSound = {}
        gvSound.tune	    = pre .."tuning.wav"
        gvSound.set		    = pre .."set.wav"
        gvSound.go		    = pre .."go.wav"
        gvSound.reset	    = pre .."reset.wav"
        gvSound.pod2zero    = pre .."pod2zero.wav"
    
    widget.gvar.gvSound = gvSound
    print("1042 upload set")
    upLoadGVset(widget,GVAR_SET)																	    -- load GV Dataset definition

    if SIM_TRIM then                                                                                    -- in sim mode: definitive start values !
        for i =1,#widget.gvar.array do
            local GVname = widget.gvar.array[i][LABEL]
            widget.gvar.src[GVname]:value(i*10)                                                         -- set initial value
        end
    end
    print("1079 backup set")
    backupGVar2Org(widget,widget.gvar.array)																-- make a backup of values in case user screwed up the hole thing
    widget.gvar.numItems = #widget.gvar.array															-- number of items / GVars
    print("1048 call set array")
    setValArray(widget.gvar.array,1,widget.gvar.src)																			-- start with parameters / values of first GVar


    
    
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
local function defineLayout(frme)
    local layout    = {}
    local inval     = {}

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
    local area = {}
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
    lcd.color(widget.theme.c_textHeader)
    frame.drawText(50,	2,	"set GVars inFlight",	CENTERED,frme)           -- print header


    local Ystart 	= 0										            -- yStart coordinate in %	//offset
    local Y  = Ystart  +(i-1)*layout.rwHeight                           -- calc Ypos startline
    local txtCol = widget.theme.c_textgrey2                             -- std text: color  
    local yOffset = 0                                                   -- offset, lien dependent (active line is another height!)
  

    lcd.font(FONT_L)                                                       -- standard txt size
    if i > act_row then
        yOffset = MAXITEMS+1
    elseif i == act_row then
        yOffset = act_row
        gvValue = var.itmActualVal
        --print("print val , index, activeRow :", gvValue,i,act_row)

        lcd.color(widget.theme.c_backgrEDT)						            -- paint active GVar marker
        frame.drawFilledRectangle(0,Y,100,layout.rwHeight+5, layout.frmTxt)
        frame.drawBitmap(layout.bmp_x, layout.bmp_y,widget.gvar.array[gvIndex].img,layout.bmp_w,layout.bmp_h,layout.frmBmp)

        local tmp ="aus"
        if newValue then 
            tmp="ein"
        end
        lcd.drawText(5,5,tmp)
        lcd.drawNumber(50,5,var.itmSwTime)

        lcd.font(FONT_XL)										-- set "active GVar" txt attributes 
        txtCol = widget.theme.c_textStd
    end
 
    Y  =  Y +yOffset										-- absolute Y coord	
    lcd.color(txtCol)
    frame.drawText(layout.Tab2,	Y,	gvlabel,	LEFT,layout.frmTxt)
    frame.drawNumber(layout.Tab3,	Y, 	gvValue,	nil,nil,RIGHT,layout.frmTxt)

--[[  
  --  check ethos bug
  --  local xx   = round(layout.Tab2/100*layout.frmTxt.w + layout.frmTxt.x)
  lcd.font(FONT_L) 
  lcd.color(txtCol)
    local yy   = round(Y/100*layout.frmTxt.h + layout.frmTxt.y)
  --  print("546 draw num",xx,value,LEFT,RIGHT,txtCol)
    lcd.drawNumber(200,yy,i*34,0,0, RIGHT)          -- ETHOS BUG??? >> LEFT ALIGNMENT !!!
]]
end

local function printMode(modus)
    -- print mode:
    local mode="new GVs"
    if      modus == 1 then mode = "original"
    elseif  modus == 2 then mode = "RESET" end
    lcd.drawText(2,380,mode)
end
        
        
local function drawGVblock(widget,frme)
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
end
        
        
        

local function paint(widget)
    if appConfigured then
        drawGVblock(widget,frm)	
    end

    return
end
        

local function create(widget)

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
        gvar.array				= {}
        gvar.inval				= {}
									-- dataset of GV's to be changed inflight, defined in ded. config file
        gvar.array_org 			= {}									-- hosts original gv variable values (actual FM)
        gvar.array_edit			= {}									-- hosts edited/changed gv variable values (needed in "orgin mode")
        gvar.src	    		= {}	                                -- gvar sources
        gvar.gvSound             ={}                                    -- standard soundfiles like "go", "set"...
        
        local theme =	initTheme(THME)
    print("*************   theme",theme.c_textHeader)

    local dispType = evaluate_display()

    gvar.txtSize = {}
    gvar.txtSize.Xsml, gvar.txtSize.sml, gvar.txtSize.std, gvar.txtSize.big =  defineTeleSize(dispType)
    

    return {gvar=gvar , theme=theme}


end

local function appConfigure(widget)
 -- ***************************    "init"       *********************************************************
        --   appConfigured 		= GVar_frontendConfigure(widget,txt,GVset)	
        print("***********   run init on 1st wakeup  **********************")
        appConfigured 		= GVar_frontendConfigure(widget)

        frm.x, frm.y = 0,0
        frm.w,frm.h = lcd.getWindowSize()
       -- print("1437 create:",widget.gvar.txtSize.Xsml,widget.gvar.txtSize.sml,dispType,"frame w,h",frm.w,frm.h)

        if widget.gvar.Selector=="SH"  or widget.gvar.Selector=="SI" or widget.gvar.Selector=="SJ" then	--determine selector mode
            widget.gvar.selMode = MODE_MOMENTARY
        elseif widget.gvar.Selector=="T5" or widget.gvar.Selector=="T6" then
            widget.gvar.selMode = MODE_TRIM
        else
            widget.gvar.selMode = MODE_LSW
        end
       -- print("1446 SelMode 0=momtry 1=trim  2=LSW:",widget.gvar.selMode)

        if system.getLocale() =="de" then
            lan = 1
        else
            lan = 2 																	-- not supported language, so has to be "en" 
        end

        -- and now the layout:
        widget.gvar.layout, widget.gvar.inval = defineLayout(frm)
end


local function newGVvalue(OrigVal,LastVal,ActualVal, PotVal,sign, label, src)      
    if OrigVal > 25 then
        ActualVal 	= round(10*(OrigVal +   0.40*sign*PotVal* OrigVal/100))/10			        -- "transform" PotVal to new value (1 digit res), for safety reasons: 35% range as limit ;  widget.gvar.chngePntVal = value at start of tuning !
    else
        ActualVal 	= round(10*(OrigVal +   0.12*sign*PotVal	         ))/10                   -- in case original value < 25 : trim range +/-12
    end
    if ActualVal ~= LastVal then
        print("1505 store value in edit mode (last,new)",label ,LastVal, ActualVal )
        setGVar(label ,ActualVal ,src)
    --    var.itmLast    = var.itmActual						        -- save new value
    end

    return ActualVal,LastVal
end

-- mode detected: edit gvars

local function callEditGVars(widget,doAction)

    if doAction then                                                              
        restore_GVedit(widget, widget.gvar.array, widget.gvar.array_edit)                   -- restore new edited values (we were in "original gvar" mode before)
    end

    var.PotVal,var.PotNeutral = getPotVal(widget.gvar.trimPot)						        -- get value & status of Pot
   -- if var.PotNeutral then var.itmHandle = IDLE end                                                              -- ensure status in case user wants to change same GV in a 2nd turn
    if DEBUG1 then print("1494 got potneutral:",var.PotNeutral) end
    if DEBUG2 and var.PotVal ~=0 then print("1495 got potValue:",var.PotVal) end

    -- get actual "trim/tuning"-item number (here: point of curve you want to change)	
    if DEBUG1 then print("1504 call gethandler with neutral:",var.PotNeutral) end
    var.itmHandle = getEditHandler(widget.gvar.gvSound, widget.gvar.trimPot,    var.PotNeutral)		
    if DEBUG1 then print("1506 got handler (0=idle, 1=change, 2=saved",var.itmHandle) end

    var.itmActual = itmSelect(widget, widget.gvar.Selector,  widget.gvar.numItems ,var, widget.gvar.selMode,widget.gvar.src) 

    if var.itmActual ~= var.itmLast then                                                   -- new gvar was selected, so check if announcement should be made
        if os.clock() - widget.gvar.snd.preLoadTime > DELAY_Call then						-- wait some time, so "browsing" doesn't sproduce several callOuts
          --  print("1404 timing: ",os.clock(), os.clock() - widget.gvar.snd.preLoadTime,DELAY_Call )
            playWav(var.sound)
            var.itmLast = var.itmActual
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

    if var.itmHandle == CHANGING then                                                           -- new value only when in changing-mode
        var.itmActualVal,var.itmLastVal = newGVvalue(var.itmOldVal, var.itmLastVal, var.itmActualVal, var.PotVal, var.direction, var.itmLabel, widget.gvar.src)

    end
    if var.itmLast    ~= var.itmActual then
        invalidateAll = true
    end

    checkSaveVal(widget.gvar.Selector,widget.gvar.selMode,widget.gvar.gvSound)                                                      -- check if user triggered "save value" and flag Vars

  --  var.itmLast    = var.itmActual
    
end




    -- GVAR: adopt...

-- **************************************************************************************
-- *************************      main function **************************
-- **************************************************************************************


-- function setCurve(frameX,page,layout,theme,touch,evnt,subConf,appConfigured,appTxt,widget)
local function wakeup(widget)
    if not lcd.isVisible() then
       -- print("widget not on screen")
        return
    end
    -- check if widget is configured; if not do config (1st loop)
    if not(appConfigured) then	
        appConfigure(widget)
        lcd.invalidate()                                                                            -- enforce full screen refresh
    end	
    
                                                                                                    -- determine Mode  (edit new gvar values; run with original vars; rest to original vars)
    local doAction = false                                                                          -- enforce backups / restore of arrays in case mastermode changed
    widget.gvar.MasterMode, doAction = checkMasterMode(MODE_SW, widget.gvar.MasterModeLast)         -- get mode (change gvars, run with origin gvars, reset to origin gvars)

    --  in mode "edit new gvar values":
    if widget.gvar.MasterMode == GV_NEW then
        callEditGVars(widget,doAction)

    -- in mode "run original GVars"
    elseif widget.gvar.MasterMode == GV_ORIGIN then
        if doAction then                                                              
            backupGVar2Edit(widget)                                                         -- backup changed values 
            restoreArray_org(widget, widget.gvar.array, widget.gvar.array_org)              -- restore orginal values
        end
                                                                                          

--[[
    -- in mode "reset to original GVars"
    else        -- master reset
        print("1376 wkUp mode RESET	")
       if doAction then														     -- must be true to ensure one time call, so: reset
            restoreGV_all(widget, widget.gvar.array, widget.gvar.array_org)						-- execute reset
      --      playWav(widget.gvar.gvsound.reset)                                            --index fail !!
            widget.gvar.armReset = false													-- ensure one time call                                                                                   
        end
 ]]   
    end
    
    widget.gvar.MasterModeLast  = widget.gvar.MasterMode			                        -- rmember mode to detect chang		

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



local function event(widget, category, value, x, y)

	return true
end






local function init()
    system.registerWidget({key="GVst1", name="GVset", create=create, paint=paint, wakeup=wakeup, event=event})
end


return {init=init}