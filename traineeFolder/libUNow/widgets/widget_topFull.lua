--- The lua script "Topbar Full" is licensed under the 3-clause BSD license (aka "new BSD")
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


--  "Topbar Full"
--  suite edition
--  Rev 1.15
--  1.Nov 2023

-- local dispType = "x18"


local TOPSTATUS <const> 	= true
local TOPSAFETY <const> 	= true
local TOPTEXT <const> 		= true
local TOPBAT <const> 		= true
local TOPREC <const>		= true


-- *************************         load libs                 ***********************
-- loaded_chunk = assert(loadfile("../libUnow/lib_Topwidget.lua"))
-- loaded_chunk()

local compile = dofile("../libUNow/00 compileFlag.lua")		-- get compile / bool flag; true >> compile luas and load them ; false >> run lua code
local luac = dofile("../libUNow/class_Luac.lua")			-- load class to handle compiling / load luas

local top = luac:loadClass("../libUnow/class_Top.lua",compile)	-- init class top

--top = dofile( luac )			-- load class "top"



--[[]]
--local top = dofile("../libUnow/class_Top.lua")			-- load class "top"




local Sens = {}
local LSW = {}




---------------
-- convert relative to display size given coordinates into absolute, display depend. coordinates
---------------
local function rel2abs(xRel,yRel,frme)
	xAbs  	= round(xRel/100*frme.w + frme.x)
	yAbs  	= round(yRel/100*frme.h + frme.y)
	return xAbs,yAbs
end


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




-- *********************************************************
-- ****	shrink global sensor list to sensors requested	****
-- *********************************************************
local function getTopActiveSensors(widget,frme,subConf)
	local sensorsCat = defineSensors(widget)
	
	local Sens =	{
--[[	
		-- sim test purpose 
		["rssi"] 			= 	{name = "rssi",				src= system.getSource({name = "Rudder",		category = CATEGORY_ANALOG}), 	old=nil, val=0,	x=0,	y=0,	bmp=sensorsCat.rssi.path..sensorsCat.rssi.icon},
		["VFR"] 			=	{name = "VFR",				src= system.getSource({name = "Throttle",	category = CATEGORY_ANALOG}),	old=nil, val=0},
		["TxBt"] 			= 	{name = "TxBt",				src= system.getSource({name = "Aileron",	category = CATEGORY_ANALOG}),	old=nil, val=1,	x=0,	y=0	},
		["RxBt"] 			=	{name = "RxBt",				src= system.getSource({name = "Elevator",	category = CATEGORY_ANALOG}), 	old=nil, val=1,	x=0,	y=0	},	
]]
--[[	]]	
		["rssi"] 			= 	{name = "rssi",				src= sensorsCat.rssi.src, 		old=nil, val=1, 	x=0,	y=0,	bmp=sensorsCat.rssi.path..sensorsCat.rssi.icon},
		["VFR"] 			=	{name = "VFR",				src= sensorsCat.VFR.src, 		old=nil, val=1,		x=0,	y=0	},
		["TxBt"] 			= 	{name = "TxBt",				src= sensorsCat.TxBt.src, 		old=nil, val=1,		x=0,	y=0	},
		["RxBt"] 			=	{name = "RxBt",				src= sensorsCat.RxBt.src,	 	old=nil, val=1,		x=0,	y=0	},	

		}
	
	local LSW =	{
		["lsTop"]			=	{name = "lsTop",			src=subConf[1], 	old=nil, val=1,	x=0,	y=0	},
		["lsMotSafe"]		=	{name = "lsMotSafe",		src=subConf[6], 	old=nil, val=1,	x=0,	y=0	},
		["lsMotPreArmed"]	=	{name = "lsMotPreArmed",	src=subConf[7], 	old=nil, val=1,	x=0,	y=0	},
		["lsMotRunning"]	=	{name = "lsMotRunning",		src=subConf[8], 	old=nil, val=1,	x=0,	y=0	},	
		["lsBot"]			=	{name = "lsBot",			src=subConf[3], 	old=nil, val=1,	x=0,	y=0	},		
		}

	local Refresh = {
		["Status"] 	= true,
		["Safe"] 	= true,
		["Bat"] 	= true,
		["Name"] 	= true,
		["Rec"] 	= true,
		}

	print("top 89 getsens",Sens.rssi.val,Sens.VFR.val)
	print("val:",Sens.rssi.src:value())
	print("val:",Sens.VFR.src:value())
	return Sens,LSW,Refresh
