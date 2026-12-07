local MobileActionLayout = {}

MobileActionLayout.dockWidth = 128
MobileActionLayout.dockRightInset = 10
MobileActionLayout.hammerWidth = 220
MobileActionLayout.hammerHeight = 44
MobileActionLayout.hammerBottom = 76
MobileActionLayout.droneBottom = 148
MobileActionLayout.cargoPillWidth = 206
MobileActionLayout.cargoPillHeight = 27
MobileActionLayout.cargoPillOffset = 48
MobileActionLayout.narrowHudTop = 133
MobileActionLayout.hotbarHeight = 58
MobileActionLayout.hotbarBottom = 8
MobileActionLayout.shortHotbarScale = 0.5
MobileActionLayout.factoryLineHeight = 10

function MobileActionLayout.launcher(width: number)
	local narrow = width < 690
	return if narrow then 3 else 4, if narrow then 36 else 44, if width < 520 then MobileActionLayout.narrowHudTop else 8
end

function MobileActionLayout.mapPosition(width: number): (number, number)
	local _, size, top = MobileActionLayout.launcher(width)
	if top == 8 and (width - 328) / 2 < 127 + size then
		return width - size - 10, top + 60
	end
	return 127, top
end

function MobileActionLayout.statsTop(width: number): number
	local columns, size, top = MobileActionLayout.launcher(width)
	return top + 49 + math.ceil(5 / columns) * (size + 5) + 6
end

function MobileActionLayout.launcherPosition(width: number, order: number): (number, number)
	local columns, size, top = MobileActionLayout.launcher(width)
	return 10 + (order - 1) % columns * (size + 5), top + 49 + math.floor((order - 1) / columns) * (size + 5)
end

function MobileActionLayout.statsScale(width: number, height: number, cardLeft: number, cardWidth: number): number
	local dockLeft = width - MobileActionLayout.dockRightInset - MobileActionLayout.dockWidth
	return math.min(math.clamp(math.min(width / 480, height / 420), 0.72, 1),
		math.max(0, dockLeft - 12 - cardLeft) / cardWidth)
end

function MobileActionLayout.fit(width: number, height: number, jumpLeft: number?)
	local gap = 32
	local dockLeft = width - MobileActionLayout.dockRightInset - MobileActionLayout.dockWidth
	local right = math.min(dockLeft - 12, if jumpLeft then jumpLeft - 12 else width)
	local scale = math.clamp(math.min(height / 360, (right - 8 - gap) / 158), 0, 1)
	local sweepSize, autoSize = math.round(92 * scale), math.round(66 * scale)
	return right, if width < 440 then 108 else 76, sweepSize, right - sweepSize - gap, autoSize
end

function MobileActionLayout.promptClearance(width: number, promptWidth: number, buttonBottom: number,
	sweepRight: number, sweepSize: number, autoRight: number, autoSize: number, hammer: boolean?, center: number?): number
	if hammer then
		return MobileActionLayout.hammerBottom + MobileActionLayout.hammerHeight + 8
	end
	local mid = center or width / 2
	local left, right = mid - promptWidth / 2, mid + promptWidth / 2
	local clearance = 75
	if sweepSize > 0 and right > sweepRight - sweepSize and left < sweepRight then
		clearance = math.max(clearance, buttonBottom + sweepSize + 8)
	end
	if autoSize > 0 and right > autoRight - autoSize and left < autoRight then
		clearance = math.max(clearance, buttonBottom + autoSize + 8)
	end
	return clearance
end

function MobileActionLayout.hammerRow(width: number): (number, number)
	local right = width - MobileActionLayout.dockRightInset - MobileActionLayout.dockWidth - 12
	local rowWidth = math.clamp(right - 8, 0, MobileActionLayout.hammerWidth)
	return math.min(width / 2, right - rowWidth / 2), rowWidth
end

function MobileActionLayout.shortLandscape(width: number, height: number): boolean
	return width > height and height <= 360
end

function MobileActionLayout.buildBottom(width: number, height: number): number
	return if MobileActionLayout.shortLandscape(width, height)
		then math.ceil(MobileActionLayout.hotbarBottom + MobileActionLayout.hotbarHeight * MobileActionLayout.shortHotbarScale) + 4
		else MobileActionLayout.hammerBottom
