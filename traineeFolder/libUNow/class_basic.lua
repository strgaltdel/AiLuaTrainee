--- The lua library "class_basic.lua" is licensed under the 3-clause BSD license (aka "new BSD")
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

-- Rev 0.5, Apr 2024

-- ..... (xx,Y1,Yoffset, Area, frameX,theme, layout, text,col)


LoadedClass_Basic   = true

local basic = {}

setmetatable(basic, basic)
basic.__index = basic

function basic:__call(tab)
    local obj = {}
    obj.tab = tab or {}
    setmetatable(obj, basic)
    return obj
end



-- **************************************************************************************
-- *************************      methods     ********************************
-- **************************************************************************************


-- ***********   					get txType
function basic:getDispType()
	local detectSys = system.getVersion()
	local DISP_X20 <const> 		= 1
	local DISP_X18 <const> 		= 2
	local DISP_HORUS <const> 	= 3
	--print("SYSTEM",detectSys.board)
	-- void
	if detectSys.board == "X12" or detectSys.board == "X10EXPRESS" then return "X12",DISP_HORUS end
	if detectSys.board == "X18S" or detectSys.board == "X18" then return "X18", DISP_X18 end
	return "X20", DISP_X20
end



-- ***********   					name (topLight)
function basic:xsample(a,b,c)

	return c,b,a
end






return basic              -- return class

