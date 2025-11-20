
--- The lua script "setCurve" is licensed under the 3-clause BSD license (aka "new BSD")
---
-- Copyright (c) 2022, Udo Nowakowksi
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


--  setCurve
--  suite edition
--  Feb 2023
--  Rev 1.1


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

local debugSelector <const>		= true
local debugMode <const>		= true

-- these constants can be customized by user preferences
local SIM_TRIM					= false							-- simulate Trims by switches (used in sim on PC)

local DELAY_PNT <const>			= 0.8							-- delay ouf point announcement after new one was selected (prevent "announcement stakkato" in case you browse through several points)
 
local MARK_OUTER <const>		= 19							-- definition of marker range (optical / audio "feedback") >>  percent values	
local MARK_INNER <const>		= 14
local MARK_HIT <const>			= 08



-- **************************************************************************************
-- *************************    unspecific Tele draw functions **************************
-- **************************************************************************************


local IDLE <const> 				= 0								-- some handler
local CHANGING <const> 			= 1
local SAVED <const> 			= 2

local BOLD <const> 				= 2
local BOLDX <const> 			= 3
local BOLDXX <const> 			= 5

local PLAYNUM <const> 			= false							-- announce y Value of selected point
local CRVyOffset <const> 		= 10

local nextSound 				= 0								-- timestamp to play sound 
																

																
local LEFT <const> 				= 1								-- trim position
local RIGHT <const>				= 2								-- trim position
local NEUTRAL <const>			= 0								-- trim position
																
																
local MODE_MOMENTARY <const> 	= 0								-- pt selector "momentary"
local MODE_TRIM <const>			= 1								-- .. via "Trim"
local MODE_LSW <const>			= 2								-- .. via "LSW"


	

	
-- *******************************************************
--            declare "global" widget variables once 
-- *******************************************************
--[[
local cvVar =  {}												-- hosts cv variables (this scipt only)
--	cvVar.curve_org 	= {}
--	cvVar.armReset 		= true									-- needed to inhibit repeatment of sounds
--	cvVar.selectorVal	= 0
	
	cvVar.snd= {}
		cvVar.snd = {}									
		cvVar.snd.checkAnn 			= false						-- flag  announcement imminent
		cvVar.snd.wav				= ""						-- which wav to play
		cvVar.snd.preLoadTime		= 0 						-- time when point was selcted (you'll have to add a delay in case you browse through several points, so only last one should be played)

		]]
local lan		


local vars  =  {}												-- hosts vars which (and depending function coding) may also be used in other scripts

local var 	=  {}


local pre <const> = "../libUNow/audio/de/"				-- sounds for widget
local sound = {}
  sound.tune	= pre .."tuning.wav"
  sound.set		= pre .."set.wav"
  sound.go		= pre .."go.wav"
  sound.reset	= pre .."reset.wav"
  sound.pod2zero= pre .."pod2zero.wav"
  sound.pnt		={
				pre.."P01.wav",
				pre.."P02.wav",
				pre.."P03.wav",				
				pre.."P04.wav",				
				pre.."P05.wav",
				pre.."P06.wav",
				pre.."P07.wav",
				pre.."P08.wav",
				pre.."P09.wav",
				pre.."P10.wav"	}

		
				
---------------
-- Define config string
---------------

function conf_SetCurve()
	widgetconfLine["curve01"]="!curv1,void"						-- no special configuration
end


---------------
-- get Trim source from key
---------------
local function lookupPot(i)
	print(",,,, got",i)
	lookupPt={								-- !!! analog input name; sequence / index MUST CORRESPOND TO FORM CHOICELIST // Config handler !!!!!  >> file suite_conf.lua
		{"Pot1",CATEGORY_ANALOG},			-- could be done more elegant, but so we have a tiny/easy choice List
		{"Pot2",CATEGORY_ANALOG},	
		{"Pot3",CATEGORY_ANALOG},	
		{"Pot4",CATEGORY_ANALOG},
		{"Slider left",CATEGORY_ANALOG},
		{"Slider right",CATEGORY_ANALOG},
		{"L1",CATEGORY_ANALOG},
		{"L2",CATEGORY_ANALOG}
		}

	return lookupPt[i]
end

---------------
-- get selector source from key
---------------
local function lookupSel(key)
	lookupSl = {							-- !!! MUST CORRESPOND TO FORM CHOICELIST  // Config handler !!!!!
		{"SH", CATEGORY_SWITCH},			-- keep in mind we ve three instances for ths definition: suite_conf.lua, this lookup table & itmSelect function !!
		{"SI", CATEGORY_SWITCH},
		{"SJ", CATEGORY_SWITCH},
		{"T5", CATEGORY_SWITCH},
		{"T6", CATEGORY_SWITCH},
--		"FSW 1/4",
--		"FSW 2/5",
--		"FSW 3/6",
		{"LSW_curve", CATEGORY_SWITCH},
		}
		return lookupSl[key]
end



---------------
-- get trim member from Trim Selection
---------------
local function getTrimMember(trim)
	local member1,member2
	if trim == "T5"then
		member1 =  8				-- trim5 left
		member2 =  9				-- trim5
	else
		member1 = 10				-- trim6 right
		member2 = 11	
	end
	return member1,member2
end

-- --------------------------------------
--      handle announcements which
--         should be delayed
-- --------------------------------------
local function armAnnouncent(soundfile)
	local ArmSound = {}
		ArmSound.preLoadTime	= getTime()						-- store time when announcementwas selected
		ArmSound.wav			= soundfile						-- store wav to play
		ArmSound.checkAnn		= true							-- flag announcement imminent, so wait for some delay in main loop..
	return ArmSound
end

-- --------------------------------------
--      reset announcement (delayed)
-- --------------------------------------
local function  resetPntAnn()
	local ArmSound = {}
		ArmSound.preLoadTime	=	0 							-- time when announcement was selcted 
		ArmSound.wav			= 	""							-- which wav to play
		ArmSound.checkAnn		=  	false						-- reset flag 
	return ArmSound
end


-- --------------------------------------
--      get point selector value (via momentary / LSW)
-- --------------------------------------
-- (obsolete ??)
local function  getSelectorVal(switch, mode, Analog)
	-- print("got mode",switch,mode)
	local newValue
	if 		mode == MODE_MOMENTARY then
	--	newValue  = getSwitch(switch)
		newValue = Analog.ptSelector.val
--	elseif	mode == MODE_TRIM then								-- needs separate function
--		newValue  = getTrim(switch)
	else														-- logical switch(has to be redesigned)
		newValue  = getLSwitch(switch)
	end
	--print("switchValue ",newvalue)
	return newValue
end


-- --------------------------------------
--      get point selector value (trim)
-- --------------------------------------

local function  getTrim_Val(switch,Analog)
	--print("178 enter getTrimval",switch)
	local valLeft
	local valRight
	local member1, member2
	
	if SIM_TRIM then
			-- sim "substitude" switch SC/SB:
			local srcLeft  = system.getSource({category = CATEGORY_SWITCH, name = "SC"})
			local srcRight = system.getSource({category = CATEGORY_SWITCH, name = "SB"})
			

			valLeft  = srcLeft:value()
			valRight = srcRight:value()
		
			if valLeft ~= 0 then
				valLeft = 1024				-- sim trim left
				valRight = 0
			elseif valRight ~= 0 then
				valRight = 1024			-- sim trim right
				valLeft = 0
			end		
	else
		--[[]]
			if switch == trimA then
				member1 =  8				-- trim5 left
				member2 =  9				-- trim5
			else
				member1 = 10				-- trim6 left
				member2 = 11	
			end
						member1 = 10				-- trim6 left
				member2 = 11	
			local srcLeft  = system.getSource({category = CATEGORY_TRIM_POSITION, member = member1})
			local srcRight = system.getSource({category = CATEGORY_TRIM_POSITION, member = member2})
				
			valLeft  = srcLeft:value()
			valRight = srcRight:value()
			--valLeft  = Analog.trimL.val
			--valRight = Analog.trimR.val
	end
	-- print("230 return trim val",valLeft,valRight)
	return valLeft,valRight
end

-- --------------------------------------
-- get potvalue (relative, max = 100%, considers deadzone)
-- --------------------------------------
local function getPotVal(val)
	local deadzone = 4									-- deadzone in percent
	local position = -val/10.24
--	local position = 0

	--[[
	if Pot == "Slider left" or Pot == "Slider right" then
		-- print("241 slider detect")
		local src  = system.getSource({category=CATEGORY_ANALOG, member = 6})
		position = -src:value()/10.24
		val
	else
		position = -getAnalog(Pot)/10.24
	end
]]
	
--	position = getAnalog(Pot)/10.24
--	print("247 got",position)				   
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
local function dumpCRV(curve)
	local nP=curve:pointsCount()
	local x,y
	for i=0,nP-1 do
		x,y = curve:point(i)
		print("original crv Pt,x,y",i,x,y)
	end
end


---------------
-- backup original curve
---------------	
local function backupCurve(curve,curveOrg)
	curveOrg = model.getCurve("backupCRV")
	if curveOrg == nil then								-- no backup written yet, so create
		curveOrg = model.createCurve()
		curveOrg:name("backupCRV")
	end

	local typ 	= curve:type()
	local nP	= curve:pointsCount()

	curveOrg:type(typ)
	curveOrg:pointsCount(nP)	
	for i=0,nP-1 do
		x,y = curve:point(i)
		curveOrg:point(i,x,y)
	end
end


---------------
-- restore oiginal curve
---------------	
local function restoreCurve(actual,old)

	local typ 	= old:type()
	local nP	= old:pointsCount()

	actual:type(typ)
	actual:pointsCount(nP)	
	for i=0,nP-1 do
		x,y = old:point(i)
		actual:point(i,x,y)
	end
	-- play wav "Potnot zero"
	return actual
end


---------------
-- eval nearest point from cursor, not used 
---------------
local function evalNextPoint(xRef,crv)
  	local nP=crv:pointsCount()
	local delta=200			-- >100 at startCRVyOffset
	local nextPoint

	for i=0,nP-1 do
		local x,y = crv:point(i)
		local deltaTmp = math.abs(xRef-x)
		if deltaTmp < delta then 
			delta = deltaTmp
			nextPoint = i
		end
	end

	return nextPoint,delta
end

---------------
-- store original Y value as "base" for new one
---------------
local function storeOldValue(curve)
	local tmp
	local crvTmp = model.getCurve(curve)
	if crvTmp ~= nil then
		tmp,var.itmOldVal = crvTmp:point(var.itmActual)							-- store old value
	else
		print("error 405 store val, crv nil!")
	end
end 


---------------
-- user triggered "save"
---------------
local function handleSaveValue(curve)
		var.itmHandle 		= SAVED															-- reset some values
		var.itmSwTime 		= 0																-- reset "switch was triggered time"
		storeOldValue(curve)
		playWav(sound.set)
		playSignal(1500,400)
end 



---------------
-- draw curve-point
---------------	
local function drawPoint(xA,yA,n,frameX,theme)
		if n == var.itmActual then
			if var.itmHandle == CHANGING then
				lcd.color(RED)													-- we are in edit mode
			else
				lcd.color(ORANGE)					
			end
			frame.drawFilledCircle(xA,yA, 1.6,frameX )
		else
			lcd.color(GREEN)
			frame.drawFilledCircle(xA,yA, 1.2,frameX )
		end


end


---------------
-- draw curve
---------------	
local function drawCurve (crv,Cv, frameX,theme)
	local i,xA,yA,xB,yB 
	
	-- center lines
	lcd.color(theme.c_textdark)
	frame.drawLine(Cv.xLeft, CRVyOffset + Cv.yCntr,	Cv.xRight,		CRVyOffset + Cv.yCntr,		frameX)			-- x axis
	frame.drawLine(50,		 CRVyOffset + Cv.yUp,		50,			CRVyOffset + Cv.yDwn,		frameX)			-- y axis
	
	

	local nP=crv:pointsCount()
	for i=0,nP-2 do
		xA,yA = crv:point(i)
		xA = 		 50	+ xA/2*Cv.scaleX							-- calc relative x Pos
		yA = Cv.yCntr	- yA/2*Cv.scaleY +CRVyOffset
		xB,yB = crv:point(i+1)
		xB = 		50	+ xB/2*Cv.scaleX							-- calc relative x Pos
		yB = Cv.yCntr	- yB/2*Cv.scaleY +CRVyOffset
		
		lcd.color(theme.c_light1)
		frame.drawLine(xA,yA,xB,yB,frameX)							-- draw line
		
		drawPoint(xA,yA,i,frameX,theme)								-- crv points

	end
	
	i=nP-1
	drawPoint(xB,yB,i,frameX,theme)									-- edit point
		
	
end

---------------
-- draw cursor
---------------	
local function drawCursor(x,y,x2,y2, frameX, thickness,theme)
	if thickness == BOLDXX then										-- draw cursor
		lcd.color(RED)
	elseif thickness == BOLDX then
		lcd.color(ORANGE)
	else
		lcd.color(theme.c_frontAll	)								-- clean white / black
	end	
	frame.drawLine(x,y+CRVyOffset,x2,y2+CRVyOffset, frameX, thickness)		
end


---------------
-- eval cursow thickness
---------------	
local function evalThick(x,y,xCursor,marker)
	local delta = math.abs(xCursor-x)
	local thick
	if delta < marker.outer then
		if delta < marker.hit then 
			thick = BOLDXX
		elseif delta < marker.inner then 
			thick = BOLDX
		else
			thick = BOLD
		end
	else 
		thick = 1
	end
	return thick
end


---------------
-- "user radar"
---------------	
local function playCurSignal(delta)

	local time0 	= os.clock()
	local tmeDelta 	= 0.1	
	if time0 > nextSound then
--[[
		--    variant 1:	acoustic signal by entering outer marker
		if delta == BOLDX or delta == BOLDXX then 						-- inner marker
			playSignal(100,110)		
			nextSound = time0 + tmeDelta
		elseif delta == BOLD then										-- outer marker
			playSignal(200,110)
			nextSound = time0 + tmeDelta
		end
--]]
--[[--]]
		--    variant 2:	acoustic signal by entering inner marker
		if delta == BOLDXX then 										-- hit marker
			playSignal(100,110)		
			nextSound = time0 + tmeDelta
		elseif delta == BOLDX then										-- inner marker
			playSignal(200,110)
			nextSound = time0 + tmeDelta
		end


	end

end


---------------
-- draw "highlighted" area -2
---------------	
local function drawVBar( bitmp ,x,y,width,height,frameX)
	local bitmpHght =  math.floor(bitmp:height() / bitmp:width())*width

	frame.drawBitmap(x,y+CRVyOffset,bitmp,width,bitmpHght,frameX)
	frame.drawBitmap(x,y+CRVyOffset+height-bitmpHght,bitmp,width,bitmpHght,frameX)

end


-- ***********************************************
--     draw highlightet area -1
-- ***********************************************
local function highlightBar(point,Com,range,height,scale,frameX)	
	local Pnt_X,Pnt_Y = crv:point(point)						 				-- get coordinates
	if Com.crv1Bmp1 == nil then
			print("CURVE ERR: 502 No HotArea bmp")
	else
			local yy = 0
			local xx = math.floor((50+((Pnt_X-range)*scale/2)))
			local width = (range)
			--print("507 crv.. draw hot area",xx,yy,width)
			drawVBar(Com.crv1Bmp1,	xx,	yy, width, height,frameX)
	end	
end


-- ***********************************************
--   check if user triggered "save value" and flag Vars
-- ***********************************************
local function checkSaveVal(switch,mode, Analog,curve)

	local switchValue = 0
	
	if selMode == MODE_MOMENTARY then
	--	switchValue = getSelectorVal(switch,mode)
		switchValue = Analog.ptSelector.val
	elseif selMode == MODE_TRIM then
--[[
		if switch == trimA then
			member1 =  8				-- trim5 left
			member2 =  9				-- trim5
		else
			member1 = 10				-- trim6 left
			member2 = 11	
		end
		
		local srcLeft  = system.getSource({category = CATEGORY_TRIM_POSITION, member = member1})
		local srcRight = system.getSource({category = CATEGORY_TRIM_POSITION, member = member2})
		
		local valLeft  = srcLeft:value() > 0
		local valRight = srcRight:value() > 0
--]]		
--[[
		-- sim "substitude" switch SB:
		local srcLeft  = system.getSource({category = CATEGORY_SWITCH, name = "SB"})
		local srcRight = system.getSource({category = CATEGORY_SWITCH, name = "SB"})
		
		local valLeft  = srcLeft:value()
		local valRight = srcRight:value()	
--]]
		--local valLeft,valRight = getTrim_Val(switch)
	--	switchValue  = valLeft + valRight
		switchValue  = Analog.trimL.val + Analog.trimR.val
	end	

	if var.itmHandle == CHANGING then
		-- switch was pressed >> flag "save pending"
		if switchValue > 0  then											-- we are in "change" mode and user triggered save switch >> save value
			if var.itmSwTime == 0 then																-- start time measurement	/ flag "save value" pending ("save on release")
				var.itmSwTime = getTime()
			end
			
		-- switch was released & flag "save pending" >> "save" value		
		elseif var.itmSwTime > 0 and switchValue <= 0 then	
		print("save detected")
			handleSaveValue(curve)
		end
	end
end
	

	
	
-- ***********************************************
--    standard routine for momentaries & LSW's
-- ***********************************************	
local function momentHandling(switch,Analog,Com, Numitems,var,selMode,curve)

	local newValue  = getSelectorVal(switch,selMode,Analog)

		if newValue > 0 then																	-- switch is activated
			if var.itmSwTime == 0 then															-- start time measurement	
				var.itmSwTime = getTime()
			end

		elseif var.itmSwTime > 0 and var.itmHandle == IDLE then									-- switch released & in "idle" mode:  so choose new item (new point)										-- switch released, value saved before >> select new item 																	-- momentary procedure
			local duration = getTime() - var.itmSwTime
			var.itmSwTime 		= 0		
			if duration <0.8 then																-- short press >> next point
				if var.itmActual == Numitems-1 then
					var.itmActual=0
				else												
					var.itmActual= var.itmActual+1												-- increment
				end
			else																				-- long press >> prev. point
				if var.itmActual == 0 then
					var.itmActual =Numitems-1
				else												
					var.itmActual = var.itmActual-1												-- decrement
				end
			end
			Com.snd = armAnnouncent(sound.pnt[var.itmActual+1])								-- "preload" call out
			storeOldValue(curve)																		-- remember "original" value as base point
		
			
		elseif var.itmSwTime > 0 and var.itmHandle == SAVED then								-- switch released & in "saved" mode:  USER ERROR! Pot was not reset to neutral, so no action !
			var.itmSwTime 		= 0
			playWav(sound.pod2zero)
			playSignal(2000,100)
		end	




end
	
-- ***********************************************
--    routine for Trims
-- ***********************************************	
local function trimHandling(switch,Analog,Numitems,var,selMode)
--print("677 enter trim handling")
--[[
local function trimHandling(member1,member2,Numitems,var,selMode)
		
		local srcLeft  = system.getSource({category = CATEGORY_TRIM_POSITION, member = member1})
		local srcRight = system.getSource({category = CATEGORY_TRIM_POSITION, member = member2})
		
		local valLeft  = srcLeft:value() > 0
		local valRight = srcRight:value() > 0
--]]	
--[[	
		-- sim "substitude" switch SB:
		local srcLeft  = system.getSource({category = CATEGORY_SWITCH, name = "SB"})
		local srcRight = system.getSource({category = CATEGORY_SWITCH, name = "SB"})
		
		local valLeft  = srcLeft:value() < 0
		local valRight = srcRight:value() > 0		
--]]			
		local valLeft,valRight = getTrim_Val(switch,Analog)
	--	print("695 trim: ",valLeft,valRight,var.itmHandle)
		newValue  = valLeft > 0 or valRight > 0															-- determine if trim is pressed
	--	print("622 trimhandling handle 0=idle, 1=changing, 2=saved", var.itmHandle)
		
		if newValue and  var.itmSwTime == 0 then													-- trim is nitially pressed, further investigation:
			if valLeft>0 then 
				var.itmTrimDir = LEFT															-- determine trim position left/right
			else
				var.itmTrimDir = RIGHT
			end
			
	--		if var.itmSwTime == 0 then															-- start time measurement	
				var.itmSwTime = getTime()
	--		end

		elseif var.itmSwTime > 0 and var.itmHandle == IDLE then									-- trim was pressed & released & in "idle" mode (pod neutral):  so choose new item (new point)										-- switch released, value saved before >> select new item 																	-- momentary procedure
			--local duration = getTime() - var.itmSwTime
			var.itmSwTime 		= 0																-- reset time "counter"
			if var.itmTrimDir == RIGHT then														-- "right" pressed >> next point
				if var.itmActual == Numitems-1 then
					var.itmActual=0
				else												
					var.itmActual= var.itmActual+1												-- increment
				end
			else																				-- "LEFT" pressed >> prev. point
				if var.itmActual == 0 then
					var.itmActual =Numitems-1
				else												
					var.itmActual = var.itmActual-1												-- decrement
				end
			end
-- ERR			Com.snd = armAnnouncent(sound.pnt[var.itmActual+1])								-- "preload" call out
			storeOldValue()																		-- remember "original" value as base point
			var.itmTrimDir = NEUTRAL															-- reset handler
			
		elseif var.itmSwTime > 0 and var.itmHandle == SAVED then								-- switch released & in "saved" mode:  USER ERROR! Pot was not reset to neutral, so no action !
			var.itmSwTime 		= 0
			playWav(sound.pod2zero)
			playSignal(2000,100)
			var.itmTrimDir = NEUTRAL															-- reset handler
		end				
--[[		
--]]




end	
	
	

	--   ***********************************************		
	--   *******   define "curve-paint" area       ****	
	--   ***********************************************	
local function getCv(cv)
	local Cv = {}

	if cv == nil then							-- no definition yet, so declare "constants"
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

		Cv["marker"] = {}																-- definition of marker (optical / audio "feedback") >>  percent values														
			Cv.marker.outer		= MARK_OUTER													-- "wide"
			Cv.marker.inner 	= MARK_INNER													-- "narrow"
			Cv.marker.hit		= MARK_HIT														-- "hit curve point"
	end


	
	return Cv
end

	
	
-- ***********************************************
--    select item using "momentary hold" ; short ++  long --
-- ***********************************************
local function itmSelect(switch,Analog,Com,Numitems,var,selMode,curve)
	local trimA = "T5"
	local trimB = "T6"


	local member1
	local member2

	local newValue
	-- print("685 selMode",selMode)
	--   ***********************************************		
	--   *******         momentaries                ****	
	--   ***********************************************	
	if selMode == MODE_MOMENTARY or selMode == MODE_LSW then	
			-- print("508 enter mom")
			momentHandling(switch,Analog,Com, Numitems,var,selMode,curve)
		
--[[		
--]]		
	--   ***********************************************		
	--   *******              Trims                 ****	
	--   ***********************************************			
	
	elseif selMode == MODE_TRIM then
	--[[ñ
		if switch == trimA then
			member1 =  8				-- trim5 left
			member2 =  9				-- trim5
		else
			member1 = 10				-- trim6 left
			member2 = 11	
		end
			
		trimHandling(member1,member2,Numitems,var,selMode)
-- ]]
		trimHandling(switch,Analog,Numitems,var,selMode)
	
	end

	
	
--	print("ret",var.itmActual)
    return(var.itmActual)

end
	

---------------
-- determine mode
---------------	
local function itmCheckActive(Pot,isNeutral)
	if var.itmHandle == SAVED and isNeutral then												-- changed from saved to ready
		playWav(sound.go)
		return IDLE
	elseif  var.itmHandle==IDLE  and not(isNeutral) then									-- change from idle to tuning
		playWav(sound.tune)
		return CHANGING
	else
		return var.itmHandle																-- no changes
	end
end	


---------------
-- fill info area
---------------	
local function drawInfo(Cv,cv_X,cv_Y,crvName ,theme,frameX)


	local row 	= (100-Cv.yDwn)/2+Cv.yDwn-1													-- calc y coord of y-row
	local row2 	= row +7																	-- row2

	
	lcd.color(theme.c_textStd)
	frame.drawText(50,0,crvName,CENTERED,frameX)											-- curve name 	
	lcd.color(theme.c_textgrey1	)
	frame.drawText(20, row, "Pnt ".. tostring(var.itmActual+1)	,nil,frameX)				-- point #
	frame.drawText(50, row, "X: " .. tostring(cv_X)				,nil,frameX)				-- point X coord
	if var.itmHandle == CHANGING then lcd.color(ORANGE) end
	frame.drawText(50, row2, "Y: " .. tostring(cv_Y)			,nil,frameX)				-- point Y coord

end


-- *********************************************************
-- ****	shrink global sensor list to sensors requested	****
-- *********************************************************
local function getActiveSensors(widget,frme,subConf,selMode)
	local sensorsCat = defineSensors(widget)
	

	local trimPot		= lookupPot(subConf[3])			-- trim
	local ptSelector	= lookupSel(subConf[4])			-- point selector	
	
	-- we need some info of "pint areas":
	-- (Cv presents values in percent of widget/app size! )
	local Cv = getCv(nil)
	local cv_X = 0			/100	* frme.w + frme.x		-- main paint area for curve display
	local cv_W = Cv.yWidth	/100	* frme.w				-- must be refreshed in case cv-point,cursor,point selection etc.. changes
	local cv_Y = Cv.yUp		/100	* frme.h + frme.y		-- must equal Cv definitions (..function getCv)
	local cv_H = Cv.xWidth	/100 	* frme.h



	-- for simplificy reasons all objects declared as analog
	local Analog =	{
--		["input"] 		= {name = "input",		src = subConf[2], 																					old=nil, val=0,		x=0,	y=0,	pg={lcdX = nil, lcdY=nil, lcdW=nil, lcdH=nil}},				-- input
		["input"] 		= {name = "input",		src = subConf[2], 																					old=nil, val=0,		x=0,	y=0,	lcdX = cv_X, lcdY=cv_Y, lcdW=frme.w, lcdH=cv_H},				-- input
	
	--	["input"] 		= {name = "input",		src = subConf[2], 					old=nil, val=0,		x=0,	y=0,	lcdX = nil, lcdY=nil, lcdW=nil, lcdH=nil},				-- input
	--	["trimPot"]		= {name = "trimpot",	src = system.getSource({name=lookupSel[subConf[3]][1], category = CATEGORY_ANALOG }), 		old=nil, val=0,		x=0,	y=0,	lcdX = nil, lcdY=nil, lcdW=nil, lcdH=nil},				-- trim 
	--	["trimPot"]		= {name = "trimpot",	src = system.getSource({name=lookupPot[subConf[3]][1], category = lookupPot[subConf[3]][2] }), 		old=nil, val=0,		x=0,	y=0,	lcdX = frme.x, 	lcdY=frme.y,	lcdW=frme.w,	lcdH=frme.h},				-- trim 
	--	["ptSelector"]	= {name = "ptSelector",	src = system.getSource({name=lookupSel[subConf[4]][1], category = lookupSel[subConf[4]][2] }), 		old=nil, val=0,		x=0,	y=0,	lcdX = frme.x, 	lcdY=frme.y,	lcdW=frme.w,	lcdH=frme.h},				-- point selector
		["trimPot"]		= {name = "trimpot",	src = system.getSource({name=trimPot[1], 	category = trimPot[2] 	 }), 		old=nil, val=0,		x=0,	y=0,	lcdX = frme.x, 	lcdY=frme.y,	lcdW=frme.w,	lcdH=frme.h},				-- trim 
		["ptSelector"]	= {name = "ptSelector",	src = system.getSource({name=ptSelector[1], category = ptSelector[2] }), 		old=nil, val=0,		x=0,	y=0,	lcdX = frme.x, 	lcdY=frme.y,	lcdW=frme.w,	lcdH=frme.h},				-- point selector
		["SW_restore"]	= {name = "SW_restore",	src = subConf[5], 																old=nil, val=0,		x=0,	y=0,	lcdX = frme.x, 	lcdY=frme.y,	lcdW=frme.w,	lcdH=frme.h},				-- restore switch
		}

	-- add trim sources if selected
--	if ptSelector[1] == "T5" or ptSelector[1] == "T6" then
	if selMode == MODE_TRIM then

		local member1,member2 = getTrimMember(ptSelector[1])

		Analog.trimL = {name = "trimL",	src = system.getSource({name="trimL", 	category = CATEGORY_TRIM_POSITION, member = member1 }), 	old=nil, val=0,	}				-- trim 
		Analog.trimR = {name = "trimR",	src = system.getSource({name="trimR", 	category = CATEGORY_TRIM_POSITION, member = member2 }), 	old=nil, val=0,	}				-- trim 
	
	end

		--local member1,member2 = getTrimMember(ptSelector[1])

		--Analog.trimL = {name = "trimL",	src = system.getSource({name="trimL", 	category = CATEGORY_TRIM_POSITION, member = 10 }), 	old=nil, val=0,	}				-- trim 
		--Analog.trimR = {name = "trimR",	src = system.getSource({name="trimR", 	category = CATEGORY_TRIM_POSITION, member = 11 }), 	old=nil, val=0,	}				-- trim 
	
	
	
	local LSW =	{				-- no LSW's
		}
	local Sens = {				-- no Sensors
		}
	print("875 check Analog name",Analog.input.name)
	return Sens,LSW, Analog
end



function init_curve(widget,frme, subConf,sensorSet,appTxt)	
	local Analog 	= {}
	local Area		= {}
	local Com 		= {}	
	local Obj		= {}	
	

	var={																					-- "global" struct
		itmActual		= nil,																-- point to highlight 
--		itmActualshadow = nil 																-- used by trim button handling (prprocessing)
		itmSwValue		= 0,																-- former point selector value
		itmSwTime		= 0,
		itmChngeActive	= false,
		itmPotNeutral	= false,
		itmOldVal		= 0,
		itmHandle		= SAVED	,															-- start condition
		itmTrimDir		= NEUTRAL																	-- used by trim button handling (direction handler)
		}
		
	widget.setCurve ={}
	widget.setCurve.txt = appTxt

	Com.targetCurve		= subConf[1]-1						-- curve
	Com.input 			= subConf[2]						-- input
	Com.trimPot			= lookupPot(subConf[3])[1]			-- trim 
	Com.ptSelector		= lookupSel(subConf[4])[1]			-- point selector
	Com.SW_restore		= subConf[5]						-- restore switch
	Com.crv1Bmp1		= lcd.loadBitmap("../libUnow/bmp/Vbar2.png")


	Com.armReset 		= false								-- needed to inhibit repeatment of sounds
	Com.curve_org		= {}
	Com.selectorVal		= 0
	Com.thickness		= nil

	Com.snd				= {}
		Com.snd.checkAnn= false								-- flag  announcement imminent
		Com.snd.wav		= ""								-- which wav to play
		Com.snd.preLoadTime	= 0 							-- time when point was selcted (you'll have to add a delay in case you browse through several points, so only last one should be played)
		
	local curve = model.getCurve(Com.targetCurve)			-- upload curve coordinates 
	crv 		= model.getCurve(Com.targetCurve)			-- upload curve coordinates ??? >> pnt
	
	backupCurve(curve, Com.curve_org)

	-- print("714 trimmer:",cvVar.trimPot)
	-- print("715 switch det:",cvVar.ptSelector)
	if Com.ptSelector=="SH"  or Com.ptSelector=="SI" or Com.ptSelector=="SJ" then	--determn selector mode
		Com.selMode = MODE_MOMENTARY
	elseif Com.ptSelector=="T5" or Com.ptSelector=="T6" then
		Com.selMode = MODE_TRIM
	else
		Com.selMode = MODE_LSW
	end

	print("************ load bmp")
	--cvVar.crv1Bmp1		= lcd.loadBitmap("../libUnow/bmp/Vbar2.png")

	
	local sensors = {}	



	local Sens,LSW, Analog = getActiveSensors(widget,frme,subConf,Com.selMode)	
	

		-- we need some info of "pint areas":
	-- (Cv presents values in percent of widget/app size! )
	local Cv = getCv(nil)									-- get curve display sizing
	local cv_X = 0			/100	* frme.w + frme.x		-- main paint area for curve display
	local cv_W = Cv.yWidth	/100	* frme.w				-- must be refreshed in case cv-point,cursor,point selection etc.. changes
	local cv_Y = Cv.yUp		/100	* frme.h + frme.y		-- must equal Cv definitions (..function getCv)
	local cv_H = Cv.xWidth	/100 	* frme.h

	local Area = {
				["input"] 		= {cv_X,	cv_Y,	frme.w,	cv_H},		
				["trimPot"]		= {frme.x,	frme.y,	frme.w,	frme.h},	
				["ptSelector"]	= {frme.x,	frme.y,	frme.w,	frme.h},	
				["SW_restore"]	= {frme.x,	frme.y,	frme.w,	frme.h},	
				}
	
				






																					-- refresh language in case changed during runtime
	if system.getLocale() =="de" then
		lan = 1
	else
		lan = 2 																	-- not supported language, so has to be "en" 
	end


	lcd.invalidate()




	return true, Sens, LSW, Analog, Obj, Area, Com, sensors
end


function checklimits(value,minimum,maximum)
	if value > maximum then
		return maximum
	elseif value < minimum then
		return minimum
	end
	
	return value

end




function front_Curve( data,	appConfigured,	widget,	frameX,	page)
	local Analog, Area, Com, LSW, Obj, Sens, subConf, txt 

--	print("start curve bg 920.. frame:",frameX.x, frameX.y, frameX.w,frameX.h) --OK
	--print("************    setcurve called   *************")
	if appConfigured then				-- business as usual
	--	print("931 check analog table",Analog,Analog.input.name)
		-- split app specific data structure into elements for better readability
		Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)
		local Key								-- loop sens table
		local label = "a"
		--print("page conf_SetCurve=",page)
		
		for Key in pairs(Analog) do
	--		print("936 curve.. ",Analog[Key].name ,Analog[Key].old , Analog[Key].val )		
			if Key == "ptSelector" and ( Com.ptSelector == "T5"  or Com.ptSelector == "T6" )then		-- handle trim inputs	
				--if ( Com.ptSelector == "T5"  or Com.ptSelector == "T6" )then							
		--[[]]			Analog.trimL.val = Analog.trimL.src:value()
						Analog.trimR.val = Analog.trimR.src:value()
						if Analog.trimL.val ~= Analog.trimL.old or Analog.trimL.val ~= Analog.trimL.old then
							lcd.invalidate(Area[Key])	
						end
				--	else
				--	end
		
			elseif Key ~= "triml" and Key ~= "trimR" then								-- exclude trim handling
			--	print("key:",Key,Com.selMode, Com.ptSelector  )
				Analog[Key].val = Analog[Key].src:value()
				if Analog[Key].old ~= Analog[Key].val then	
					lcd.invalidate(Area[Key])	
				end
				Analog[Key].old = Analog[Key].val 
			end
		end


		
	else								-- very 1st call, so config "app"

		local curve = data.subConf[1]
		dspType = evaluate_display()																		-- kind of display
		appConfigured,	data.Sens, data.LSW, data.Analog, data.Obj, data.Area, data.Com, data.sensors 		= init_curve(widget,frameX, data.subConf,sensorSet,txt)	-- call one time function		
		-- split app specific data structure into elements for better readability
		Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)
	end


	playCurSignal(Com.thickness )					
	
		
	if Com.snd.checkAnn then														-- announcement imminent, check if it should be triggered
		--print("testann")
		if getTime() - Com.snd.preLoadTime > DELAY_PNT then								-- wait some time, so "browsing" doesn't sound repeats
			playWav(Com.snd.wav)
			Com.snd = resetPntAnn()												-- reset ann
		end	
	end																	-- play "Catch" signal; corresponds to cursor thickness


	
	return appConfigured
