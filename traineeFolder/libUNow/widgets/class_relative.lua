
rel = {}


-- "helper"
local function initArea(area)
	area ={
			x=nil,
			y=nil,
			w=nil,
			h=nil
			}
	return area
end



---------------
-- convert relative to display size given coordinates into absolute pixel values, >> display depend. coordinates (invalidate area)
---------------
function rel:Rel2AbsArea(xRel,yRel,w,h,frme)

	local xAbs  	= math.floor(xRel/100*frme.w + frme.x +0.5)
	local yAbs  	= math.floor(yRel/100*frme.h + frme.y +0.5)
	local wid  		= math.floor(w/100*frme.w  +0.5)
	local heig 		= math.floor(h/100*frme.h  +0.5)
--	print("/// area calc",xAbs,yAbs,wid,heig)
	return xAbs,yAbs,wid,heig
	--return {xAbs,yAbs,wid,heig}
end



---------------
-- calculate refresh / invalidate area in absolute coordinates, based on relative input values (e.g. w=50: 50% of frame width)
---------------
function rel:initArea(Area, label, page,x,y,w,h, frameX)
	--print("Got area",Area, label, newpage,x,y,w,h, frameX)
    if page == nil then                             -- widget has one single page
        if Area[label] == nil then									
            Area[label]={}
            Area[label].x, Area[label].y, Area[label].w, Area[label].h 	= rel2abs_Area(x,y,w,h, frameX)		
    		if show then	print("**********************    130 create Area",label,Area[label].x, Area[label].y, Area[label].w, Area[label].h) end
        end
    else                                            -- multi page widget like tele01...
        if Area[page][label] == nil then									
            Area[page][label] = initArea(Area[page][label])
            Area[page][label].x, Area[page][label].y, Area[page][label].w, Area[page][label].h 	= rel2abs_Area(x,y,w,h, frameX)	
			if show	print("**********************    130 create Area",label,Area[label].x, Area[label].y, Area[label].w, Area[label].h)	 end
        end
    end
	show = false
    return Area
end



return rel
