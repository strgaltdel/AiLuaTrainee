


local luac = {}

setmetatable(luac, luac)
luac.__index = luac

function luac:__call(tab)
    local obj = {}
    obj.tab = tab or {}
    setmetatable(obj, luac)
    return obj
end







-- these two functions are used to compile the lib-luas
-- (1) check if file exists
local function file_exists(name)
	local f <close> = io.open(name, "r")
	return f ~= nil
end


-- (2) compile on demand & return library
function luac:loadClass(luaFile, compile)
	local luac = luaFile.."c"
	local class
	if compile then 
		if file_exists( luac ) then
			class = dofile( luac )			-- load class "top"
		else
			system.compile( luaFile )
			class = dofile( luac )			-- load class "top"
		end
	else
		class = dofile( luaFile )			-- load class "top" as lua code
	end	
	return class
end


-- load  chunk 
function luac:loaded_chunk(luaFile,compile)
	local luac = luaFile.."c"
	if compile then 
		if file_exists( luac ) then
			return assert(loadfile(luac))
		else
			system.compile( luaFile )
			return assert(loadfile(luac))
		end
	else 
		return assert(loadfile(luaFile) ) 
	end
end 
 

return luac