end
-- **************************************************************************************
-- *************************      main function **************************
-- **************************************************************************************


-- function setCurve(frameX,page,layout,theme,touch,evnt,subConf,appConfigured,appTxt,widget)
--function pnt_setCurve(frameX,	page,	appConfigured,	layout,	theme,	touch,	evnt,	subConf,	txt,	widget)
--function pnt_setCurve(frameX,	page,	layout,	theme,	touch,	evnt,	subConf,	appConfigured,	txt, 	Com,	Analog, 	Sens,	LSW,	Obj,	Area,	widget)
function pnt_Curve(frameX,	page,	layout,	theme,	touch,	evnt,	appConfigured,	data,	widget)

	-- split app specific data structure into elements for better readibility
	local Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)


	local Cv = getCv(nil)
	-- Cv.PotVal,Cv.PotNeutral		= getPotVal(cvVar.trimPot)							-- get value & status of Pot
	Cv.PotVal,Cv.PotNeutral		= getPotVal(Analog.trimPot.val)							-- get value & status of Pot
	if var.itmActual == nil then
		var.itmActual = 0																-- 1st point
		storeOldValue(Com.targetCurve)
	end	
	
-- ***************************    some checks on start   (user activities )   ******************************************


--  ---------

	local cv_X, cv_Y = crv:point(var.itmActual)													-- get actual XY coordinates of curve-point you want to trim	
	
	--	*******					"selector / switch",		"numbers",			"data"		
