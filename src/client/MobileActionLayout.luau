local MobileActionLayout = {}

MobileActionLayout.dockWidth = 128
MobileActionLayout.dockRightInset = 10
MobileActionLayout.hammerWidth = 220
MobileActionLayout.hammerHeight = 44
MobileActionLayout.hammerBottom = 76

function MobileActionLayout.launcher(width: number)
	local narrow = width < 690
	return if narrow then 2 else 4, if narrow then 36 else 44, if width < 520 then 105 else 8
end

function MobileActionLayout.statsTop(width: number): number
	local columns, size, top = MobileActionLayout.launcher(width)
	return top + 49 + (4 / columns) * (size + 5) + 6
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
	sweepRight: number, sweepSize: number, autoRight: number, autoSize: number, hammer: boolean?): number
	if hammer then
		return MobileActionLayout.hammerBottom + MobileActionLayout.hammerHeight + 8
	end
	local left, right = (width - promptWidth) / 2, (width + promptWidth) / 2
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

return MobileActionLayout
