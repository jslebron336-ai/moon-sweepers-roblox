local StationCard = {}

local specs = {
	depot = {"↓", "01  DEPOT", "SELL DUST"},
	tools = {"✦", "02  TOOLS", "UPGRADE SWEEPER"},
	storage = {"▣", "03  BACKPACK", "UPGRADE CARGO"},
	drone = {"◇", "05  DRONES", "OPEN DRONE BAY"},
}

StationCard.Height = 112

function StationCard.supports(id)
	return specs[id] ~= nil
end

function StationCard.holdKey(prompt, gamepad)
	return if gamepad then prompt.GamepadKeyCode else prompt.KeyboardKeyCode
end

function StationCard.get(id, rules, dust, toolLevel, packLevel, translate, text)
	local spec = specs[id]
	if not spec then
		return nil
	end
	local detail, cost
	if id == "depot" then
		detail = translate(if dust > 0 then "Convert cargo to credits" else "Cargo empty")
	elseif id == "drone" then
		detail = translate("Kestrel Mk I")
	else
		local nextTier = if id == "tools" then rules.Tools[toolLevel + 1] else rules.Packs[packLevel + 1]
		if nextTier then
			cost = translate("%d CR", nextTier.cost)
			detail = if id == "tools"
				then text("hud.station.tool_details", {name = translate(nextTier.name), tiles = nextTier.tiles})
				else text("hud.station.capacity_details", {current = rules.Packs[packLevel].capacity, next = nextTier.capacity})
		else
			detail = translate("MAX LEVEL")
		end
	end
	return {icon = spec[1], title = translate(spec[2]), action = translate(spec[3]), detail = detail, cost = cost}
end

function StationCard.fit(width, height, touch, hudRight, hudBottom)
	local bottom = height - (if touch then 62 else 68)
	local top = bottom - StationCard.Height
	local cardWidth = math.max(0, math.min(316, width - 24))
	local x = (width - cardWidth) / 2
	if top < hudBottom + 8 and x < hudRight + 8 then
		x = hudRight + 8
		cardWidth = math.max(0, math.min(cardWidth, width - x - (if touch then 132 else 12)))
	end
	local autoX, autoBottom = x + cardWidth / 2, top - 8
	local autoTop = autoBottom - 44
	if touch and (autoTop < 84 or (autoTop < hudBottom + 8 and autoX - 56 < hudRight + 8)) then
		autoX, autoBottom = width - 68, bottom
		if autoX - 56 < x + cardWidth + 8 then
			autoX, autoBottom = 68, bottom
		end
	end
	local autoFits = autoBottom - 44 >= 84 and autoX - 56 >= 8 and autoX + 56 <= width - 8
		and (autoBottom <= top or autoX + 56 <= x - 8 or autoX - 56 >= x + cardWidth + 8)
		and (autoBottom - 44 >= hudBottom + 8 or autoX - 56 >= hudRight + 8)
		and (autoX + 56 <= width - 132 or autoBottom - 44 >= math.max(132, height / 2 + 24))
	return x, bottom, cardWidth, autoX, autoBottom, autoFits
end

return StationCard