--	checkSaveVal(cvVar.ptSelector,Com.selMode,Analog)											-- check if user triggered "save value" and flag Vars
	checkSaveVal(Com.ptSelector,Com.selMode,Analog,crv)											-- check if user triggered "save value" and flag Vars
	var.itmActual = itmSelect(Com.ptSelector, Analog, Com, crv:pointsCount() ,var, Com.selMode, Com.targetCurve)  -- get actual "trim/tuning"-item number (here: point of curve you want to change)				
	var.itmHandle = itmCheckActive(Com.trimPot,Cv.PotNeutral)									-- determine working mode (handler:  idle / tuning / saved)	

--	if getSource(cvVar.SW_restore) > 0	then													-- check if masterReset was requested
	if Analog.SW_restore.val > 0	then													-- check if masterReset was requested
	
		if Com.armReset then																	-- must be true to ensure one time call, so: reset
			crv = restoreCurve(crv,Com.curve_org)
			playWav(sound.reset)
			Com.armReset = false																-- ensure one time call
		else
																								-- .. future use
		end
	else																						-- if not: go ahead
		Com.armReset = true
		if var.itmHandle == CHANGING then														-- when in changing mode: new curve points
			local cvX,cvY 	= crv:point(var.itmActual)											-- get old "generic" X/Y values
			local cvYnew 	= 0.35*Cv.PotVal	+ var.itmOldVal									-- change Y to new value, for safety reasons: 35% range as limit ;  cvVar.chngePntVal = value at start of tuning !
			--print("845 newval",var.itmOldVal	,cvYnew)
			cvYnew = checklimits(cvYnew,(-100),(100))
			crv:point(var.itmActual,cvX,cvYnew)													-- save new value
		end
	end	
	
	
