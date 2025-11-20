-- sensors file for telemetry widgets
-- udo nowakowski
-- 8.Feb.2023

-- sensorpool
-- you'll have to define a sensor here, in case you want to use it within the telemetry app:


srcSensor = {}										-- global array which hosts requested sources

function defineSensors(widget)
	local mini = -35
	local midi = -20
	
	local bmpPath = "../libUNow/bmp/"
	local frpPath = "../libUNow/freepic/"
	
	local sensors = {
  --  internal label	Ethos label/name  			icon filename				bitmap path,		Option Params,	  			Fieldlenght, decimals, alignV,  		alignB,	except.handle,								flag makeSensor																											testvalue	
  --																																				icon vert		icon horiz.
		-- Tx
		["TxBt"] 	= 	{name = "TxBt", 			icon = ("Batt3.png"),		path=bmpPath,		options = nil,				f_lenght=5,	dec=1,	alignV=-20,		alignB=0,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_SYSTEM, member=MAIN_VOLTAGE}),			testval = 8.8 ,		testUnit = "V"},		
--		["TxBt"] 	= 	{name = "TxBt", 			icon = ("Batt3.png"),		path=bmpPath,		options = nil,				f_lenght=5,	dec=1,	alignV=-20,		alignB=5,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_ANALOG, name="Rudder"}),			testval = 8.8 ,		testUnit = "V"},		
		-- Rx
		["rssi"] 	= 	{name = "RSSI", 			icon = ("rssi.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="RSSI"}),				testval = 85,		testUnit = "" },
		["VFR"] 	= 	{name = "VFR", 				icon = ("VFR.png"),			path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="VFR"}),				testval = 93,		testUnit = "" },
