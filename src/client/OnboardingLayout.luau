--!strict
local Layout = {}

function Layout.fit(width: number, height: number, touch: boolean, hudBottom: number): (number, number, number, number, boolean, number?)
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
	local right = width - (if touch and width >= 650 then 128 else 8)
	local cardWidth = math.clamp(width - 16, 0, 286)
	local centered = (width - cardWidth) / 2
	if right - hudRight - 8 >= 258 then
		local x = math.clamp(centered, hudRight + 8, right - 258)
		return x, 8, math.min(cardWidth, right - x), cardHeight, true, bottom
	end
	local belowHud = if touch then hudBottom + 8 else 271
	if belowHud + cardHeight <= bottom then
		return centered, belowHud, cardWidth, cardHeight, true, bottom
	end
	local x = math.max(if touch then 128 else 8, math.min(centered, right - 258))
	return x, 8, math.max(0, math.min(cardWidth, right - x)), cardHeight, true, bottom
end

return Layout
