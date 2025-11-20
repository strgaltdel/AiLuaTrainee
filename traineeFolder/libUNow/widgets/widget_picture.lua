
--- The lua script "Picture1" is licensed under the 3-clause BSD license (aka "new BSD")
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


--  "Picture"
--  suite edition
--  Rev 1.16
--  1.Apr 2025
--  	pathes changed more HW specific

-- **************************************************************************************************
-- suite "event-handler range" Feb 2023
-- event handler needs. first handler-Ids for buttons (e.g. 501..503 in modelfind / 3 buttons)
--
-- app				start		end			prefix
--
-- modelfind		500			520			MFind
-- announce			520			540						??? under construction
-- teleEl												??? under construction
-- picture1				not used
-- setCurve				not used
-- **************************************************************************************************
local TMRidx <const> = 3		-- subconf index timer display enabled
local COLidx <const> = 4		-- subconf index timer color

local imagePath <const> = "/images/"


-- *********************************************************
-- ****				define sensor sources				****
-- *********************************************************
local function getActiveSensorsPic(widget,frme,subConf,Y1,Y2,Yoffset)
	local sensorsCat = defineSensors(widget)

	local Sens =	{
		["Timer1"] 			= 	{name = "timer1",				src= model.getTimer(0), 		old=nil, val=0	},
		["Timer2"] 			=	{name = "timer2",				src= model.getTimer(1), 		old=nil, val=0	},
		}
	
	local LSW =	{				-- no LSW's
		}

	return Sens,LSW	
end


-- *********************************************************
-- ****	 		object placement and invalidate areas	****
-- *********************************************************

local function getCoord(Sens, Com, frameX )
	local Area			= {}
	local Coord			= {}

	local x,y,w,h = 0,0,0,0
	local Key = ""
	print("getcoord 477",frameX.w)
	-- timer coordinates
						-- relative numbers:
	local x  = 99		-- right alignment
	local y1 = 52		-- timer1
	--local y1 = 10
	
	local y2 = 78		-- timer2

	local h  = 9		-- height of numbers 
	local w  = 45		-- width of timer diplay

	Key = "Timer1"																				-- timer 1
	Coord[Key] = {}
	Coord[Key].x, Coord[Key].y	= rel2abs_Coord(x,  y1, frameX)
	Area[Key] = {}
	Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h 	= rel2abs_Area(x-w,  y1,  w,  h,  frameX)
	--print("...............  490 got Coord",Key,Coord[Key].x, Coord[Key].y)
	print("...............  490 got Area",Key,Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h)

	Key = "Timer2"																				-- timer 2
	Coord[Key] = {}
	Coord[Key].x, Coord[Key].y	= rel2abs_Coord(x,  y2, frameX)
	Area[Key] = {}
	Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h 	= rel2abs_Area(x-w,  y2,  w,  h,  frameX)
--	print("...............  490 got Coord",Key,Coord[Key].x, Coord[Key].y)
--	print("...............  490 got Area",Key,Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h)

	x=0
	y1=0

	Key = "back"																				-- background bitmap
	Coord[Key] = {}
	Coord[Key].x, Coord[Key].y,Coord[Key].w, Coord[Key].h	= rel2abs_Area(x,  y1, 100,100,frameX)
--	print("...............  490 got Coord",Key,Coord[Key].x, Coord[Key].y,Coord[Key].w, Coord[Key].h)

	Key = "mdl"																				-- background bitmap
	Coord[Key] = {}
	Coord[Key].x, Coord[Key].y,Coord[Key].w, Coord[Key].h	= rel2abs_Area(0,  0, 100,100,frameX)
--	print("...............  490 got Coord",Key,Coord[Key].x, Coord[Key].y,Coord[Key].w, Coord[Key].h)


	return Coord,Area
end




