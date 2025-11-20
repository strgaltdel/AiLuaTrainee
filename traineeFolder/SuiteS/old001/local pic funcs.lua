
-- ///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--					start local picture app
-- ///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////


local TMRidx <const> = 3		-- subconf index timer display enabled
local COLidx <const> = 4		-- subconf index timer color

local imagePath <const> = "/images/"

local al = 0

-- *********************************************************
-- ****	shrink global sensor list to sensors requested	****
-- *********************************************************

local function getActiveSensorsPic(widget,subConf,Y1,Y2,Yoffset)
	local sensorsCat = defineSensors(widget)

	local Sens =	{
		["Timer1"] 			= 	{name = "timer1",				src= model.getTimer(0), 		old=nil, val=0	},
		["Timer2"] 			=	{name = "timer2",				src= model.getTimer(1), 		old=nil, val=0	},
		}
	
	local LSW =	{				-- no LSW's
		}

	return Sens,LSW	
end

local function getCoord(Sens, Com, frameX )
	local Area			= {}
	local Coord			= {}

	local x,y,w,h = 0,0,0,0
	local Key = ""
	print("getcoord 477",frameX.w)
	-- timer coordinates
						-- relative numbers:
	local x  = 95		-- right alignment
	local y1 = 10		-- timer1
	local y2 = 78		-- timer2

	local h  = 9		-- height of numbers 
	local w  = 45		-- width of timer diplay

	Key = "Timer1"																				-- timer 1
	Coord[Key] = {}
	Coord[Key].x, Coord[Key].y	= rel2abs_Coord(x,  y1, frameX)
	Area[Key] = {}
	Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h 	= rel2abs_Area(x-w,  y1,  w,  h,  frameX)
	print("...............  490 got Coord",Key,Coord[Key].x, Coord[Key].y)
	print("...............  490 got Area",Key,Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h)

	Key = "Timer2"																				-- timer 2
	Coord[Key] = {}
	Coord[Key].x, Coord[Key].y	= rel2abs_Coord(x,  y2, frameX)
	Area[Key] = {}
	Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h 	= rel2abs_Area(x-w,  y2,  w,  h,  frameX)
	print("...............  490 got Coord",Key,Coord[Key].x, Coord[Key].y)
	print("...............  490 got Area",Key,Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h)

	x=0
	y1=0

	Key = "back"																				-- background bitmap
	Coord[Key] = {}
	Coord[Key].x, Coord[Key].y,Coord[Key].w, Coord[Key].h	= rel2abs_Area(x,  y1, 100,100,frameX)
	print("...............  490 got Coord",Key,Coord[Key].x, Coord[Key].y,Coord[Key].w, Coord[Key].h)

	Key = "mdl"																				-- background bitmap
	Coord[Key] = {}
	Coord[Key].x, Coord[Key].y,Coord[Key].w, Coord[Key].h	= rel2abs_Area(x,  y1, 100,100,frameX)
	print("...............  490 got Coord",Key,Coord[Key].x, Coord[Key].y,Coord[Key].w, Coord[Key].h)


	return Coord,Area
end

local function init_Picture2(subConf,Com,frameX)
	
--	print("506 init pic2 *********************************************************************",frameX.x,frameX.w)
	local Analog 	= {}
	local Com 		= {}	-- modelpic
	local Obj		= {}	-- not used

	local sensors	= {}	-- not used


	if subConf[1]~= nil and subConf[2]~= nil then
				print("images loaded",subConf[1],subConf[2])

		Com.modelpic = {
			mdl 	= lcd.loadBitmap(imagePath .. "models/" 		.. subConf[1]..".png"),
			back 	= lcd.loadBitmap(imagePath .. "background/" 	.. subConf[2]..".png"),
			refresh = true
			}

	end

	local Sens,LSW = getActiveSensorsPic(widget,subConf,Y1,Y2,Yoffset)	
--	print("524 init pic1 *********************************************************************",Sens.Timer1.name)

	Com.Coord,Area  = getCoord(Sens,Com,frameX)
