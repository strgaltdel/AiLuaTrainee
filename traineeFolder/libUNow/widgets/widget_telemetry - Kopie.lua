
--- The lua script "Telemetry" is licensed under the 3-clause BSD license (aka "new BSD")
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


--  "Telemetry"
--  suite edition
--  Rev 1.15
--  1.Nov 2023

-- future enhancements:
-- dynamic calculation of num pages & rows per page 


local layout_T01 		= {}
local pageLayout		= {}
local dspType 
	
local sensorsTel 		= {}	
local oldTelePage 		= 0

local WWIDTH <const> 	= 27										-- width of Value refresh area
local HHEIGHT <const> 	= 10										-- height of Value refresh area


local compile = dofile("../libUNow/00 compileFlag.lua")		-- get compile / bool flag; true >> compile luas and load them ; false >> run lua code
local luac = dofile("../libUNow/class_Luac.lua")			-- load class to handle compiling / load luas

---------------
-- convert relative to display size given coordinates intoabsolute, display depend. coordinates (invalidate area)
---------------
local function rel2abs_Area(xRel,yRel,w,h,frme)

	local xAbs  	= math.floor(xRel/100*frme.w + frme.x +0.5)
	local yAbs  	= math.floor(yRel/100*frme.h + frme.y +0.5)
	local wid  		= math.floor(w/100*frme.w  +0.5)
	local heig 		= math.floor(h/100*frme.h  +0.5)
--	print("/// area calc",xAbs,yAbs,wid,heig)
	return xAbs,yAbs,wid,heig
	--return {xAbs,yAbs,wid,heig}
end



																	-- convert timer value into string hh:mm:ss
local function timer2strg(value)										
	local hour 		= math.floor(value/3600)
	local minute 	= math.floor((value-hour*3600)/60)
	local second	= value -hour*3600 -minute*60

	hour 	= string.format("%.2d", hour)	
	minute 	= string.format("%.2d", minute)
	second 	= string.format("%.2d", second)
	
	local valueStrg = hour .. ":" .. minute .. ":" .. second
	return valueStrg
end


local function timer2strg2(value)										-- convert timer value to string  (short version without hour)
	local hour 		= math.floor(value/3600)
	local minute 	= math.floor((value-hour*3600)/60)
	local second	= value -hour*3600 -minute*60

	--hour 	= string.format("%.2d", hour)	
	minute 	= string.format("%.2d", minute)
	second 	= string.format("%.2d", second)
	
	local valueStrg = minute .. ":" .. second
	return valueStrg
end



local function dumpSens(Sens)
		local Key								-- check sens table
		for Key in pairs(Sens) do
			print(Sens[Key].name,Sens[Key].pg1,Sens[Key].pg2,Sens[Key].pg3)
		end

end

local function listSL(sensList)
	for i=1,3 do
		for Key in pairs(sensList[i]) do
			print("pg,sens",i,Key)
		end
	end
end

local function listSM(sensList)
		for Key in pairs(sensList) do
			print("page dep. sens",Key)
		end
end

local function senslist(Sens)
	local Key											-- loop sens table
	local sensList ={{},{},{}}							-- pg1..pg3
	for Key in pairs(Sens) do
		if 	Sens[Key].pg1 then sensList[1][Key]=Key end	-- transformation
		if	Sens[Key].pg2 then sensList[2][Key]=Key end
		if	Sens[Key].pg3 then sensList[3][Key]=Key end
	end

	--listSL(sensList)
	--Com.sensList = sensList
	return sensList
	--return
end

local function getLcdArea(xx,yy,width, height,frameX)
--	local width 	= 25		-- % value
--	local height 	= 8
--	if align == "r" then width == width * (-1)

	local x 	= toCoord(xTimer+width,	frameX,"x")		-- substract width > right alignment
	local y  	= toCoord(y1Timer,		frameX,"y")
	local w  	= toCoord(width,		frameX,"w")
	local h  	= toCoord(height,		frameX,"h")
	return {x,y,w,h}
end

local function init_Area(Area, page, label,x,y,w,h, frameX)
--	print("126 got area table",Area,label,page,Area[page])
	if Area[page] == nil then	Area[page] = {} end
	if Area[page][label] == nil then										-- page has changed, so new lcdImval areas
		--	Area[label] = rel2abs_Area(xx, yy, WWIDTH, HHEIGHT , frameX)
		Area[page][label]																	= initArea(Area[page][label])
		Area[page][label].x, Area[page][label].y, Area[page][label].w, Area[page][label].h 	= rel2abs_Area(x,y,w,h, frameX)		
	--	print("**********************    132 create Area",label,Area[page][label].x, Area[page][label].y, Area[page][label].w, Area[page][label].h)
	end
	return Area