local function init_Picture(subConf,Com,frameX)
	local Analog 	= {}
	local Area		= {}
	local Com 		= {}	-- modelpic
	local Obj		= {}	-- not used

	local sensors	= {}	-- not used

	if subConf[1]~= nil and subConf[2]~= nil then
				--print("images loaded")
		
		local dispType,dispID = basic:getDispType()
		local modelPath = "X18/0 models/" 
		local backgrPath = "X18/1 background/" 

		--[[ 
			modelPath 	= dispType .. modelPath .."X18/"
		if dispType == "X18" then
			modelPath 	= modelPath .."X18/"
			backgrPath	= backgrPath .."X18/"
		else
			modelPath 	= "X20/" .. modelPath
			backgrPath	= "X20/" .. backgrPath	
		end
		]]

		Com.modelpic = {}
		if pcall(function() 	Com.modelpic.mdl 	= lcd.loadBitmap(imagePath .. modelPath 		.. subConf[1]..".png") return end ) then  
		else
			print("widget picture: load image1 failed")
		end

			--[[	]]
			if subConf[2] == "BSimmel" then
				if pcall(function() 	Com.modelpic.back = lcd.loadBitmap(imagePath .. backgrPath 	.. subConf[2]..".bmp") return end ) then  
				else
					print("widget piucture: load image2 failed")
				end
			else
				if pcall(function() 	Com.modelpic.back = lcd.loadBitmap(imagePath .. backgrPath 	.. subConf[2]..".png") return end ) then  
				else
					print("widget piucture: load image2 failed")
				end
			end

		
		--	back 	= lcd.loadBitmap(imagePath .. "background/" 	.. subConf[2]..".png"),
		--	mask	= lcd.loadMask(imagePath .. "background/" 	.. subConf[2]..".png"),
		--	refresh = true
		--	}

	end

	local Sens,LSW = getActiveSensorsPic(widget,frme,subConf,Y1,Y2,Yoffset)	

	Com.Coord,Area  = getCoord(Sens,Com,frameX)
	--Area.Timer1= nil
	--Area.Timer2= nil


	return true, Sens, LSW, Analog, Obj, Area, Com, sensors
end


local function draw_rect(widget)
	print("**** 188 enter framedraw")
	local w,h = lcd.getWindowSize()
	print("**** 190 got size",w,h)
	local xStart = 395
	local xEnd = 460
	local xDelta = 30

	local ratio = 1.03
	local yStart = xStart * ratio
	local yDelta = math.floor(xDelta*ratio)
	local yOffset = 72
	local iters = math.floor((xEnd-xStart)/xDelta)

	print("**** 199 fini declarations")
	for  i = 0,iters-1 do
		local deltaX = (xStart+i*xDelta)
		local deltaY = yStart+(i*yDelta)
		print("**** 203 loop i,w,h:",i,deltaX,deltaY)
		local x1 = w-deltaX
		-- local y1 = yoffset + deltaY
		lcd.color(WHITE)
		lcd.drawRectangle(x1,yOffset,deltaX,deltaY)

	end

end


-- *********************************************************
-- ****				background handler					****
-- ****			(typically aquires data)				****
-- *********************************************************

function front_Picture(data,	appConfigured,	widget,	frameX,	page)
	local Analog, Area, Com, LSW, Obj, Sens, subConf, txt
	print("**** 221 call framedraw")

	if appConfigured then




		-- split app specific data structure into elements for better readability
		Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)

		local Key								-- loop src  tables
		for Key in pairs(Sens) do
			Sens[Key].val = Sens[Key].src:value()
		--	print("Area:",Area[Key])
			if Sens[Key].val ~= Sens[Key].old and Area[Key]~= nil then

			--	lcd.invalidate(Area[Key].x, Area[Key].y, Area[Key].w ,Area[Key].h)			-- if changed, refresh display area
			
				lcd.invalidate(Area[Key].x, Area[Key].y, Area[Key].w ,Area[Key].h)		-- if changed, refresh display area
			--	print("inv pic  ",Area[Key].x, Area[Key].y, Area[Key].w ,Area[Key].h)
			end
			Sens[Key].old = Sens[Key].val
		end

	else
	--		appConfigured,	data.Sens,	data.LSW,	data.Analog, data.Obj, data.Area,	data.Com, data.sensors  = init_Picture(data.subConf, data.Com)
	-- 		split app specific data structure into elements for better readability
	--		Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)
			print("widget picture, INIT 255")
			appConfigured,	data.Sens,	data.LSW,	data.Analog, data.Obj, data.Area,	data.Com, data.sensors  = init_Picture(data.subConf, data.Com,frameX)	
			-- split app specific data structure into elements for better readability
			Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)
	end
	return appConfigured
