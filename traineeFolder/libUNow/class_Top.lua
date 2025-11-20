--- The lua library "lib_Topwidget.lua" is licensed under the 3-clause BSD license (aka "new BSD")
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

-- Rev 0.5, Oct 2022

-- displayTeleTop(value,decimals,x,y,Area,frameX,theme)
-- displayTeleBMP(sensor,x,y,iconsize,Area,frameX,theme,icon)	
-- top_text(xx,Y1,Yoffset, Area, frameX,theme, layout, text,col)
-- top_text2(xx,Y1,Yoffset, Area, frameX,theme, layout, text,col)
-- top_status(xx,			Y1,		Y2,			Yoffset, Area,	frameX,theme, layout, status1, status2,  	lsTop, lsTopLabel, lsBot,lsBotLabel)
-- top_safety(xx,Y1,Yoffset,Area, frameX,theme,layout,appTxt, 	lsMotSafe, lsMotPreArmed,lsMotRunning,	param)
-- top_BatV2(xx,Y1,Y2,Yoffset, Area,  frameX,theme,tx,rx,dispType)
-- top_BatH(xx,Y1,Y2,Yoffset, Area, frameX,theme, txMin, txMax, txVal, rxMin, rxMax, rxVal)
-- top_RecStrenght2(xx,Y1,Y2,Yoffset, Area, frameX,theme,iconsize,vfr,rssi,isVFR,dispType)
-- top_timer(xx,Y1,Y2,Yoffset, Area, frameX,theme, tmrA, tmrAtxt, tmrB, tmrBtxt)



local top = {}

setmetatable(top, top)
top.__index = top

function top:__call(tab)
    local obj = {}
    obj.tab = tab or {}
    setmetatable(obj, top)
    return obj
end



-- local demoMode <const> = true
local demoMode <const> = false

local OK <const> 		= 1
local WARNING <const>	= 2
local ALARM <const> 	= 3




local dispType = evaluate_display()

local txStrg = "X18/"
if dispType == 1 then
	txStrg = "X20/"
end

local bmpPath <const> = "../libUnow/bmp/"..txStrg

local bmp_rec 	={}
	bmp_rec[OK] 	= lcd.loadBitmap(bmpPath .. "Ant_ok.png")
	bmp_rec[WARNING]= lcd.loadBitmap(bmpPath .. "Ant_warn.png")
	bmp_rec[ALARM] 	= lcd.loadBitmap(bmpPath .. "Ant_alarm.png")

local rxVoltwarn=defineRxVoltThresholds("test")
--print("rxVoltages:	",rxVoltwarn[2],rxVoltwarn[3])

local txVoltwarn= {99,7.5,7.4}


---------------
-- convert relative to display size given coordinates intoabsolute, display depend. coordinates (invalidate area)
---------------
local function rel2abs_Area(xRel,yRel,w,h,frme)

	local xAbs  	= math.floor(xRel/100*frme.w + frme.x +0.5)
	local yAbs  	= math.floor(yRel/100*frme.h + frme.y +0.5)
	local wid  		= math.floor(w/100*frme.w  +0.5)
	local heig 		= math.floor(h/100*frme.h  +0.5)
	return xAbs,yAbs,wid,heig

end




-- **************************************************************************************
-- *****                   several top bar widgets                         **************
-- *****    use case: full screen widget with autonomous widget mgmt       **************
-- **************************************************************************************

--local RECT_WIDTH <const>  	= 8.5  -- percentage
tmpClockTop = 0

-- *************************      specific TopLine draw functions ***********************
local function soundAlarm()
	system.playTone(1600,250)
	-- print("SOUND")
end


function paintTopBG(frameX,theme)
	-- load background pattern
	if topBackground == nil then
		if theme.c_textStd == lcd.RGB(255, 255, 255) then					
			topBackground = lcd.loadBitmap("../libUnow/bmp/topback1.png") 			-- theme "dark"
		else
			topBackground = lcd.loadBitmap("../libUnow/bmp/topbackBright.png") 		-- theme "bright"
		end
	end

	-- draw 
	local scale = 1.3
	local loops = 12
	local step = 100/(loops+1)
	for i=0,loops do
		frame.drawBitmap(i*step,  0,  topBackground,  step*scale,  100*scale,  frameX)
	end

