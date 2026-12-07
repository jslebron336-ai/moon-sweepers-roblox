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

function MobileActionLayout.bannerScale(width: number, stackTop: number?, objective: boolean): (number, number, number, boolean)
	local scale = math.clamp((width - 20) / 328, 0.55, 1)
	local objectiveHeight = 62
	local offset = if objective then 12 else 5
	if stackTop then
		local available = stackTop - offset - 5
		if objective and available < (51 + objectiveHeight) * 0.58 then objectiveHeight = 30 end
		local height = 51 + (if objective then objectiveHeight else 0)
		if objective and available < height * 0.58 then
			local sideScale = math.min(1, (width - 28) / 656, math.max(0.35, (stackTop - 10) / 51))
			return sideScale, objectiveHeight, 10 + 51 * sideScale, true
		end
		scale = math.clamp(available / height, math.min(scale, 0.58), scale)
	end
	return scale, objectiveHeight, offset + (51 + (if objective then objectiveHeight else 0)) * scale + 5, false
end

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