end

local function init_Coord(Coord, page, label,xC, yC,xU, yU, xBmp, yBmp, frameX)

	if Coord[page] == nil then	Coord[page] = {} end
	if Coord[page][label] == nil then										-- page has changed, so new lcdImval areas
		--	Area[label] = rel2abs_Area(xx, yy, WWIDTH, HHEIGHT , frameX)
		Coord[page][label]	= {}
		Coord[page][label].x, Coord[page][label].y, Coord[page][label].xU, Coord[page][label].yU, Coord[page][label].xBmp, Coord[page][label].yBmp	= xC, yC,xU, yU, xBmp, yBmp
	--	print("**********************    132 create Coord",label,Coord[page][label].x, Coord[page][label].y)
	end
	return Coord
end


-- *****************************
-- ****	layout definition	****
-- *****************************
local function rowLayout(rows,dy,Yoffset)
	local Yline  = {}	
--	print("Y Layout:" ,rows)
	if rows == 4 then				-- 4 rows max:
		Yline = {																									-- "fine definition" of row placement, display dependend, 								
			{0+Yoffset,	dy+Yoffset,	2*dy+Yoffset,	3*dy+Yoffset,	4*dy+Yoffset},			-- type X20
			{2+Yoffset,	26+Yoffset,	50+Yoffset,		74+Yoffset,		72+Yoffset	},			-- type X18
			{0+Yoffset,	dy+Yoffset,	2*dy+Yoffset,	3*dy+Yoffset, 	4*dy+Yoffset},			-- type Horus									
			}		
	
	elseif rows == 5 then
		-- 5 rows max:
		Yline = {																																	
			{0+Yoffset,	dy+Yoffset,	2*dy+Yoffset,	3*dy+Yoffset,	4*dy+Yoffset},			-- type X20
			{2+Yoffset,	18+Yoffset,	36+Yoffset,		54+Yoffset,		72+Yoffset	},			-- type X18
			{0+Yoffset,	dy+Yoffset,	2*dy+Yoffset,	3*dy+Yoffset, 	4*dy+Yoffset},			-- type Horus									
			}
	end
	return Yline
end


--local function calcTeleCoord(label,sensor,Coord,Area,frameX,layout_T01,page)					-- display telemetry values; sizing in standard 2x4 arrangement (2 cols / 4 rows)