end


local 

function drawBat_bmp(x,y,width,height,thick,frameX,batmin,batmax,data)					-- display telemetry values; sizing in standard 2x4 arrangement (2 cols / 4 rows)
	local col_frame		= lcd.RGB(255, 255, 255)
	local col_warn 		= lcd.RGB(240, 10, 10)
	local col_prewarn 	= lcd.RGB(255, 160, 0)
	local col_OKOK		= lcd.RGB(50, 255, 50)
	local col_OK		= lcd.RGB(0, 100, 0)

	lcd.color(col_frame)
	
	local hght=0.9
	local pole=0.5
	
	local deltax = 100 * thick/frameX.w		-- undercut "thickness" (%)
	local deltay = 100 * thick/frameX.h

	local cap = (data-batmin)/(batmax-batmin)*(0.92*hght)	-- cap in %
	frame.drawRectangle2(x,y+(height-hght),width,hght, frameX, thick)
	frame.drawFilledRectangle(x+pole*width/2,y,pole*width,height-hght, frameX)		-- batpole
	
	lcd.color(col_warn)	
	frame.drawFilledRectangle(x+deltax,y+ height-cap-deltay,width - 2*deltax,cap, frameX)
	

end


local function drawVal(value,digit,text,algn, Coord,theme,txtSize)
	if value and digit then
		lcd.color(theme.c_textStd)											 -- print Value
		lcd.font(txtSize.sml)
		local valueStrg = string.format("%." .. digit .. "f", value)
		lcd.drawText(Coord.x, Coord.y, 	 valueStrg, RIGHT)

		lcd.color(theme.c_textgrey1)											-- print label
		lcd.font(txtSize.Xsml)
		lcd.drawText(Coord.xU, Coord.yU, text, algn)
	end
--	lcd.drawText(40, 5, text, algn)

end



local function drawBat_V2(	Coord,	bmp,frameX,voltage,voltWarnings)
	local batStatus = calcBat(voltage,voltWarnings)
	lcd.drawBitmap(Coord.xBmp,Coord.yBmp,bmp[batStatus])

end

local function displayTeleTop(value,decimals,x,y,Area,frameX,theme)								-- display telemetry values; sizing in standard 2x4 arrangement (2 cols / 4 rows)
	if value ~= nil then
	lcd.color(theme.c_textStd)
		valueStrg = string.format("%." .. decimals .. "f",value)							-- format decimals								
		frame.drawText(x, y,  valueStrg, RIGHT ,  frameX)									-- print value
	end
end



local function displayTeleBMP(sensor,x,y,iconsize,frameX,theme,icon)								-- display telemetry values; sizing in standard 2x4 arrangement (2 cols / 4 rows)

	if icon == nil then																		-- use std sensor bitmap
		frame.drawBitmap(x,  y,  sensor.bmp,  iconsize.width,  iconsize.height,  frameX)

		else																				-- use alternate bitmap
			frame.drawBitmap(x,  y,  icon,  iconsize.width,  iconsize.height,  frameX)
	end
	
end

-- helper: determine warn level
local function statusRec(vfrVal,rssiVal)
	local status
	if vfrVal < 50 or rssiVal < 45 then
		status = ALARM
	elseif vfrVal < 70 or rssiVal < 65 then
		status = WARNING		
	else
		status = OK
	end
	return status
end

-- helper: get telemetry or simulated value
local function getTopValue(sensor)
	local value
	if demoMode == true then									-- demo mode ?
			value = sensor.testVal
	else
			value = getTele(sensor.name)
	end	
	return value
end


local function getColor(status,theme)
	local color,colorTxt
	if status > 0 then
		return theme.c_indOn,theme.c_textindOn
	else
		return theme.c_indOff,theme.c_textindOff
	end
	
end


local function drawRndRect(x,y,w,h, frameX, dia ,key,Area)
		if Area[key] == nil then
			Area[key] = frame.drawFilledRectangleRnd(x,y,w,h, frameX,dia)
		else
			frame.drawFilledRectangleRnd(x,y,w,h, frameX,dia)
		end	
	return 
end		