-- ***************************    "GO"       *********************************************************
	
	--local Xvalue	= cvVar.input:value()/1024*100												-- input-value in percent
	local Xvalue	= Analog.input.val/1024*100													-- input-value in percent
	Com.thickness = evalThick(cv_X, cv_Y,Xvalue,Cv.marker)									-- calculate thickness of cursor

	--	cvV.thickness 		= evalThick(cv_X, cv_Y,Xvalue,Cv.marker)							-- calculate thickness of cursor
	--playCurSignal(Cv.thickness)																-- play "Catch" signal; corresponds to cursor thickness
	
	local xA = 50	+ Xvalue/2*Cv.scaleX														-- Cursor: calc relative x position in widget


	-- ***************************    "PAINT"       *********************************************************
	
	-- widget,theme,frameX, Cv  (var=global!!)
	--lcd.invalidate()																-- on every call full refresh
	--lcd.color(widget.theme.c_backgrAll )											-- clear screen
	--lcd.drawFilledRectangle(1,1,widget.w,widget.h)
	drawBackground(frameX,theme)
	highlightBar(var.itmActual,Com,Cv.marker.outer,Cv.yWidth,Cv.scaleX ,frameX) 	-- highlight tuning area
	
	--			x	  y 	x2	y2
	drawCursor(xA,	Cv.yUp,	xA,	Cv.yDwn, frameX, Com.thickness,theme)					-- draw Cursor	
	drawCurve(crv,Cv,frameX,theme)													-- draw curve
	
	local headline = txt.crvname[lan] .. " "..crv:name()			-- built text for curvename / headline string
	drawInfo(Cv,cv_X,cv_Y,headline,theme,frameX)									-- draw text/numerical infos
--	print("1077 finished CURVE")
	return appConfigured
end

