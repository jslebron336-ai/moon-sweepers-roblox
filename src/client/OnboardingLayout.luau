--!strict
local Layout = {}

function Layout.fit(width: number, height: number, touch: boolean): (number, number, number, number, boolean, number?)
	local compact = touch or width < 650 or height < 470
	local scale = if compact then math.clamp(math.min(width / 520, height / 470), 0.71, 1) else 1
	if not compact then
		local cardWidth = math.clamp(width - 18, 190, 324)
		if width >= cardWidth + 2 * (316 * scale + 18) then
			return (width - cardWidth) / 2, 12, cardWidth, 76, false, nil
		end
		return 9, 24 + 245 * scale, cardWidth, 76, false, nil
	end

	local cardHeight = 68
	local bottom = height - 174
	local hudRight = 9 + 316 * (if touch then scale else 1)
	local hudBottom = if touch then 8 + 195 * scale else 207
	local cardWidth = math.clamp(width - 16, 0, 286)
	local centered = (width - cardWidth) / 2
	if width - hudRight - 16 >= 258 then
		local x = math.max(centered, hudRight + 8)
		return x, 8, math.min(cardWidth, width - x - 8), cardHeight, true, bottom
	end
	local belowHud = hudBottom + 8
	local y = if belowHud + cardHeight <= bottom then belowHud else 8
	return centered, y, cardWidth, cardHeight, true, bottom
end

return Layout