local function BUTsml(color,button,x,y)
	if color == "green" then 
		lcd.drawBitmap(x,y,button.but1_green)
	else
		lcd.drawBitmap(x,y,button.but1_grey)
	end
end



local function BUTstd(color,button,x,y)
	if color == "green" then
		lcd.drawBitmap(x,y,button.but2_green)
	elseif color == "red" then
		lcd.drawBitmap(x,y,button.but2_red)
	else
		lcd.drawBitmap(x,y,button.but2_ylw)
	end
end
		

-- **************************************************************************************
-- *************************      top bar   widgets      ********************************
-- **************************************************************************************


-- ***********   					name
function top:text(xx,Y1,Yoffset, Coord, Area, frameX,theme, layout, text,col)
	if Coord then
		lcd.color(col)
		lcd.font(txtSize.std)
		--[[
		yTxt = Yoffset+Y1
		frame.drawText(	xx, yTxt,  text, CENTERED ,  frameX)
		]]
		local label = "topText"
		lcd.drawText(	Coord[label].x, Coord[label].y,  text, CENTERED )
	end
end



-- ***********   					name (topLight)
function top:text2(xx,Y1,Yoffset, Coord, Area, frameX,theme, layout, text,col)

	lcd.color(col)
	lcd.font(txtSize.big)
	yTxt = Yoffset+Y1

	frame.drawText(	xx, yTxt,  text, CENTERED ,  frameX)
end


-- ***********   					 top safety init via pcall
function initSfty(value)
	if value > 0 then
		return(true)
	else
		return(false)
	end
end


local function getButBoolCol(flag)
	if flag then 
		return "green"
	else
		return "grey"
	end
end



-- ***********   					ls stati

--					xPos 		line1	line2		offset
function top:status(xx,			Y1,		Y2,			Yoffset,  Coord, Area,	frameX,theme, layout, bmp, status1, status2,  	lsTop, lsTopLabel, lsBot,lsBotLabel)

		lcd.font(txtSize.sml)

		local label 	= "lsTop"
		local status 	= status1
		local butTxt	= lsTopLabel

		-- display button
		BUTsml(getButBoolCol(status),bmp,Coord[label].xBmp,Coord[label].yBmp)
		-- select txt color
		if status == true then
			colorTxt = theme.c_textindOn
		else
			colorTxt = theme.c_textindOff
		end
		lcd.color(colorTxt)
		-- display text
		lcd.drawText(Coord[label].x,Coord[label].y,   butTxt,  CENTERED)



		label 	= "lsBot"
		status 	= status2
		butTxt	= lsBotLabel

		-- display button
		BUTsml(getButBoolCol(status),bmp,Coord[label].xBmp,Coord[label].yBmp)
		-- select txt color
		if status == true then
			colorTxt = theme.c_textindOn
		else
			colorTxt = theme.c_textindOff
		end
		lcd.color(colorTxt)
		-- display text
		lcd.drawText(Coord[label].x,Coord[label].y,   butTxt,  CENTERED)

		return lsTop,lsBot

end


local function getButMultiCol(input)
	if input== 1 then 
		return "green"
	else
		return "grey"
	end
end




-- ***********   					show safety switch status
function top:safety(xx,Y1,Yoffset,  Coord, Area, frameX,theme,layout, bmp,appTxt, 	lsMotSafe, lsMotPreArmed,lsMotRunning, Com,	param)
--	print("::::::.  SAFETY 391",bmp.but2_ylw)
	--[[
	local lsMotSafeVal		= lsMotSafe.val
	local lsMotPreArmedVal 	= lsMotPreArmed.val
	local lsMotRunningVal 	= lsMotRunning.val

	local condSafe			=  false
	local condRunning		=  false
	local condPreArmed		=  false


	local condSafe			=  lsMotSafe.val
	local condRunning		=  lsMotRunning.val
	local condPreArmed		=  lsMotPreArmed.val
			
		]]
	local condSafe			=  false
	local condRunning		=  false
	local condPreArmed		=  false
	if pcall(function()
	 condSafe			=  lsMotSafe.val
	 condRunning		=  lsMotRunning.val
	 condPreArmed		=  lsMotPreArmed.val
		return end) then