local function calcTeleCoord(Sens,Coord,Area,frameX, layout_T01,pageLayout)					-- display telemetry values; sizing in standard 2x4 arrangement (2 cols / 4 rows)
--  print("-----------   141 was called: calcCoord, #pageLayout",#pageLayout)
	

  for page = 1,#pageLayout  do					-- loop pages
	local number_rows = {}					-- define number of rows per page
	number_rows[page] = #pageLayout[page]-1		-- determine num of rows in page

	local number_cols = 2
	local Yoffset = frameX.h * 0.04
	local bmpSize <const> = 12	
	local Yline = {}
	


	local dy = (100 / (number_rows[page] +3))				-- insert "+n" virtual lines to compress on Y axis
	Yline = rowLayout(pageLayout.rows,dy,Yoffset)			-- determine row alignment
	

		
	-- ****************************************************	
	-- *******         		calc coord				*******
	-- ****************************************************

	-- define iconsize (display dependent)
	local iconsize = {width=bmpSize, height = bmpSize}
	local bmpY=0
	if iconsize.height < 14 then
		bmpY =12-iconsize.height
	end
	
	for col = 0,number_cols-1 do	
		for row = 0,number_rows[page]-1 do

			local dx = 50														-- vertical split of columns in %

			if not(pageLayout[page][row+2][col+1] == nil) then					-- there is a telemetry value configured in layout

				local x = dx*col												-- common x position
				local y = Yline[dspType][row+1]									-- common y position
				local label = pageLayout[page][row+2][col+1]					-- get "internal" telemetry label
				local sensor=Sens[label]										-- get sensor structure (label, bitmap etc..), defined by  defineSensors(widget) in sensorlist.lua


				--  *********************************************

				local xA , yA, wA, hA 					= 0,0,0,0
				local xC, yC, xU,yU	,xBmp, yBmp			= 0,0,0,0,0,0		

				--  *************   Tab calculation    ***********
				local tmpOffset
				if x < 20 then								-- left column
					tmpOffset = layout_T01.TabL1	
				else										-- right col
					tmpOffset = layout_T01.TabR1
				end
			
				local xB_offset = tmpOffset+ sensor.alignB*frameX.w/1000						-- bmp position offset x axis
				local xV_offset = layout_T01.offTele1+tmpOffset+sensor.alignV*frameX.w/1000		-- value Offset x axis
																														-- ***************************   general x/y placement **********************************************
				local xx = x+iconsize.width+xV_offset							
				local yy = y+2
		
																											-- **********************************************************************************************	
																											-- ***************************   exception handling **********************************************

				if sensor.xh == true then	
						--print("***********************   tele 110: exception handler  tele  ******************")
																												-- **************************		
						if label == "GPS+" or label == "GPS" then												-- ******   GPS     *********	
																				-- **************************				

							y = y + (frameX.h * 0.012)	+ 8																		-- corrective y-placement
		
							local xx = 89
							local yy = y
							local yy2 = math.floor(yy+0.5+dy*0.7)
							
							Area= init_Area(Area,page,"gpsLat",  xx-WWIDTH, yy,  WWIDTH, HHEIGHT * 2.5 ,  frameX)
							Area= init_Area(Area,page,"gpsLon",  xx-WWIDTH, yy2, WWIDTH, HHEIGHT * 2.5 ,  frameX)

							local xxAbs,yyAbs  	= rel2abs_Coord(xx,y,frameX)
							local xx2Abs,yy2Abs	= rel2abs_Coord(xx,yy2,frameX)
							local xbmp, ybmp 	= rel2abs_Coord(x,y,frameX)
							

							Coord[page].gpsLat =	{
										["x"]		= 	xxAbs,
										["y"]		= 	yyAbs,
										["xU"]		= 	nil,
										["yU"]		= 	nil,
										["xBmp"]	=	xbmp,						-- 0 /nil>> no bitmap
										["yBmp"]	=	ybmp,	
										}
							Coord[page].gpsLon =	{
										["x"]		= 	xx2Abs,
										["y"]		= 	yy2Abs,
										["xU"]		= 	xxAbs,
										["yU"]		= 	yyAbs,
										["xBmp"]	=	nil,						-- 0/nil >> no bitmap
										["yBmp"]	=	nil,	
										}
										
							
							-- nsat & hdop
							if label == "GPS+" then	
							
								local xTxt = 48					-- tab for additional data
								local xxAbs,yyAbs  	= rel2abs_Coord(xTxt,	y-7,	frameX)
								local xx2Abs,yy2Abs	= rel2abs_Coord(xTxt+34,	y-7,	frameX)	
							--	local xbmp, ybmp 	= rel2abs_Coord(x,y,frameX)
								Coord[page].nSat =	{
													["x"]		= 	xxAbs,
													["y"]		= 	yyAbs,
													["xU"]		= 	xxAbs,
													["yU"]		= 	yyAbs,
													["xBmp"]	=	nil,						-- 0/nil >> no bitmap
													["yBmp"]	=	nil,	
													}
								Coord[page].hdop =	{
													["x"]		= 	xx2Abs,
													["y"]		= 	yy2Abs,
													["xU"]		= 	xxAbs,
													["yU"]		= 	yyAbs,
													["xBmp"]	=	nil,						-- 0/nil >> no bitmap
													["yBmp"]	=	nil,	
													}
								Area[page].nsat =nil									-- nil >> no invalidate
								Area[page].hdop =nil
							end								
																		
																												-- **************************																												
						elseif 	string.sub(label,1,5) == "Timer" then											-- ******   Timer   *********
																												-- **************************
							if label == "TimerX12" then
								local xx = 89
							--	local yy = y

								local xC,yC  		= rel2abs_Coord(xx,yy,frameX)
								local xBmp, yBmp 	= rel2abs_Coord(x+xB_offset,y+bmpY-1,frameX)
								local yOffs			= 0.8*dy

								Area				= 	init_Area(Area,page,label,  xx-WWIDTH, yy, WWIDTH, HHEIGHT*2.5 ,  frameX)
								Coord[page]["Timer1"]	=	{
														["x"]		= 	xC,
														["y"]		= 	yC,
														["xU"]		= 	nil,
														["yU"]		= 	nil,
														["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
														["yBmp"]	=	yBmp,	
														}

								xC,yC  				= rel2abs_Coord(xx,yy+yOffs,frameX)
								xBmp,yBmp 			= rel2abs_Coord(x+xB_offset,y+bmpY+yOffs-1,frameX)
								Coord[page]["Timer2"]	=	{
														["x"]		= 	xC,
														["y"]		= 	yC,
														["xU"]		= 	nil,
														["yU"]		= 	nil,
														["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
														["yBmp"]	=	yBmp,	
														}

							else		
								local xC,yC  		= rel2abs_Coord(xx+2,yy,frameX)
								local xBmp, yBmp 	= rel2abs_Coord(xx-1.7*WWIDTH,yy-1,frameX)
								
								Area				= 	init_Area(Area,page, label,   xx-1.5*WWIDTH, yy, WWIDTH, HHEIGHT ,  frameX)		-- standard timer entry
								Coord[page][label]	=	{
														["x"]		= 	xC,
														["y"]		= 	yC,
														["xU"]		= 	nil,
														["yU"]		= 	nil,
														["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
														["yBmp"]	=	yBmp,	
														}
							end
																												-- **************************
						elseif 	label == "TxBt" then															-- ******   Txbat   *********	

								local y_font 	= 5	
								xC,yC  			= rel2abs_Coord(xx,yy,frameX)
								xU,yU			= rel2abs_Coord(xx,yy+5,frameX)
								xBmp, yBmp 		= rel2abs_Coord(x+xB_offset,yy+bmpY,frameX)

								Area= init_Area(Area, page, label,xx-WWIDTH, yy, WWIDTH, HHEIGHT, frameX)
					--			print("-- 442  Area"," ",	Area[page][label].x, 	Area[page][label].y,	Area[page][label].w,  Area[page][label].h)
								Coord[page][label]	=	{
														["x"]		= 	xC,
														["y"]		= 	yC,
														["xU"]		= 	xU,
														["yU"]		= 	yU,
														["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
														["yBmp"]	=	yBmp,	
														}

					end
						
						
																						-- **********************************************************************************************
																						-- ***************************   standard handling **********************************************		
																						-- **********************************************************************************************		
				else

						
					--	init_Area(Area, page, label,xx-WWIDTH, yy, WWIDTH, HHEIGHT, frameX)
						local y_font 	= 5	
						xA = x+iconsize.width+xV_offset-WWIDTH
						yA = yy
						Area= init_Area(Area, page, label,xA, yA, WWIDTH, HHEIGHT, frameX)

						local xAll = x+35

						xC,	yC 		= rel2abs_Coord( xAll,	y+2,			frameX)
						xU, yU		= rel2abs_Coord( xAll, 	y+2+y_font, 	frameX)
					--	xC,	yC 		= rel2abs_Coord( x+iconsize.width+xV_offset,	y+2,			frameX)
					--	xU, yU		= rel2abs_Coord( x+iconsize.width+xV_offset, 	y+2+y_font, 	frameX)
						xBmp, yBmp 	= rel2abs_Coord( x+xB_offset, 					y+bmpY,  		frameX)

						print("411 ValCoord",label,xC, yC )
						init_Coord(Coord, page, label, xC, yC,xU, yU, xBmp, yBmp, frameX)



				end
			end
		end
	end
  end


end



local function displayTele(label,sensor,Coord,Area,frameX,theme,layout,layout_T01,demoMode,page,Sens)					-- display telemetry values; sizing in standard 2x4 arrangement (2 cols / 4 rows)

	local bmpDraw = true									
	

	local col_Value 	= theme.c_textStd
	local col_Value2 	= theme.c_textgrey1
	lcd.color(col_Value)

	lcd.color(theme.c_textStd)
	lcd.font(txtSize.std)
	local value, valueStrg

																								-- **********************************************************************************************	
																								-- ***************************   exception handling **********************************************

	if sensor.xh == true then	
			--print("***********************   tele 110: exception handler  tele  ******************")
																									-- **************************		
			if label == "GPS+" or label == "GPS" then												-- ******   GPS     *********	
				local crd = {}

				if pcall(function() crd = Coord[page]["gpsLat"]	return end) then																				-- **************************				
					local value2,valHdop,valnSat,value2Strg

					--y = y + (frameX.h * 0.012)	+ 8																		-- corrective y-placement
					if bmpDraw and sensor.bmp ~= nil then
					--	frame.drawBitmapNative(x,  y,  sensor.bmp,  frameX)
						lcd.drawBitmap(crd.xBmp,  crd.yBmp,  sensor.bmp)
				
					end
	--[[	]]
					if demoMode == true then							-- demo mode ?
							value 	= Sens["gpsLat"].testval				-- lat
							value2 	= Sens["gpsLon"].testval				-- lon
							valnSat = Sens.nSat.testval						-- nSat
							valHdop	= Sens.HDOP.testval						-- hdop

					else
							value 	= Sens["gpsLat"].val
							value2	= Sens["gpsLon"].val
							
							if label == "GPS+" then							

								valnSat = Sens["nSat"].val
								valHdop = Sens["HDOP"].val
								if valnSat == false then valnSat = 0 end
								if valHdop == false then valHdop = 0 end		
								if valnSat then			
									if valnSat > 100 then valnSat = valnSat-100 end
								end

							end
					
					end	
					if value ~=nil then
		
					-- gps coordinates
					valueStrg  = string.format("%." .. sensor.dec .. "f",value)											-- format decimals
					value2Strg = string.format("%." .. sensor.dec .. "f",value2)

					local crdlat = Coord[page]["gpsLat"]
					local crdlon = Coord[page]["gpsLon"]

					lcd.drawText(crdlat.x, crdlat.y,  	valueStrg,  RIGHT ,  frameX)
					lcd.drawText(crdlon.x, crdlon.y, 	value2Strg, RIGHT ,  frameX)


					-- nsat & hdop
					if label == "GPS+" and valnSat then	
						lcd.font(txtSize.sml)
						valueStrg  = string.format("%." .. Sens.nSat.dec .. "f",valnSat)								-- format decimals
						value2Strg = string.format("%." .. Sens.HDOP.dec .. "f",valHdop)
					
						local	nsat = Coord[page]["nSat"]
						local 	hdop = Coord[page]["hdop"]

						lcd.color(col_Value2)
						lcd.drawText(nsat.x, 		nsat.y, "nSat: ",  		RIGHT)
						lcd.drawText(hdop.x, 		hdop.y, "hDop: ",  		RIGHT)
						
						lcd.color(col_Value)
						lcd.drawText(nsat.x,		nsat.y,  valueStrg,  		LEFT )
						lcd.drawText(hdop.x, 		hdop.y,  value2Strg,		LEFT)
					end	
				
				  end
				else

				end
			elseif	string.sub(label,1,5) == "Timer"  then	

				if label == "TimerX12" then
					local crd = {}
					local value2,value2Strg
					local Tmr1 = Sens.Timer1
					local Tmr2 = Sens.Timer2

					if pcall(function() crd  = Coord[page]["Timer1"] return end ) then			-- local coordinate struct
						local crd2 = Coord[page]["Timer2"]			-- local coordinate struct


						lcd.drawBitmap(crd.xBmp,  	crd.yBmp, 	Tmr1.bmp)
						lcd.drawBitmap(crd2.xBmp,  	crd2.yBmp,  Tmr2.bmp)

						if demoMode == true then																-- demo mode ?
							value 	= Tmr1.testval	
							value2  = Tmr2.testval	
						else
							value 		= Tmr1.val 	
							value2		= Tmr2.val 			
						end
			
						valueStrg  = timer2strg(value)
						value2Strg = timer2strg(value2)

						lcd.drawText(crd.x, 	crd.y,   	valueStrg, 	RIGHT )		-- print value
						lcd.drawText(crd2.x, 	crd2.y,  	value2Strg, RIGHT )		-- print value
					else
							-- error pcall
					end


				else
					local timer = label

					local crd = Coord[page][timer]			-- local coordinate struct
					if bmpDraw and sensor.bmp ~= nil then	
							lcd.drawBitmap(crd.xBmp,  crd.yBmp,   sensor.bmp)		
					end

					if demoMode == true then																-- demo mode ?
						value = sensor.testval	
					else
						value 		= sensor.val 				
						valueStrg = timer2strg(value)
					end
	
					lcd.drawText(crd.x, crd.y,  valueStrg, RIGHT )		-- print value

				end		-- end timer

			elseif	label == "TxBt" then	
				local crd = Coord[page][label]			-- local coordinate struct
				if bmpDraw and sensor.bmp ~= nil then	
					lcd.drawBitmap(crd.xBmp,  crd.yBmp,   sensor.bmp)		
				end

				if demoMode == true then																-- demo mode ?
					value = sensor.testval	
				else
					value 		= sensor.val 							
				end

				if value == nil then value =0 end
				if value ~= false then

					valueStrg = string.format("%." .. sensor.dec .. "f",value)							-- format decimals
					lcd.drawText(crd.x, crd.y,  valueStrg, RIGHT)		-- print value
					
					--local y_font = 5																	-- print Unit			
					tUnit = sensor.testUnit
					lcd.font(txtSize.Xsml)
					lcd.color(theme.c_textgrey1)
					-- unit
					lcd.drawText(crd.xU, crd.yU,   tUnit, LEFT )
				end


			end					-- end exception handling		
								
			
																			-- **********************************************************************************************
																			-- ***************************   standard handling **********************************************		
																			-- **********************************************************************************************		
	else
		--print("601 page,label",page,label)
		local crd = {}
		if pcall( function() crd = Coord[page][label] return end) then
		
				lcd.drawBitmap(crd.xBmp,  crd.yBmp,   sensor.bmp)		

			
			if demoMode == true then																-- demo mode ?
				value = sensor.testval	
			else
				value 		= sensor.val 				-- better readable
			end
			
			if value == nil then value =0 end
			
			if value ~= false then
				valueStrg = string.format("%." .. sensor.dec .. "f",value)							-- format decimals

				lcd.drawText(crd.x, crd.y,  valueStrg, TEXT_RIGHT ,  frameX)		-- print value
						
				tUnit = sensor.testUnit
				lcd.font(txtSize.Xsml)
				lcd.color(theme.c_textgrey1)
				-- unit
				lcd.drawText(crd.xU, crd.yU,   tUnit, TEXT_LEFT ,  frameX)
			end
		else
			print("628 error coordinates (on 1st run OK)",page,label)
			-- nil on 1st run
		end
	end
	return sensor
end




local function getSensFromEntry(entry,Sens,sensorsCat,_pg1,_pg2,_pg3,page)
			if entry ~= nil then
				if Sens[entry] == nil then
					Sens[entry] 		= sensorsCat[entry]
				--	Sens[entry].x		= 0
				--	Sens[entry].y		= 0
					Sens[entry].old		= nil					-- last value
					Sens[entry].val		= 0						-- actual value
					Sens[entry].pg1		= _pg1					-- bool: true if displayed in page
					Sens[entry].pg2		= _pg2
					Sens[entry].pg3		= _pg3
					
					
				else
					if		page == 1 then Sens[entry].pg1 = true
					elseif	page == 2 then Sens[entry].pg2 = true
					else 	Sens[entry].pg3 = true	
					end
				end
			end	
	return Sens		
end



-- *********************************************************
-- ****	shrink global sensor list to sensors requested	****
-- *********************************************************
local function getActiveSensors(pageLayout,display)

	local page
	local line
	local entry_a
	local entry_b
	
	local Sens = {}
	local LSW = {}

	local sensorsCat	= {}	
	
	local pathLookup ={
		"X20/",
		"X18/"
		}
		
	local _pg1 = false
	local _pg2 = false
	local _pg3 = false

	sensorsCat 	= defineSensors()				-- read complete sensor catalog
	
	local sensorsTmp	= {}
	for page = 1,#pageLayout do									-- loop number of telemetry pages
	
		_pg1 = false
		_pg2 = false
		_pg3 = false
		if 		page ==1 then 	_pg1 = true 					-- "mark" actual page
		elseif	page ==2 then 	_pg2 = true 
		else	_pg3 = true
		end
		
		for line = 2,#pageLayout[page] do						-- offset 1 for header !
			if pageLayout[page][line][1] ~= nil then
				entry_a = pageLayout[page][line][1]				-- "left column" sensor 
			end
			if pageLayout[page][line][2] ~= nil then
				entry_b = pageLayout[page][line][2]				-- "right column" sensor 
			end
			
			if page == 1 then _pg1 = true end
			sensorsTmp[entry_a] 	= sensorsCat[entry_a]		-- get 1st col sensor		
			sensorsTmp[entry_b] 	= sensorsCat[entry_b]		-- get 2nd col sensor

			sensorsTmp[entry_a].bmp = lcd.loadBitmap(sensorsCat[entry_a].path .. pathLookup[display] .. sensorsCat[entry_a].icon)	
			sensorsTmp[entry_b].bmp = lcd.loadBitmap(sensorsCat[entry_b].path .. pathLookup[display] .. sensorsCat[entry_b].icon)



			
			--print("***************  run sens",entry_a,entry_b,Sens[entry_a],Sens[entry_a])
			Sens[entry_a] = getSensFromEntry(entry_a,sensorsTmp[entry_a] ,sensorsCat,_pg1,_pg2,_pg3,page)	-- fill additional data in case "nil" (1st run or new page)	
			Sens[entry_b] = getSensFromEntry(entry_b,sensorsTmp[entry_b] ,sensorsCat,_pg1,_pg2,_pg3,page)

			if string.sub(entry_a,1,3) == "GPS" or string.sub(entry_a,1,3) == "GPS" then		-- exception GPS >> get sub entries too
				sensorsTmp["gpsLat"] = sensorsCat["gpsLat"]
				sensorsTmp["gpsLon"] = sensorsCat["gpsLon"]
				sensorsTmp["nSat"] 	 = sensorsCat["nSat"]				
				sensorsTmp["HDOP"]   = sensorsCat["HDOP"]		

				-- we'll ve to extend structure with invalidate area for each page !!
				Sens["gpsLat"]	= getSensFromEntry("gpsLat",	sensorsTmp["gpsLat"] ,	sensorsCat,_pg1,_pg2,_pg3,page)
				Sens["gpsLon"] 	= getSensFromEntry("gpsLon",	sensorsTmp["gpsLon"] ,	sensorsCat,_pg1,_pg2,_pg3,page)
				Sens["nSat"] 	= getSensFromEntry("nSat",		sensorsTmp["nSat"] ,	sensorsCat,_pg1,_pg2,_pg3,page)
				Sens["HDOP"] 	= getSensFromEntry("HDOP",		sensorsTmp["HDOP"] ,	sensorsCat,_pg1,_pg2,_pg3,page)
				
				print("-- 1136",Sens["gpsLat"].options,Sens["gpsLon"].options,Sens["nSat"].name)


			elseif entry_a == "TimerX12" or enty_b =="TimerX12" then

				print("***************************   generate TimerX12")
				sensorsTmp["Timer1"] 	= sensorsCat["Timer1"]
				sensorsTmp["Timer2"] 	= sensorsCat["Timer2"]

				Sens["Timer1"]			= getSensFromEntry("Timer1",	sensorsTmp["Timer1"] ,	sensorsCat,_pg1,_pg2,_pg3,page)
				Sens["Timer2"] 			= getSensFromEntry("Timer2",	sensorsTmp["Timer2"] ,	sensorsCat,_pg1,_pg2,_pg3,page)
				Sens["Timer1"].bmp 		= lcd.loadBitmap(sensorsTmp["Timer1"].path .. pathLookup[display] .. sensorsTmp["Timer1"].icon)	
				Sens["Timer2"].bmp 		= lcd.loadBitmap(sensorsTmp["Timer2"].path .. pathLookup[display] .. sensorsTmp["Timer2"].icon)
			end
		end
	end
		
	--	dumpSens(Sens)					-- check sens table
		
	-- ensure these sensors are loaded under all circumstances
	sensorsTmp["TimerFR"] 		= sensorsCat["TimerFR"]			
	sensorsTmp["TimerFR"].bmp 	= lcd.loadBitmap(sensorsCat["TimerFR"].path .. pathLookup[display] .. sensorsCat["TimerFR"].icon)	
	
	return Sens,LSW,sensorsTmp
end




-- **************************************************************************************************
-- *************************    called on very first run / "init"  app     **************************
-- **************************************************************************************************
local function init_tele(widget,sensorSet,frameX,layout_T01)		
	local Analog 	= {}
	local Area		= {{},{},{}}	-- 3 pages
	local Com 		= {}	
	local Coord		= {{},{},{}}	-- 3 pages
	local Obj		= {}	

	print("******************************************   init tele start  333333333333333333333333333333333333333333333333333333")
	
	--loaded_chunk = assert(loadfile("../libUNow/widgets/telemetry/value_sets.lua"))			-- different sets/suites of telemetry values
	loaded_chunk = luac:loaded_chunk("../libUNow/widgets/telemetry/value_sets.lua",widget.compile)
	loaded_chunk()


	--loaded_chunk = assert(loadfile("../libUNow/widgets/tele_global/sensorlist.lua"))			-- special widget layout parameters , x/display dependent
	loaded_chunk = luac:loaded_chunk("../libUNow/widgets/tele_global/sensorlist.lua",widget.compile)
	loaded_chunk()

	--loaded_chunk = assert(loadfile("../libUNow/widgets/telemetry/tele_layout.lua"))			-- special widget layout parameters , x/display dependent
	loaded_chunk = luac:loaded_chunk("../libUNow/widgets/telemetry/tele_layout.lua",widget.compile)
	loaded_chunk()
		
	local sensors = {}	



	local Com = {	["pageLayout"]	= getValueSet(sensorSet),										-- read layout from value_sets.lua (global)
					["pageOld"] 	= 1
					}

	local Sens,LSW,sensors 	= getActiveSensors(Com.pageLayout,widget.display)						-- extract only those sensors we need to reduce mem load (bitmaps!)

	local sensList = senslist(Sens)	
	
	Com.sensList = senslist(Sens)	

	calcTeleCoord	(Sens,  Coord,Area, frameX,layout_T01, Com.pageLayout)

	collectgarbage("collect")																		-- garbage collection

	return true, Sens, LSW, Analog, Obj, Area, Com, sensors, Coord
end



-- debug purpose
function tstobj(Com)
	print ("627 *****************     check ********  ",Com.pageLayout.rows)
end



-- *********************************************************
-- ****				background handler					****
-- ****			(typically aquires data)				****
-- *********************************************************

function front_tele( data,	appConfigured,	widget,	frameX,	page)
	local Analog, Area, Com, LSW, Obj, Sens, subConf, txt			
			
	if appConfigured then
		Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt, Coord = dataSplit(data)  -- split app specific data structure into elements for better readability

		local sensList = Com.sensList[page]
		--listSM(sensList)

		local Key	

		for Key in pairs(sensList) do

--[[
			if Key == "Dist" or Key == "CConN" then
				Sens[Key].val=Sens[Key].val+0.1
				if Sens[Key].val > 30 then 
					Sens[Key].val = 0
				end
			else
]]
				-- read value
				if Key ~= "GPS+" and Key ~= "TimerX12" then								-- prevent exceptions 
					if pcall(function() Sens[Key].val = Sens[Key].src:value() return end) then
				--		print("front sens trying read",Key,Sens[Key].val)
					else
						print ("!!!!!!!!!!   tele 661: Sensor reading failed:",Key )
						Sens[Key].val = 0
					end	
					
				end
--			end
			-- invalidate on demand
			if Sens[Key].val ~= Sens[Key].old then
				pcall (function () 	lcd.invalidate(Area[page][Key].x, Area[page][Key].y, Area[page][Key].w ,Area[page][Key].h) end)
			end

			Sens[Key].old = Sens[Key].val																		-- store as old value
		
		end
			


		
	else	
		dspType = evaluate_display()			-- kind of display		
		local sensorSet = data.subConf[2]

		layout_T01 =	{													-- X18
				["type"] 		=	"X18",	
			-- offsets
				["offTele1"] 	= 	27,					-- offset telemetry values (right alignment)
				["TabL1"] 		= 	1,					-- tabulator offset left value column (%)
				["TabR1"] 		= 	4,					-- tabulator offset right value column (%)
				}

		appConfigured,	data.Sens, data.LSW, data.Analog, data.Obj, data.Area, data.Com, data.sensors , data.Coord		= init_tele(widget,sensorSet,frameX,layout_T01)	-- call one time function		
	end
	return appConfigured
end



local function drawTelePage(Sens, Com, data,frameX, pageLayout, layout, theme, layout_T01, page, newpage, demoMode)
	
	Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)

	local number_cols 	= 2
	local number_rows 	= {}														-- define number of rows per page
	local numRows 		= #pageLayout[page]-1										-- determine num of rows in page
--[[
	for i = 1,#pageLayout  do													-- loop pages
		number_rows[i] = #pageLayout[i]-1										-- determine num of rows in page
	end
]]
	
	for col = 0,number_cols-1 do	
--		for row = 0,number_rows[page]-1 do
		
		for row = 0,numRows-1 do
	--		print("row",row,numRows)
			if not(pageLayout[page][row+2][col+1] == nil) then					-- there is a telemetry value configured in layout
	
				local tmp = pageLayout[page][row+2][col+1]						-- get "internal" telemetry label
				local sensorTmp=Sens[tmp]										-- get sensor structure (label, bitmap etc..), defined by  defineSensors(widget) in sensorlist.lua
	
				Sens[tmp]= displayTele		(tmp,sensorTmp,Coord, Area, frameX,theme,layout,layout_T01,demoMode,page,Sens)
			end
		end
	end
	--oldTelePage = page


end


-- **************************************************************************************
-- *************************      specific Tele draw functions **************************
-- **************************************************************************************

function pnt_telemetry(frameX,	page,	layout,	theme,	touch,	evnt,	appConfigured,	data,	widget)
	-- split app specific data structure into elements for better readibility
	local Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)
	local pageLayout = Com.pageLayout
	local newpage = false

	if page ~= Com.pageOld then newpage = true end 
	Com.pageOld = page

	if page > #pageLayout then 
		page = 1
	end


	-- draw header 
	--drawBackground(frameX,theme)
	drawBackground_DBlue(frameX,theme)			-- dark blue background
	drawHeader(pageLayout[page][1][1],frameX,theme)

	drawTelePage(Sens, Com, data, frameX,pageLayout,layout, theme, layout_T01, page, newpage,subConf[1])

	return appConfigured
end