--	print("527 init pic2 *********************************************************************",Sens.Timer1.name)
	--Area.Timer1= nil
	--Area.Timer2= nil


	return true, Sens, LSW, Analog, Obj, Area, Com, sensors
end




-- *********************************************************
-- ****				background handler					****
-- ****			(typically aquires data)				****
-- *********************************************************

local function front_Picture2(data,	appConfigured,	widget,	frameX,	page)
	local Analog, Area, Com, LSW, Obj, Sens, subConf, txt
--	print("545 front pic2 *********************************************************************",appConfigured,frameX.x,frameX.w)
	if appConfigured then

		-- split app specific data structure into elements for better readability
		Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)

		local Key								-- loop src  tables
		for Key in pairs(Sens) do
			Sens[Key].val = Sens[Key].src:value()
		--	print("Area:",Area[Key])
			if Sens[Key].val ~= Sens[Key].old and Area[Key]~= nil then
				--print("///////////////////////////        120 Picture:  pic invalidate",Key)
				--print("///////////////////////////       ", Area[Key].x,Area[Key].y,Area[Key].w,Area[Key].h)

			--	lcd.invalidate(350, 80, 80 ,15)		-- if changed, refresh display area
				
				lcd.invalidate(Area[Key].x, Area[Key].y, Area[Key].w ,Area[Key].h/2)		-- if changed, refresh display area
				print("inv pic2  ",Area[Key].x, Area[Key].y, Area[Key].w ,Area[Key].h)
			end
			Sens[Key].old = Sens[Key].val
		end

	else
		print("567 init pic2 *********************************************************************")
		appConfigured,	data.Sens,	data.LSW,	data.Analog, data.Obj, data.Area,	data.Com, data.sensors  = init_Picture2(data.subConf, data.Com,frameX)
		
		-- split app specific data structure into elements for better readability
		Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)
	end
	return appConfigured
--	return Analog, Sens,LSW,appConfigured,Area, Com
end



local function drawPic2(modelpic,Coord)
--if al < 50 then
	local Key = "back"
	if modelpic~=nil then
			if modelpic[Key] ~= nil then
				lcd.drawBitmap(Coord[Key].x,Coord[Key].y,modelpic[Key],Coord[Key].w,Coord[Key].h)		
		--	else
			--	print("Modelpic: no background")
			end		
			Key = "mdl"
			if modelpic[Key] ~= nil then
				lcd.drawBitmap(Coord[Key].x,Coord[Key].y,modelpic[Key],Coord[Key].w,Coord[Key].h)
		--	else
			--	print("Modelpic: no model")
			end
	end
--	al = al+1
--end
	return true
end





local function drawTmr2(frameX,color,tmr1,tmr2,Coord,Area)

	lcd.color(color)
	lcd.font(FONT_XL)	

	local tmr1name = tmr1.name
	local tmr2name = tmr2.name
	
	local xTimer 	= 95		-- x pos of timer (r-align)
	local y1Timer 	= 10		-- y pos tmr1
	local y2Timer	= 78		-- y pos tmr2
	local Key = "Timer1"
	local coord = {}