--[[
	if pcall(function() 
						condRunning		= (lsMotRunningVal 	> 0)   
						condPreArmed	= (lsMotPreArmedVal > 0)   
						condSafe		= (lsMotSafeVal		> 0) 
		end ) then
]]
			
		local condArmed 	=  false
		local condAlarm		=  false
		
		
		if system.getLocale() =="de" then
				lan = 1
		else
				lan = 2 																-- not supported language, so has to be "en" 
		end

		if pcall( function ()initSfty(Com.TOP_SaftyInit) end) then
			-- OK
		else
			-- one time initialisation
			Com.TOP_SaftyInit 	= 1													-- flag "one time run" parameter
			Com.TOP_SafetyTime  = 0													-- flag "one time run" parameter
		end
		
		condArmed		= not(condSafe) 			and not(condRunning)			-- eval if safety switch is inactive but no motor input recognized
		condAlarm		= condSafe 					and condPreArmed				-- eval if tx outputs "motor: run", only rx switched off state prevents engine from start

		label = "lsMotSafe"
		if condRunning then
				lcd.drawBitmap(Coord[label].xBmp,Coord[label].yBmp,Com.bmp.but2_run)

		elseif condAlarm then
			local bmp = {
						Com.bmp.but2_alarm,
						Com.bmp.but2_alarm2
						}
			local idx = 1

			tmp = os.clock()

			if tmp - Com.TOP_SafetyTime > 0.5 then
				soundAlarm()
				Com.TOP_SafetyTime = tmp
				if idx == 1 then idx = 2 else idx = 1 end							-- toggle colors				
			 end	
			 
			lcd.drawBitmap(Coord[label].xBmp,Coord[label].yBmp,bmp[idx])
				 
		elseif condArmed then
			lcd.drawBitmap(Coord[label].xBmp,Coord[label].yBmp,bmp.but2_ylw)

		else
			lcd.drawBitmap(Coord[label].xBmp,Coord[label].yBmp,Com.bmp.but2_green)
		end
	else
	--	print("failure TOPSAFETY: ls definition")
	end
	return lsMotSafe,lsMotPreArmed,lsMotRunning,param
end







-- ***********   					Tx/Rx Voltage (vertical Bat)

function top:BatV(xx,Y1,Y2,Yoffset,Coord,  bmp,  Area,	frameX,theme,tx,rx,modelSpec,dispType)
	local crd = nil

	local col_txt = lcd.RGB(120, 120, 120)
	local label = ""
--	if txVal > txMax then txVal= txMax end
	lcd.font(txtSize.sml)
	
	local txVal= tx.val
	local rxVal= rx.val
	
	local batWid = 6
	local bathgt = 90
	local offsTx = -0.7
	local offsRx = 15.5
	
	if dispType == 1 then
		trim ={
			yOff	=	  0,
			yDelta 	=	 -1,
			xTxt1	=	  2,
		}
	else
		trim ={
			yOff	=	 12,
			yDelta 	=	 -4,
			xTxt1	=	0.5,
		}
	
	end
	


-- TX
	local xTX = xx+2.9
	local xRX = xx+offsRx
	local yTX = Y1+trim.yOff 
	
	local numW = 15				-- width of display


	label = "TxBt"
	local voltWarnings = {}
	voltWarnings[1] =9	--OK
	voltWarnings[2] =7.9	--warn
	voltWarnings[3] =7.6	--alarm
--	print("--- bat",bmp)
	crd = Coord[label]
		drawVal(txVal,1,"Tx",RIGHT,crd,theme,txtSize)
		--drawBat_V(	xx+ 2.5,	5+trim.yOff,		6,90,2,frameX,txVal,txVoltwarn)
		--drawBat_V2(	Coord,	bmp,frameX,rxVal,rxVoltwarn)
		-- local batStatus = calcBat(voltage,voltWarnings)
		local batStatus = calcBat(txVal,voltWarnings)
	--	print("stat",batStatus)
		lcd.drawBitmap(crd.xBmp,	crd.yBmp,	bmp[batStatus])

	label = "RxBt"
	crd = Coord[label]
	voltWarnings[1] =9						--OKOK
	voltWarnings[2] =modelSpec.rxV_warn		--warn
	voltWarnings[3] =modelSpec.rxV_alarm	--alarm
		drawVal(rxVal,1,"Rx",RIGHT,crd,theme,txtSize)
	--	drawBat_V(		crd.xBmp,		crd.yBmp,		6,90,2,frameX,rxVal,rxVoltwarn)

		--drawBat_bmp(		Coord[label],,2,,rxVal,rxVoltwarn)

		batStatus = calcBat(rxVal,voltWarnings)
		lcd.drawBitmap(crd.xBmp,	crd.yBmp,	bmp[batStatus])
		