--		["rssi"] 	= 	{name = "RSSI", 			icon = ("rssi.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_CHANNEL, name="CH15"}),					testval = 85,		testUnit = "" },
--		["VFR"] 	= 	{name = "VFR", 				icon = ("VFR.png"),			path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_CHANNEL, name="CH15"}),				testval = 93,		testUnit = "" },

		["SWR"] 	= 	{name = "SWR", 				icon = ("Ant_alarm.png"),	path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="SWR"}),				testval = 98,		testUnit = "" },
		["RxBt"] 	= 	{name = "RxBatt", 			icon = ("Batt3.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="RxBatt"}),				testval = 5.05,		testUnit = "V" },		
--		["RxBt"] 	= 	{name = "RxBatt", 			icon = ("Batt3.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_ANALOG, name="Aileron"}),				testval = 5.05,		testUnit = "V" },		
		["RxNo"] 	= 	{name = "RX", 				icon = ("Ant_ok.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV= mini,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="RX"}),					testval = 0,		testUnit = "" },	
		
		-- GPS
		["gpsLat"]	= 	{name = "GPS", 				icon = ("earth.png"),		path=frpPath,		options = OPTION_LATITUDE,	f_lenght=5,	dec=6,	alignV= 0,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS",options = OPTION_LATITUDE}),				testval = 50.430145,testUnit = "" },		-- placeholder single 	value
		["gpsLon"]	= 	{name = "GPS", 				icon = ("earth.png"),		path=frpPath,		options = OPTION_LONGITUDE,	f_lenght=5,	dec=6,	alignV= 0,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS",options = OPTION_LONGITUDE}),				testval = 9.935628,	testUnit = "" },		-- placeholder single 	value
		["GPS"]		= 	{name = "GPS", 				icon = ("earth.png"),		path=frpPath,		options = OPTION_LATITUDE,	f_lenght=5,	dec=6,	alignV= 0,		alignB=0,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS",options = OPTION_LATITUDE}),				testval = 50.430145,testUnit = "" },		-- placeholder standard GPS presentation
		["GPS+"]	= 	{name = "GPS", 				icon = ("earth.png"),		path=frpPath,		options = OPTION_LONGITUDE,	f_lenght=5,	dec=6,	alignV= 0,		alignB=0,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS",options = OPTION_LONGITUDE}),				testval = 9.935628,	testUnit = "" },		-- placeholder extended GPS presentation hdop/nsat
		["GAlt"]	= 	{name = "GPS Alt", 			icon = ("alti.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS Alt"}),			testval = 830,		testUnit = "m" },
		["GSpd"]	= 	{name = "GPS Speed",		icon = ("speedGPS.png"),	path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS Speed"}),			testval = 88.6,		testUnit = "km/h" },
		["Dist"]	= 	{name = "Distance", 		icon = ("dist.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="Distance"}),			testval = 105,		testUnit = "m" },
		["Hdg"]		= 	{name = "GPS Course", 		icon = ("compass.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS Course"}),			testval = 242,		testUnit = "deg" },
		["nSat"]	= 	{name = "GPS nSat", 		icon = ("sat1_80.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS nSat"}),			testval = 112,		testUnit = "" },
		["HDOP"]	= 	{name = "GPS hdop", 		icon = ("hdop.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GPS hdop"}),			testval = 212,		testUnit = "" },

		-- ESC
			-- Neuron autodetect
		["SBecA"]	= 	{name = "SBEC A", 			icon = ("BatBecI.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=-10,		alignB=5,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="SBEC A"}),				testval = 0.45,		testUnit = "mA" },
		["SBecV"]	= 	{name = "SBEC V", 			icon = ("BatBecV.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=-10,		alignB=5,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="SBEC V"}),				testval = 5.67,		testUnit = "V" },
		["EscA"]	= 	{name = "ESC Current",		icon = ("currB1.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=0,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="ESC Current"}),		testval = 40.3,		testUnit = "A" },
		["EscV"]	= 	{name = "ESC Voltage",	 	icon = ("LipoU.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=-4,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="ESC Voltage"}),		testval = 16.1,		testUnit = "V" },
		["VFAS"]	= 	{name = "VFAS",	 			icon = ("LipoU.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=-4,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="VFAS"}),				testval = 16.1,		testUnit = "V" },

		["EscT"]	= 	{name = "ESC Temp", 		icon = ("thermo3.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=-17,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="ESC Temp"}),			testval = 50.3,		testUnit = "Cel" },
		["Erpm"]	= 	{name = "ESC RPM", 			icon = ("Prop.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="ESC RPM"}),			testval = 4280,		testUnit = "" },
		["ECon"]	= 	{name = "ESC Consumption", 	icon = ("Batt3.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="ESC Consumption"}),	testval = 1850,		testUnit = "mA" },		
		["CConN"]	= 	{name = "Consumption",		icon = ("Cap1.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="Consumption"}),		testval = 1850,		testUnit = "mA" },
		["LiPo"]	= 	{name = "LiPo",	 			icon = ("LipoU.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="LiPo"}),				testval = 16.1,		testUnit = "V" },
			-- YGE autodetect
		["VFAS"]	= 	{name = "VFAS", 			icon = ("LipoU.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=-4,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="VFAS"}),				testval = 16.1,		testUnit = "V" },
		["Current"]	= 	{name = "Current", 			icon = ("currB1.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=0,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="Current"}),			testval = 40.3,		testUnit = "A" },
		["BecA"]	= 	{name = "BecA", 			icon = ("BatBecI.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=-10,		alignB=5,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="BecA"}),				testval = 0.45,		testUnit = "mA" },
		["BecV"]	= 	{name = "VBEC", 			icon = ("BatBecV.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=-10,		alignB=5,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="VBEC"}),				testval = 5.67,		testUnit = "V" },
		["EscTmp"]	= 	{name = "GASS Temp1", 		icon = ("thermo2.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=-17,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="GASS Temp1"}),			testval = 50.3,		testUnit = "Cel" },
		["CconY"]	= 	{name = "Ccon", 			icon = ("BatBecV.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="Ccon"}),				testval = 1850,		testUnit = "mA" },
		["RPM"]		= 	{name = "RPM", 				icon = ("Prop.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="RPM"}),				testval = 4280,		testUnit = "" },
		["Temp1"]	= 	{name = "Temp1",			icon = ("thermo3.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=-17,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="Temp1"}),				testval = 50.3,		testUnit = "Cel" },
		["Curr"]	= 	{name = "Curr", 			icon = ("currB1.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=0,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="Curr"}),				testval = 40.3,		testUnit = "A" },
		
		-- Gyro	
		["Rotation"]= 	{name = "R.Angle", 			icon = ("Batt3.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="R.Angle"}),			testval = 8.6,		testUnit = "deg" },
		["Pitch"]	= 	{name = "P.Angle", 			icon = ("Batt3.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="P.Angle"}),			testval = 10.2,		testUnit = "deg" },
		["AccX"]	= 	{name = "AccX", 			icon = ("Batt3.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="AccX"}),				testval = 1.0,		testUnit = "g" },
		["AccY"]	= 	{name = "AccY", 			icon = ("Batt3.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="AccY"}),				testval = 1.0,		testUnit = "g" },		
		["AccZ"]	= 	{name = "AccZ", 			icon = ("Batt3.png"),		path=bmpPath,		options =  nil,				f_lenght=5,	dec=0,	alignV=1,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="AccZ"}),				testval = 1.0,		testUnit = "g" },
		
		-- Vario / oXs
		["alt"] 	= 	{name = "Altitude",			icon = ("alti.png"),		path=bmpPath, 		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="Altitude"}),			testval = 72.82,	testUnit = "m" },
		["VSpeed"] 	= 	{name = "VSpeed",			icon = ("alti.png"),		path=bmpPath, 		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="VSpeed"}),				testval = 01.82,	testUnit = "m/s" },
		["ASpd"]	= 	{name = "Air Speed",		icon = ("speedIAS.png"),	path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=  0,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="Air Speed"}),			testval = 92.3,		testUnit = "km/h"  },
		
		-- oTx "labels"
		["alti"] 	= 	{name = "ALT",				icon = ("alti.png"),		path=bmpPath, 		options =  nil,				f_lenght=5,	dec=0,	alignV= midi,	alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="ALT"}),				testval = 72.82,	testUnit = "m" },
		["A_Spd"]	= 	{name = "ASpd", 			icon = ("speedIAS.png"),	path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=0,		alignB=0,	xh=false,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=system.getSource({category=CATEGORY_TELEMETRY, name="ASpd"}),				testval = 92.3,		testUnit = "km/h"  },
		
		
		-- "specials", no real telemetry
		["Timer1"]	= 	{name = "timer1", 			icon = ("timerF.png"),		path=frpPath,		options =  nil,				f_lenght=8,	dec=1,	alignV=22,		alignB=0,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=model.getTimer(0),															testval = "00:02:34" },
		["Timer2"]	= 	{name = "timer2", 			icon = ("timerS.png"),		path=frpPath,		options =  nil,				f_lenght=8,	dec=1,	alignV=22,		alignB=0,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=model.getTimer(1),															testval = "00:02:34" },
		["Timer3"]	= 	{name = "timer3", 			icon = ("timer3.png"),		path=frpPath,		options =  nil,				f_lenght=5,	dec=1,	alignV=0,		alignB=10,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=model.getTimer(2), 															testval = "00:02:34" },
		["TimerFR"]	= 	{name = "timer1", 			icon = ("timerF.png"),		path=frpPath,		options =  nil,				f_lenght=8,	dec=1,	alignV=5,		alignB=-15,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=model.getTimer(0),															testval = "00:02:34" },	
		["TimerSR"]	= 	{name = "timer2", 			icon = ("timerS.png"),		path=frpPath,		options =  nil,				f_lenght=8,	dec=1,	alignV=5,		alignB=-15,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=model.getTimer(1),															testval = "00:02:34" },			
		["TimerX12"]= 	{name = "timer1", 			icon = ("timerS.png"),		path=frpPath,		options =  nil,				f_lenght=8,	dec=1,	alignV=2,		alignB=12,	xh=true,	x=0,	y=0,	area={},		mkSens=true,	val=nil,  old=nil,		src=model.getTimer(2),															testval = "00:25:34" },			
	}
	
	
	--[[ 
	
	
	
	
	
	internal label:			internal use, this label/identifier is used withion this "suite" lua code
	Ethos label:			"official" Ethos telemetry label, used by "system.getSource" method as name
	bitmap path				bitmap file (including path) used form presentation of the telemetry 	value
	Option Params			some sensors (like GPS) transmit structures, so you need some more option parameters to extract a 	value, see lua manual
	Fieldlenght				"width" of the field in chars, in which 	value is displayed
	decimals				how much decimals should be displayed
	align V						value alignment (horizontal)
	align B					Bitmap alignment (horizontal)
	exception handle		used to call a "special function / routine" (exeption handler) to procure display of the data, like GPS which displays several sensor 	values; can be true or false // boolean
	testmode				by running in testmode this data is presented; used for development in sim
	
	
	
	
	example how to procure:
	
	local tmp = "alt"
	sensors.tmp = sensors[tmp]
	print("SENSOR:  ",sensors.tmp.name)
	]]

		
print("---- sensorlist.lua 126  return sensorlist")
	return sensors
	
end