end

function MobileActionLayout.landscape(width: number, height: number, jumpLeft: number?, action: boolean, full: boolean)
	local dock = { x = 10, y = 8, width = 112 }
	local map = { x = width - 44, y = 8, width = 34 }
	local left, right = dock.x + dock.width + 8, width - 82
	local laneWidth = math.max(1, right - left)
	local center = left + laneWidth / 2
	local pairedActionWidth = math.min(184, (laneWidth - 6) * 0.47)
	local trayReserve = math.max(42 * pairedActionWidth / 184, MobileActionLayout.cargoPillHeight)
	local toastHeight, factoryHeight = 22, 3 * MobileActionLayout.factoryLineHeight
	local bottom = MobileActionLayout.buildBottom(width, height)
	local upperLimit = height - bottom - MobileActionLayout.hammerHeight - 2
	local headerScale = math.min(1, laneWidth / 328, math.max(0.32, (upperLimit - 19 - trayReserve - factoryHeight) / 85))
	local objectiveY = 5 + 51 * headerScale + 5
	local trayY = objectiveY + 34 * headerScale + 6
	local actionWidth = if action and full then pairedActionWidth
		else math.min(laneWidth, math.max(pairedActionWidth, 184 * MobileActionLayout.cargoPillHeight / 42))
	local cargoWidth = math.min(MobileActionLayout.cargoPillWidth, if action and full then laneWidth - 6 - actionWidth else laneWidth)
	local trayWidth = actionWidth + cargoWidth + 6
	local actionX = if full then center - (trayWidth - actionWidth) / 2 else center
	local cargoX = if action then center + (trayWidth - cargoWidth) / 2 else center
	local actionHeight = 42 * actionWidth / 184
	local trayHeight = math.max(if action then actionHeight else 0, if full then MobileActionLayout.cargoPillHeight else 0)
	local feedbackY = trayY + trayReserve + 3
	local feedbackWidth = math.min(356, laneWidth)
	local factoryWidth = math.floor((feedbackWidth - 6) * 0.53)
	local feedbackLeft = center - feedbackWidth / 2
	local toast = { x = feedbackLeft + factoryWidth + 6, y = feedbackY, width = feedbackWidth - factoryWidth - 6, height = toastHeight }
	local factory = { x = feedbackLeft, y = feedbackY, width = factoryWidth, height = factoryHeight }
	local rightEdge, _, sweepSize, _, autoSize = MobileActionLayout.fit(width, height, jumpLeft)
	local controlHeight = math.max(0, height - bottom - feedbackY - toast.height - 4)
	sweepSize, autoSize = math.min(sweepSize, controlHeight), math.min(autoSize, controlHeight)
	return {
		dock = dock, map = map, toast = toast, factory = factory,
		statsY = 139, statsScale = math.min(0.68, (height - 139 - 4) / 148),
		center = center, headerScale = headerScale, objectiveY = objectiveY,
		sectorScale = 0.65, sectorY = 48,
		actionX = actionX, actionWidth = actionWidth, cargoX = cargoX, cargoWidth = cargoWidth,
		trayBottom = trayY + trayHeight,
		rightEdge = rightEdge, autoRight = rightEdge - sweepSize - 32, bottom = bottom,
		sweepSize = sweepSize, autoSize = autoSize,
	}
end

function MobileActionLayout.promptStack(width: number, height: number, clearance: number, action: boolean, full: boolean,
	statsScale: number, stackWidth: number)
	local bottom = clearance + (if action and full then MobileActionLayout.cargoPillOffset else 0)
	local stackTop = height - bottom - (if full then MobileActionLayout.cargoPillHeight else 42)
	local statsBottom = MobileActionLayout.statsTop(width) + MobileActionLayout.droneBottom * statsScale
	local statsRight = 10 + 151 * statsScale
	local left = (width - stackWidth) / 2
	if stackTop < statsBottom + 8 and left < statsRight + 8 then
		local available = width - 10 - (statsRight + 8)
		if available > 0 then
			local size = math.min(stackWidth, available)
			return width - 10 - size / 2, size
		end
	end
	return width / 2, stackWidth
end

return MobileActionLayout