end




-- ***********   					Tx/Rx Voltage (horizontal Bat)

function top:BatH(xx,Y1,Y2,Yoffset, frameX,theme, txMin, txMax, txVal, rxMin, rxMax, rxVal)

	--displayTeleBMP(sensors["RxBt"],xx+1, 	Y1 + Yoffset, iconsize, frameX, dy)	
	
	local batlength = 8		-- lenght in %
	lcd.color(theme.c_textgrey1)	
	lcd.font(txtSize.sml)
	frame.drawText(xx+0, 	Y1,  "Tx:", RIGHT ,  frameX)	
	frame.drawText(xx+12, 	Y1,  "Rx:", RIGHT ,  frameX)

	displayTeleTop(txVal,1,xx+6,Area,		Y1, frameX,theme)
	drawBat_H(xx-3,Y2,batlength,50,2,frameX,txMin, txMax, txVal)
	
	displayTeleTop(rxVal,1,xx+16, 	Y1,Area, frameX,theme)	
	drawBat_H(xx+8,Y2,batlength,50,2,frameX,rxMin, rxMax, rxVal)

end


-- ***********   					receiver strength

function top:RecStrenght(xx,Y1,Y2,Yoffset, Coord, Area, frameX,theme,iconsize,vfr,rssi,isVFR,dispType)
	if vfr ~=nil and rssi~=nil then 

	local vfrVal = vfr.val
	local rssiVal = rssi.val

	if vfrVal 	== nil then vfrVal = 0 end
	if rssiVal 	== nil then rssiVal = 0 end
	
	local televal = "rssi"
	local yTxt1, yTxt2 
	yTxt1 = Yoffset+Y1+(Y2-Y1)/255
	yTxt2 = Yoffset+Y2+4+(Y2-Y1)/255
	
	local offsVFR = 2
	local offsBMP = -0.5
	local offsRSSI = 15
	
	local trim = {}

	if dispType == 1 then		-- X20
		trim ={
			vfr 	=    2,
			bmp 	= -0.5,
			rssi 	=   15,
			yDelta =    -1,
		}
	else
		trim ={					--X18
			vfr 	=   4,
			bmp 	=  2,
			rssi 	=  18,
			yDelta 	=   8,
		}
	
	end
		
	if rssiVal > 99 then rssiVal = 99 end								-- format 2 digits

		local x_vfr 	= xx+trim.vfr
		local x_rssi	= xx+trim.rssi

		local nWidth	= 15
		
		lcd.color(theme.c_textStd)
		lcd.font(txtSize.big)
		local valueStrg = string.format("%." .. 0 .. "f", rssiVal)
		lcd.drawText(Coord["rssi"].x, Coord["rssi"].y, 	 valueStrg, RIGHT)	
		lcd.color(theme.c_textgrey1)
		lcd.font(txtSize.Xsml)
		lcd.drawText(Coord["rssi"].xU, Coord["rssi"].yU, 	 "rssi", RIGHT)

	--	displayTeleTop(rssiVal,0,x_rssi, 	Y1 , Area,frameX,theme, dy)

		if isVFR then 
			lcd.color(theme.c_textStd)
			lcd.font(txtSize.big)
			valueStrg = string.format("%." .. 0 .. "f", vfrVal)							-- format decimals								
		--	frame.drawText(x, y,  valueStrg, RIGHT ,  frameX)
			lcd.drawText(Coord["VFR"].x, Coord["VFR"].y, 	 valueStrg, RIGHT)	

			lcd.color(theme.c_textgrey1)
			lcd.font(txtSize.Xsml)
			lcd.drawText(Coord["VFR"].xU, Coord["VFR"].yU, 	 "vfr", RIGHT)	
		end		


		--displayTeleBMP(rssi,xx+trim.bmp, 	Y1 + Yoffset, iconsize, frameX,theme,bmp_rec[statusRec(vfrVal,rssiVal)])

		lcd.drawBitmap(Coord["rssi"].xBmp, Coord["rssi"].yBmp, bmp_rec[statusRec(vfrVal,rssiVal)])

	
 	end