end


local function calcTeleCoord(Sens,Coord,Area,frameX, wLayout, layout,pageLayout,dispType)	
--	print("-- top 130 start")
	local xx
	local Y1 = 5																		-- define line 1 and line2 Y-Position (%)
	local Y2 = 50
	local Yoffset = 2		

	local xBmp,yBmp 		= 0,0
	local xTxt, yTxt,yTxt2 	= "","",""
	local xU, yU			= 0,0



	local lkUpDisp = {}

		--x20
	lkUpDisp[1] =
		{
		["yLsTop"] 		= 6,			-- y placement lsw bmp top
		["yLsBot"] 		= 33,			-- y placement lsw bmp bottom	
		["xLSW"]		= -4 ,			-- x-correct LSW label
		["ySfty"]		= -3,			-- y-correct safety status
		["xRssiBmp"]	= -20,			-- x-correct RSSI bmp
		}

	-- x18
	lkUpDisp[2] =
		{
		["yLsTop"] 		= 6,			-- y placement lsw bmp top
		["yLsBot"] 		= 22,			-- y placement lsw bmp bottom		
		["xLSW"]		= -3.5,			-- x-correct lsw label
		["ySfty"]		= 0,			-- y-correct safety status
		["xRssiBmp"]	= 0,			-- x-correct RSSI bmp
		}
		
--	dispType = 2
	
