local StationCard = {}

local specs = {
	depot = {"↓", "01  DEPOT", "SELL DUST"},
	tools = {"✦", "02  TOOLS", "UPGRADE SWEEPER"},
	storage = {"▣", "03  BACKPACK", "UPGRADE CARGO"},
	drone = {"◇", "05  DRONES", "OPEN DRONE BAY"},
}

StationCard.Height = 96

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

function StationCard.clearance(touch)
	return if touch then 74 else 108
end

function StationCard.bannerScale(height, clearance)
	return math.clamp((height - clearance - StationCard.Height - 20) / 93, 0.1, 1)
end

function StationCard.fit(width, height, touch, hudRight, hudBottom, rightLimit, jump)
	local bottom = height - StationCard.clearance(touch)
	local top = bottom - StationCard.Height
	local left = if top < hudBottom + 8 then hudRight + 8 else 12
	local right = rightLimit
	if jump and top < jump.bottom + 8 and bottom > jump.top - 8 then
		right = math.min(right, jump.left - 8)
	end
	local cardWidth = math.max(0, math.min(316, right - left))
	return math.clamp((width - cardWidth) / 2, left, math.max(left, right - cardWidth)), bottom, cardWidth
end

return StationCard