end







-- ***********   					Timer

function top:timer(xx,Y1,Y2,Yoffset, Coord, Area, frameX,theme, tmrA, tmrAtxt, tmrB, tmrBtxt)
	lcd.font(txtSize.sml)
	local tmrOffset <const>  = 1								-- set 1 in case timer 1 has index 0

	local col_txt 		= lcd.RGB(120, 120, 120)
	local col_negativ	= lcd.RGB(200, 0, 0)
	local timA 			= model.getTimer(tmrA-tmrOffset)
	local timA_val		= timA.value(timA)
	local timB 			= model.getTimer(tmrB-tmrOffset)
	local timB_val 		= timB.value(timB)
	
	local xOffs = 6
	local yTxt1, yTxt2 
	local rectHeight = 50-Y1					-- height in %
	yTxt1 = Yoffset+rectHeight*0.03
	yTxt2 = Yoffset+Y2+rectHeight*0.03
	
	--****************    timer 1 formatting   **********************
	
	local hourVal = math.floor(math.abs(timA_val)/3600)
	local hour = string.format("%i", hourVal)
	if hourVal < 10 then hour = "0"..hour end
	
	local minuteVal =math.floor((math.abs(timA_val)-(hourVal*3600))/60)
	local minute =string.format("%i",  minuteVal)
	if minuteVal < 10 then minute = "0"..minute end
	
	local secVal =  math.abs(timA_val) - (minuteVal*60) - (hourVal*3600)
	local sec =string.format("%i", secVal)
	if secVal < 10 then sec = "0"..sec end

	local timerTxtA = minute..":"..sec					-- format mm:ss
	
	--****************    timer 2 formatting   **********************
	
	hourVal = math.floor(math.abs(timB_val)/3600)
	hour = string.format("%i", hourVal)
	if hourVal < 10 then hour = "0"..hour end
	
	minuteVal = math.floor((math.abs(timB_val)-(hour*3600))/60)
	minute =string.format("%i",  minuteVal)
	if minuteVal < 10 then minute = "0"..minute end
	
	secVal =  math.abs(timB_val) - (minute*60) - (hour*3600)
	sec =string.format("%i", secVal)
	if secVal < 10 then sec = "0"..sec end
	
	local timerTxtB = minute..":"..sec														-- format mm:ss

						-- text

	-- TIMER1							
	if timA_val <0 then 
		lcd.color(col_negativ) 
		frame.drawText(xx+xOffs, 		yTxt1, 	tmrAtxt , 	RIGHT ,  frameX)				-- text
		frame.drawText(xx+xOffs +0.5, 	yTxt1,  "-"..timerTxtA, 	LEFT ,  frameX)			-- time	
	else
		lcd.color(theme.c_textgrey1)	
		frame.drawText(xx+xOffs, 		yTxt1, 	tmrAtxt , 	RIGHT ,  frameX)				-- text
		lcd.color(theme.c_textStd)	
		frame.drawText(xx+xOffs +1.5, 	yTxt1,  timerTxtA, 	LEFT ,  frameX)					-- time		
	end
	
	
		-- TIMER2
	if timB_val <0 then 
		lcd.color(col_negativ)
		frame.drawText(xx+xOffs, 		yTxt2,	tmrBtxt , 	RIGHT ,  frameX)		
		frame.drawText(xx+xOffs +1.5, 	yTxt2,  "-"..timerTxtB, 	LEFT ,  frameX)		
	else
		lcd.color(theme.c_textgrey1)		
		frame.drawText(xx+xOffs, 		yTxt2,	tmrBtxt , 	RIGHT ,  frameX)	
		lcd.color(theme.c_textStd)	
		frame.drawText(xx+xOffs +1.5, 	yTxt2,  timerTxtB, 	LEFT ,  frameX)
	end

end



return top              -- return class