--	return Analog, Sens,LSW,appConfigured,Area, Com
end



local function drawPic(modelpic,Coord)


		
--	if modelpic~=nil then
--[[]]
		-- background
		local Key = "back"
		if modelpic[Key] ~= nil then
		--	lcd.drawBitmap(Coord[Key].x,Coord[Key].y,modelpic[Key],Coord[Key].w,Coord[Key].h)		
		lcd.drawBitmap(Coord[Key].x,Coord[Key].y,modelpic[Key])
		else
	--		print("Modelpic: no background")
		end		

		-- model
		Key = "mdl"
		if modelpic[Key] ~= nil then
			--lcd.drawBitmap(Coord[Key].x,Coord[Key].y,modelpic[Key],Coord[Key].w,Coord[Key].h)
			lcd.drawBitmap(Coord[Key].x,Coord[Key].y,modelpic[Key])
		else
		--	print("Modelpic: no model")
		end
--	end
	--draw_rect(widget)
	return true
end





local function drawTmr(frameX,color,tmr1,tmr2,Coord,Area)
	--print(">>>>>>  Area",Area)
	lcd.color(color)
	lcd.font(FONT_XL)	

	--[[
	local tmr1name = tmr1.name
	local tmr2name = tmr2.name
	
	local xTimer 	= 95		-- x pos of timer (r-align)
	local y1Timer 	= 10		-- y pos tmr1
	local y2Timer	= 78		-- y pos tmr2

	]]

	local coord = {}
	-- timer 1 / top
	coord = Coord.Timer1
	lcd.drawText(coord.x,	coord.y,  timer2strg(tmr1.val),  RIGHT ,	frameX)

	local Key = "Timer1"
	local Xarea = Area[Key] 
	lcd.drawRectangle(Xarea.x,Xarea.y,Xarea.w,Xarea.h)
	--print("Timer",Key,Xarea.x,Xarea.y,Xarea.w,Xarea.h)

	--timer2 / bottom
	if tmr2.val < 15 then 								-- select color
		if 		tmr2.val < 0 then 	lcd.color(RED) 
		else 						lcd.color(YELLOW) 
		end
	end
	coord = Coord.Timer2
	lcd.drawText(coord.x,	coord.y,  timer2strg(tmr2.val),  RIGHT ,	frameX)	

	Key = "Timer2"
	local Xarea = Area[Key] 
	lcd.drawRectangle(Xarea.x,Xarea.y,Xarea.w,Xarea.h)

	return tmr1,tmr2,Area
end

-- **************************************************************************************
-- *************************      main function **************************
-- **************************************************************************************

-- function pnt_Picture1(frameX,	page,	layout,	theme,	touch,	evnt,	subConf,	appConfigured,	data, conf,	widget	)
function pnt_Picture1(frameX,	page,	layout,	theme,	touch,	evnt,	appConfigured,	data, widget	)
		-- split app specific data structure into elements for better readibility
	local Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)	
	
	local tmr1=Sens["Timer1"]
	local tmr2=Sens["Timer2"]	
	
	if pcall(function() if tmr1.name ~= nil then end return end) then

		
		--  ***************     "paint"     **********************
		if Com.modelpic~=nil then
			Com.modelpic.refresh = drawPic(Com.modelpic,Com.Coord,frameX)
		end
		
		-- if "show timer" true
		if subConf[TMRidx] then
			local colTimer = subConf[COLidx]
			--local colTimer = lcd.RGB(220,220,220)
			Sens["Timer1"],Sens["Timer2"],Area =drawTmr(frameX,colTimer,Sens.Timer1, Sens.Timer2,Com.Coord,Area)
		end

		
		return appConfigured
	--[[	]]
	else
		return false
	end

end