--	print("idx",dispType)
--	print("///////////////////////////////////////////////////////////////////////////",	lkUpDisp[dispType].yLsTop)
	-- _______________________________________________________________________________________________________


	-- ******************************
	-- *****	top_status:		*****
	-- ******************************
	xx= wLayout.topX1
	local rectHeight = 50-Y1					-- height in %
					-- lstop
	local label = "lsTop"
	local xAlign = lkUpDisp[dispType].xLSW
	print(">>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>   ",xAlign)
	xTxt,yTxt = rel2abs_Coord(xx+xAlign, Yoffset+rectHeight*0.3, frameX)
	xBmp = xx -wLayout.width01 /2

	yBmp = lkUpDisp[dispType].yLsTop
	

	--xTxt = Min(xTxt, xBmp)
	--yTxt = Min(yTxt, yBmp)

	Coord[label] =	{
		["x"]		= 	xTxt,
		["y"]		= 	yTxt,
		["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
		["yBmp"]	=	yBmp,	
		}

	-- init_Area(Area, label, false,xx, Yoffset, wLayout.width01, rectHeight, frameX)
	init_Area(Area, label, false,0, Yoffset, wLayout.width01, rectHeight, frameX)


					--ls bottom
	label = "lsBot"
	--xTxt = Min(xTxt, xBmp)
	--yTxt = Min(yTxt, yBmp)
	init_Area(Area, label, false,0, Yoffset+Y2, wLayout.width01, rectHeight, frameX)
	xTxt,yTxt = rel2abs_Coord(xx+xAlign,Yoffset+Y2+rectHeight*0.3, frameX	)		-- yPos 2
	yBmp = lkUpDisp[dispType].yLsBot

	Coord[label] =	{
		["x"]		= 	xTxt,
		["y"]		= 	yTxt,
		["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
		["yBmp"]	=	yBmp,	
		}
	-- _______________________________________________________________________________________________________


					--ls SAFE

	xx = wLayout.topX2
	local xSf = 80
	local ySf = 6
	label = "lsMotSafe"
	init_Area(Area, label, false,xSf, ySf, wLayout.width02, 100, frameX)
	xTxt,yTxt 	= rel2abs_Coord(xx,15, frameX	)		
	--xTxt,yTxt2	= rel2abs_Coord(xx,30, frameX	)
	--print("---149 calcCoord nWidth",xTxt,wLayout.width02)
	xBmp,yBmp 	= rel2abs_Coord(xx -wLayout.width02 /2,22, frameX	)
	--yBmp = 22
	Coord[label] =	{
		["x"]		= 	xTxt,
		["y"]		= 	yTxt,
		["y2"]		= 	yTxt2,
		["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
		["yBmp"]	=	yBmp+lkUpDisp[dispType].ySfty,	
		}

	Area.lsMotPreArmed 	= Area.lsMotSafe
	Area.lsMotRunning 	= Area.lsMotSafe 


	-- _______________________________________________________________________________________________________

					-- topText / modelname
	xx = wLayout.topX4
	label = "topText"
	init_Area(Area, label, false,xx, 0, 25, 96, frameX)
	xTxt,yTxt 	= rel2abs_Coord(xx,Yoffset+Y1+10, frameX	)	

	--yBmp = 22
	Coord[label] =	{
		["x"]		= 	xTxt,
		["y"]		= 	yTxt,
		}
	


	-- _______________________________________________________________________________________________________

					-- BatV
		xx = wLayout.topX5



		local batWid 	= 6
		local bathgt	= 90
		local offsTx 	= -0.7
		local offsRx 	= 15.5
		local xTX 		= xx + 2.9
		local xRX 		= xx + offsRx


		if dispType == 1 then		-- X20
			trim ={
				yOff	=	  0,
				yDelta 	=	 -1,
				xTxt1	=	  2,
			}
		else						-- X18
			trim ={
				yOff	=	 12,
				yDelta 	=	 -4,
				xTxt1	=	0.5,
			}		
		end

		local yTX = Y1+trim.yOff 
		local numW = 15				-- width of display element

		print("*******************   246 xx",xx)

		label = "TxBt"
			init_Area(Area, label, false,xTX-numW, 0, numW, 100, frameX)
			xTxt,yTxt 	= rel2abs_Coord(xTX,		yTX, 						frameX	)	
	--		xBmp,yBmp 	= rel2abs_Coord(xx+ 2.5,	trim.yOff +5, 				frameX	)
			xBmp,yBmp 	= rel2abs_Coord(xx+ 2.7,	trim.yOff +5, 				frameX	)
			xU,yU 		= rel2abs_Coord(xTX-1,		Y2+trim.yOff+trim.yDelta, 	frameX	)			--"subtitle"
			Coord[label] =	{
				["x"]		= 	xTxt,
				["y"]		= 	yTxt ,
				["xU"]		= 	xU,
				["yU"]		= 	yU,
				["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
				["yBmp"]	=	yBmp,	
				}
		print("-------  262 ",Coord[label].xBmp)

		label = "RxBt"
			init_Area(Area, label, false,xRX-numW, 0, numW, 100, frameX)
			xTxt,yTxt 	= rel2abs_Coord(xRX,				yTX, 						frameX	)	
			xBmp,yBmp 	= rel2abs_Coord(xx+ 7,			trim.yOff +5, 				frameX	)
			xU,yU 		= rel2abs_Coord(xx+15+trim.xTxt1,	Y2+trim.yOff+trim.yDelta, 	frameX	)			--"subtitle"
			Coord[label] =	{
				["x"]		= 	xTxt,
				["y"]		= 	yTxt ,
				["xU"]		= 	xU,
				["yU"]		= 	yU,
				["xBmp"]	=	xBmp,						-- 0/nil >> no bitmap
				["yBmp"]	=	yBmp,	
				}





	-- _______________________________________________________________________________________________________

					-- rec strenght
		xx = wLayout.topX6

		local yTxt1, yTxt2 
		yTxt1 = Yoffset+Y1+(Y2-Y1)/255
		yTxt2 = Yoffset+Y2+4+(Y2-Y1)/255
		
		local offsVFR = 2
		local offsBMP = -0.5
		local offsRSSI = 15
		
		local trim = {}
		if dispType == 1 then			-- x20
			trim ={
				vfr 	=    4,
				bmp 	=	 8,
				rssi 	=   18,
				yDelta =    -1,
			}
			xx = wLayout.topX6+5
		else								-- x18
			trim ={
				vfr 	=   4,
				bmp 	=   4,
				rssi 	=  18,
				yDelta 	=   8,
			}
		end
	
		local x_vfr			= xx+trim.vfr
		local y_vfr 		= 1
		local x_rssi		= xx+trim.rssi
		local y_rssi 		= 1
		local nWidth	= 15


		label = "rssi"
		show = true
		init_Area(Area, label, false, x_rssi-15, 1, nWidth, 97, frameX)
		xTxt,yTxt 	= rel2abs_Coord(x_rssi,				Y1, 				frameX	)	
		xBmp,yBmp 	= rel2abs_Coord(xx+trim.bmp,		Y1 + Yoffset, 		frameX	)
		xU,yU 		= rel2abs_Coord(xx +trim.rssi -1,	87 + trim.yDelta, 	frameX	)	--"subtitle"
		Coord[label] =	{
			["x"]		= 	xTxt,
			["y"]		= 	yTxt ,
			["xU"]		= 	xU,
			["yU"]		= 	yU,
			["xBmp"]	=	xBmp+lkUpDisp[dispType].xRssiBmp,						-- 0/nil >> no bitmap
			["yBmp"]	=	yBmp,	
			}


		label = "VFR"
		init_Area(Area, label, false, x_vfr-8, 1, 14, 97, frameX)
		xTxt,yTxt 	= rel2abs_Coord(x_vfr,				Y1, 				frameX	)	
		xU,yU 		= rel2abs_Coord(xx +trim.vfr -1,	87 + trim.yDelta, 	frameX	)	--"subtitle"
		Coord[label] =	{
			["x"]		= 	xTxt,
			["y"]		= 	yTxt ,
			["xU"]		= 	xU,
			["yU"]		= 	yU,
			}

--	print("-- top 175 end")
end



-- *********************************************************
-- ****				one time init at start				****
-- ****		at minimum determine needed sources			****
-- *********************************************************

local function init_TopFull(widget,frameX,subConf,Y1,Y2,Yoffset)

	local dispType = widget.display
	local txType = "X18/"

	if dispType == 1 then
		txType = "X20/"
	end

	local bmpPath = "/images/".. txType.."3 buttons/"

	local Sens,LSW,Refresh = getTopActiveSensors(widget,frameX,subConf,Y1,Y2,Yoffset)	
	local Analog	= {}	-- not used
	local Area		= {}
	local Coord 	= {}

	local Com 		= {
					["bmp"] = {}
						}
--[[	 Com 		= {
						["TOP_SafetyTime"]	= 0,
						bmp.but1_green		= lcd.loadBitmap(bmpPath .. "x18_1345_green") ,
						bmp.but1_green		= lcd.loadBitmap(bmpPath .. "x18_1345_grey"),
					  }	
					  ]]
	local Obj		= {}	-- not used
	local sensors	= {}	-- not used

	Com.TOP_SafetyTime 	= 0
--	Com.bmp.but1_green	= lcd.loadBitmap(bmpPath .. "x18_4513_green.png")
--	Com.bmp.but1_grey	= lcd.loadBitmap(bmpPath .. "x18_4513_grey.png")
--	Com.bmp.but2_green	= lcd.loadBitmap(bmpPath .. "x18_4530_green.png")
--	Com.bmp.but2_ylw	= lcd.loadBitmap(bmpPath .. "x18_4530_ylw.png")
--	Com.bmp.but2_red	= lcd.loadBitmap(bmpPath .. "x18_4530_red.png")

	Com.bmp.but1_green	= lcd.loadBitmap(bmpPath .. "sml_green.png")
	Com.bmp.but1_grey	= lcd.loadBitmap(bmpPath .. "sml_grey.png")

	Com.bmp.but2_green	= lcd.loadBitmap(bmpPath .. "safe.png")
	Com.bmp.but2_ylw	= lcd.loadBitmap(bmpPath .. "armed.png")
	Com.bmp.but2_alarm	= lcd.loadBitmap(bmpPath .. "alarm.png")
	Com.bmp.but2_alarm2	= lcd.loadBitmap(bmpPath .. "alarm2.png")
	Com.bmp.but2_run	= lcd.loadBitmap(bmpPath .. "running.png")

	bmpPath = "/images/".. txType.."2 pics/"
	--[[
	local Com.bmp.bat = {
	Com.bmp.batFull		= lcd.loadBitmap(bmpPath .. "BatB1.png")
	Com.bmp.batNorm		= lcd.loadBitmap(bmpPath .. "BatB1.png")
	Com.bmp.batLess		= lcd.loadBitmap(bmpPath .. "BatB1.png")
	Com.bmp.batEmpty	= lcd.loadBitmap(bmpPath .. "BatB4.png")
						}
						]]
	Com.bmp.bat = {
						lcd.loadBitmap(bmpPath .. "BattB1.png"),
						lcd.loadBitmap(bmpPath .. "BattB2.png"),
						lcd.loadBitmap(bmpPath .. "BattB3.png"),
						lcd.loadBitmap(bmpPath .. "BattB4.png")
					}


	print("-------------------------------------------------------    -211 init ",LSW.lsTop.name)

	calcTeleCoord	(Sens,  Coord,Area, frameX,widget.layout,layout_T01, Com.pageLayout, widget.display)						-- definition of refresh / lcd.invalidate areas, depending on changed source value
	print(" //// 217 pnt top",Coord.lsTop.x)
	collectgarbage("collect")	

	return true, Sens, LSW, Analog, Obj, Coord, Area, Com, sensors,Refresh





end

local function checkRefresh(Sens,LSW)
	--print("checkref")
	local refresh = {
		["Status"] 	= true,
		["Safe"] 	= true,
		["Bat"] 	= true,
		["Name"] 	= true,
		["Rec"] 	= true,
		}

	if LSW.lsTop.val == LSW.lsTop.old and LSW.lsBot.val == LSW.lsBot.old then refresh.Status = false end

	if Sens.RxBt.val == Sens.RxBt.old and Sens.TxBt.val == Sens.TxBt.old then refresh.Bat = false end
	--print("142 lsw safe",LSW.lsMotSafe.val,LSW.lsMotSafe.old)
	if Sens.rssi.val == Sens.rssi.old and Sens.VFR.val == Sens.VFR.old then refresh.Rec = false end
	--print("143 lsw safe",LSW.lsMotSafe.val,LSW.lsMotSafe.old)
	if LSW.lsMotSafe.val == LSW.lsMotSafe.old and LSW.lsMotPreArmed.val == LSW.lsMotPreArmed.old and LSW.lsMotRunning.val == LSW.lsMotRunning.old then refresh.Safe = false end
--	print("144 lsw safe",LSW.lsMotSafe.val,LSW.lsMotSafe.old,refresh.Safe)

	local Key
	for Key in pairs(Sens) do
		Sens[Key].old = Sens[Key].val
	end

	for Key in pairs(LSW) do
		LSW[Key].old = LSW[Key].val
	end
	return refresh
end

local function getBoolLSW( inValue )
	if inValue > 0 then
		return true
	else
		--return true			-- tests only
		return false
	end

end
-- *********************************************************
-- ****				background handler					****lcd.invalidate init_Area
-- ****			(typically aquires data)				****
-- *********************************************************

function front_topfull(data,	appConfigured,	widget,	frameX)
	--print("/////////////////////////////////   top front  262 ",appConfigured)
	local Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt

  	if appConfigured then
		local Key								-- loop src  tables
		-- split app specific data structure into elements for better readability
		Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)

		for Key in pairs(Sens) do
			Sens[Key].val = Sens[Key].src:value()
			--if Key == "TxBt" then print("   148 Tele sens:",Key,LSW[Key].val) end
			if Sens[Key].val ~= Sens[Key].old and  Area[Key] ~= nil then
		--		print("///////////////////////////      TOP 130:  ", Key,Sens[Key].val ,Area[Key].x,Area[Key].y,Area[Key].w,Area[Key].h)
				lcd.invalidate(Area[Key].x, Area[Key].y, Area[Key].w ,Area[Key].h)		-- if changed, refresh display area
			end

	--		Sens[Key].old = Sens[Key].val
		end

		for Key in pairs(LSW) do
			--LSW[Key].val = LSW[Key].src:value()
			LSW[Key].val = getBoolLSW( LSW[Key].src:value() )
			
			if LSW[Key].val ~= LSW[Key].old and Area[Key] ~= nil then
		--		print("///////////////////////////       146 TOP:  ", Key,LSW[Key].val,Area[Key].x ,Area[Key].y,Area[Key].w,Area[Key].h)
				lcd.invalidate(Area[Key].x, Area[Key].y, Area[Key].w ,Area[Key].h)
				-- lcd.invalidate(Area[Key])		-- if changed, refresh display area
			end

	--		LSW[Key].old = LSW[Key].val
		end

	--	data.Refresh = checkRefresh(Sens,LSW)

		return true, Sens,LSW,Area,Refresh
	
	else
	
		appConfigured,	data.Sens,	data.LSW,data.Analog, data.Obj, data.Coord,	 data.Area,	data.Com, data.sensors , data.Refresh		= init_TopFull(widget, frameX,data.subConf,Y1,Y2,Yoffset)				-- call one time function	

		lcd.invalidate()		-- enforce full display refresh after init
		return appConfigured		
	end
end


-- **************************************************************************************
-- *************************         draw TopLine                 ***********************
-- **************************************************************************************

-- function pnt_topfull(frameX,	page,	dummy,	theme,	touch,	evnt,	subConf,	appConfigured,	data,	widget,	widID)			--  page for future implementations
function pnt_topfull(frameX,	page,	dummy,	theme,	touch,	evnt,	appConfigured,	data,	widget,	widID)			--  page for future implementations
		-- split app specific data structure into elements for better readibility
	local Analog, Area, Com, LSW, Obj, Sens, Refresh, subConf, txt = dataSplit(data)
	local Coord = data.Coord


	local lsTopLabel 		= subConf[2]
	local lsBotLabel		= subConf[4]
	local isVFR				= subConf[5]		-- bool VFR to be displayed	
	
-- should be in layout:	
	local Y1 = 5																		-- define line 1 and line2 Y-Position (%)
	local Y2 = 50
	local Yoffset = 2																	-- overall Y Offset (%)
		
	local iconsize = {width=widget.layout.topIconW, height = widget.layout.topIconH}	-- define iconsize (in % of frame height, display dependent)	

	local xx,yy	
	local televal
	
	if rxVal == nil or rxVal == false then rxVal = 0 end		-- plausibility
							
	lcd.color(theme.c_backgrTop)
	--paintTopBG(frameX,theme)						-- ************   draw background  ***************
	
													-- ************   call "subwidgets"  ***************

	-- some switch/LSW stati
	--if Refresh.Status then
	--	print("---------355 ",LSW.lsTop.name)
	
	--	LSW.lsTop,LSW.lsBot	= top_status(widget.layout.topX1,Y1,Y2,Yoffset+10, Coord, Area, frameX, theme, widget.layout, Com.bmp,	 LSW["lsTop"].val, LSW["lsBot"].val,	LSW.lsTop, lsTopLabel, LSW.lsBot,lsBotLabel)
	if pcall(function() LSW.lsTop,LSW.lsBot = top:status(widget.layout.topX1,Y1,Y2,Yoffset+10, Coord, Area, frameX, theme, widget.layout, Com.bmp,	 LSW["lsTop"].val, LSW["lsBot"].val,	LSW.lsTop, lsTopLabel, LSW.lsBot,lsBotLabel) return end) then 
		-- OK
	else
		print("!!!!!!!!!!!!!!!!!!!!!!    topfull: LSW fail   !!!!!!!!!!!!!!!!!   "  )
	end
	--	Refresh.Status = false
	--end

	-- safety switch Status	
	--if Refresh.Safe then

		-- LSW["lsMotSafe"],	LSW["lsMotPreArmed"],	LSW["lsMotRunning"],param	=	top_safety(widget.layout.topX2,Y1,Yoffset+10,Coord,  Area, frameX, theme,  widget.layout, Com.bmp,txt ,LSW["lsMotSafe"],LSW["lsMotPreArmed"],LSW["lsMotRunning"],Com,param)
	LSW["lsMotSafe"],	LSW["lsMotPreArmed"],	LSW["lsMotRunning"],param	=	top:safety(widget.layout.topX2,Y1,Yoffset+10,Coord,  Area, frameX, theme,  widget.layout, Com.bmp,txt ,LSW["lsMotSafe"],LSW["lsMotPreArmed"],LSW["lsMotRunning"],Com,param)


		--		Refresh.Safe = false
--	end

	-- model name
--	if Refresh.Name then
		local colTxt = theme.c_textgrey2

		-- top_text(widget.layout.topX4,Y1+10,Yoffset,Coord,  Area, frameX,  theme,  widget.layout,model.name(),colTxt)	
		top:text(widget.layout.topX4,Y1+10,Yoffset,Coord,  Area, frameX,  theme,  widget.layout,model.name(),colTxt)	

		--		Refresh.Name = false
--	end

	-- Bat Tx/Rx
--	if Refresh.Bat then
		if Coord and Com.bmp and Area then
		-- top_BatV2(widget.layout.topX5,Y1,Y2,Yoffset, Coord, Com.bmp.bat, Area, frameX, theme,Sens["TxBt"],Sens["RxBt"])
			top:BatV(widget.layout.topX5,Y1,Y2,Yoffset, Coord, Com.bmp.bat, Area, frameX, theme,Sens["TxBt"],Sens["RxBt"],widget.modelSpec)
		end


		--		Refresh.Bat = false
--	end

	--  VFR & RSSI
--	if Refresh.Rec then
	
		--top_RecStrenght2(widget.layout.topX6,Y1,Y2,Yoffset, Coord, Area, frameX, theme, iconsize,Sens["VFR"],Sens["rssi"],isVFR)
		top:RecStrenght(widget.layout.topX6,Y1,Y2,Yoffset, Coord, Area, frameX, theme, iconsize,Sens["VFR"],Sens["rssi"],isVFR)
--		Refresh.Rec = false
--	end

	return appConfigured
	
end