--[[
	--print("---------------------------------------------------------------       170 drwTim Area1:",Area[Key])
	if Area[Key] == nil then		-- define lcd.invalidate area
		--print("*********************************      enter def Area")
		local width 	= 40			-- % value
		local height 	= 8
		

--[[
		local x 		= toCoord(xTimer-width,	frameX,"x")		-- substract width > right alignment
		local y 	 	= toCoord(y1Timer,		frameX,"y")
		local w 	 	= toCoord(width,		frameX,"w")
		local h 		= toCoord(height,		frameX,"h")
	

		local x 		= toCoord(xTimer-width-2,	frameX,"x")		-- substract width > right alignment
		local y 	 	= toCoord(y1Timer,		frameX,"y")
		local w 	 	= toCoord(width+2,		frameX,"w")
		local h 		= toCoord(height,		frameX,"h")
		Area[Key].x,Area[Key].y,Area[Key].w,Area[Key].h 	= x,y,w,h

]]
			
		
--[[
		Area[Key].x 	= math.floor(toCoord(xTimer-width,	frameX,"x")	+0,5)	-- substract width > right alignment
		Area[Key].y  	= math.floor(toCoord(y1Timer,		frameX,"y") +0,5)
		Area[Key].w  	= math.floor(toCoord(width,			frameX,"w") +0,5)
		Area[Key].h		= math.floor(toCoord(height,		frameX,"h") +0,5)

			-- alternate solution: 
	--	local x 		= xTimer-width	-- substract width > right alignment
	--	local y 	 	= y1Timer
	--	local w 	 	= width
	--	local h 		= height

		-- Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h 	= rel2abs_Area(x,y,w,h,frameX )

		Area[Key]											= initArea(Area[Key])
	--	Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h 	= rel2abs_Area(xTimer-width,  y1Timer,  width,  height,  frameX)
	Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h 	= rel2abs_Area(30,  30,  60,  15,  frameX)
	--Area[Key]	= {80,120,50,50}



		

	--	print(Key,Area[Key].x,Area[Key][2],Area[Key][3],Area[Key][4])

		Key = "Timer2"
		Area[Key] 		= initArea(Area[Key])
	--	Area[Key].x, Area[Key].y, Area[Key].w, Area[Key].h 	= rel2abs_Area(xTimer-width,  y2Timer,  width,  height,  frameX)
		
		--[[
		Area[Key].x 	= toCoord(xTimer-width,	frameX,"x")
		Area[Key].y 	= toCoord(y2Timer,		frameX,"y")
		Area[Key].w  	= toCoord(width,		frameX,"w")
		Area[Key].h		= toCoord(height,		frameX,"h")


	end
	]]

	--frame.drawText(xTimer,	y1Timer,  timer2strg(tmr1.val),  RIGHT ,	frameX)
	coord = Coord.Timer1
	lcd.drawText(coord.x,	coord.y,  timer2strg(tmr1.val),  RIGHT ,	frameX)
	

	if tmr2.val < 15 then 
		if tmr2.val < 0 then 	lcd.color(RED) 
		else 			lcd.color(YELLOW) end
	end

	coord = Coord.Timer2
	lcd.drawText(coord.x,	coord.y,  timer2strg(tmr2.val),  RIGHT ,	frameX)	
	--frame.drawText(xTimer,	y2Timer,  timer2strgM(tmr2.val),  RIGHT,	frameX)

	--local Key = "Timer1" 
	--checkFrame(Area[Key].x,Area[Key].y,Area[Key].w,Area[Key].h)
	--print("check tmr1",Area[Key].x, Area[Key].y, Area[Key].w ,Area[Key].h)

	return tmr1,tmr2,Area
end

-- **************************************************************************************
-- *************************      main function **************************
-- **************************************************************************************

-- function pnt_Picture1(frameX,	page,	layout,	theme,	touch,	evnt,	subConf,	appConfigured,	data, conf,	widget	)
local function pnt_Picture2(frameX,	page,	layout,	theme,	touch,	evnt,	appConfigured,	data, widget	)
		-- split app specific data structure into elements for better readibility
	local Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)	
	
	local tmr1=Sens["Timer1"]
	local tmr2=Sens["Timer2"]	
	
	--  ***************     "paint"     **********************
	if Com.modelpic~=nil then
				Com.modelpic.refresh = drawPic2(Com.modelpic,Com.Coord,frameX)
	end
	
	if subConf[TMRidx] then
		local colTimer = subConf[COLidx]
		Sens["Timer1"],Sens["Timer2"],Area =drawTmr2(frameX,colTimer,Sens.Timer1, Sens.Timer2,Com.Coord,Area)
	end

	
	return appConfigured

end

-- ///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--					end picture app
-- ///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

