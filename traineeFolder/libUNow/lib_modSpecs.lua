

function getModelSpecs(modelName)

local modelSpec = {}

modelSpec["Thor"]={
		rssi_warn	= nil,				-- only if not access
		rssi_alarm	= nil,				-- only if not access
		
		rxV_warn 	= 7.5,
		rxV_alarm	= 7.3,

		lipoC_warn	= 1200,				--- threshold for lipo capacity (future use)
		}
	
modelSpec["Thor E"]={
		rssi_warn	= nil,				-- only if not access
		rssi_alarm	= nil,				-- only if not access
		
		rxV_warn 	= 7.5,
		rxV_alarm	= 7.3,
	
		lipoC_warn	= 1200,				--- threshold for lipo capacity (future use)
		}
	
modelSpec["Euro Ref"]={
		rssi_warn	= nil,				-- only if not access
		rssi_alarm	= nil,				-- only if not access
		
		rxV_warn 	= 5.4,
		rxV_alarm	= 5.2,
	
		lipoC_warn	= 1200,				--- threshold for lipo capacity (future use)
		}

modelSpec["Sharon 42"]={
		rssi_warn	= nil,				-- only if not access
		rssi_alarm	= nil,				-- only if not access
		
		rxV_warn 	= 7.5,
		rxV_alarm	= 7.3,

		lipoC_warn	= 1200,				--- threshold for lipo capacity (future use)
		}			
			
modelSpec["Alpina"]={
		rssi_warn	= 50,				-- only if not access
		rssi_alarm	= 42,				-- only if not access
		
		rxV_warn 	= 5.4,
		rxV_alarm	= 5.2,

		lipoC_warn	= 1300,				--- threshold for lipo capacity (future use)
		}
	
	
modelSpec["SUIT3"]={
		rssi_warn	= 50,				-- only if not access
		rssi_alarm	= 42,				-- only if not access
		
		rxV_warn 	= 5.6,
		rxV_alarm	= 5.5,

		lipoC_warn	= 1300,				--- threshold for lipo capacity (future use)
		}


modelSpec["standard"]={
	rssi_warn	= 45,				-- only if not access
	rssi_alarm	= 42,				-- only if not access
	
	rxV_warn 	= 5.3,
	rxV_alarm	= 5.1,

	lipoC_warn	= 1300,				--- threshold for lipo capacity (future use)
	}

	if modelSpec[modelName] ~= nil then 
		return modelSpec[modelName]
	else
		return modelSpec["standard"]
	end	

end