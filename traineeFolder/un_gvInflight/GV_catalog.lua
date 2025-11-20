
local langVar                   ="de"
local WIDGET_Path 		= "/scripts/un_gvInflight/"

local AUDIOPATH <const>         = WIDGET_Path.."audio/"..langVar.."/"
local IMGPATH <const>           = WIDGET_Path.."bmp/"

-- GVAR catalog : 
local GVARdefinition ={
    --   array item label        display text              ethos label             soundfile                                       bitmap                                   -- slider direktion;
    --                                                                                                                                                                              -1=inverse
    
    --   inputs
        elevator_inp_rate   =   {"Höhe Rate",			    "Elev up"		    , wav = AUDIOPATH.."ele_wght.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_mt.png"),       direction =  1},
        elevator_inp_xpo    =   {"Höhe Xpo",				"Elev Xpo"		    , wav = AUDIOPATH.."ele_i_xpo.wav",		    img =lcd.loadBitmap(IMGPATH .. "ail_dif.png"),     direction = -1},	
        ail_inp_rate        =   {"Quer Rate",			    "Ail AilOut wght"	, wav = AUDIOPATH.."ail_mn_wght.wav",		img =lcd.loadBitmap(IMGPATH .. "ail_dif.png"),     direction =  1},    
        ail_inp_xpo         =   {"Quer Expo",			    "Ail Xpo"		    , wav = AUDIOPATH.."ail_i_xpo.wav",		    img =lcd.loadBitmap(IMGPATH .. "ail_dif.png"),     direction = -1},
    
    --  input finetrim
        ail_out_diff        =   {"Diff.",			        "Ail AilOut dif"    , wav = AUDIOPATH.."ail_mn_diff.wav",		img =lcd.loadBitmap(IMGPATH .. "ail_dif.png") ,    direction = -1},
        v_diff              =   {"Diff V Ltw",				"Rudder v-diff"		, wav = AUDIOPATH.."v_diff.wav",		    img =lcd.loadBitmap(IMGPATH .. "ail_dif.png") ,    direction =  1},	
    
    --  elevator compensation trims
        elev_by_camber      =   {"Höhe Wölb",		    	"Elev Camber"		, wav = AUDIOPATH.."ele_cmbr.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_flp.png") ,     direction =  1},	
        elev_by_motor       =   {"Höhe Motor",		    	"Elev Motor"		, wav = AUDIOPATH.."ele_mot.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_mt.png") ,      direction = -1},   	
        elev_by_crow        =   {"Höhe ButFl",		        "Elev BF"		    , wav = AUDIOPATH.."ele_bf.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_cro.png") ,     direction = -1},
        elev_by_spoiler     =   {"Höhe Stör",		        "Elev Brk"	        , wav = AUDIOPATH.."ele_bf.wav",		    img =lcd.loadBitmap(IMGPATH .. "el_cro.png") ,     direction = -1},    	
    
    --  aux inputs
        snap_fin_up         =   {"snap flp up",			    "Snap FlpIn up"		, wav = AUDIOPATH.."snapflap.wav",	        img =lcd.loadBitmap(IMGPATH .. "snapflap.png") ,   direction = 1},
        snap_fin_dwn        =   {"snap flp dwn",			"Snap FlpIn dwn"	, wav = AUDIOPATH.."snapflap.wav",	        img =lcd.loadBitmap(IMGPATH .. "snapflap.png") ,   direction = 1},
        snap_aout_up        =   {"snap ail up",			    "Snap AilOut up"	, wav = AUDIOPATH.."snapflap.wav",	        img =lcd.loadBitmap(IMGPATH .. "snapflap.png") ,   direction = 1},
        snap_aout_dwn       =   {"snap ail dwn",	        "Snap AilOut dwn"	, wav = AUDIOPATH.."snapflap.wav",	        img =lcd.loadBitmap(IMGPATH .. "snapflap.png") ,   direction = 1},
    
    
    --  additional flap rates
        ail2_cmb_in         =   {"Flaperon in",			    "Ail FlpIn wght",    wav = AUDIOPATH.."ail_fi_wght",		    img =lcd.loadBitmap(IMGPATH .. "flp(ail).png") ,   direction = 1},
        cmb2_ail_out        =   {"Wölb Q outer",		    "Cmb AilOut",		 wav = AUDIOPATH.."cmb_ao_wght.wav",		img =lcd.loadBitmap(IMGPATH .. "ail(flp).png") ,   direction = 1},
     
         }
    
    
return GVARdefinition    