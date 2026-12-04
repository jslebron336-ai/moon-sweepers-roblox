local MobileActionLayout = {}

MobileActionLayout.dockWidth = 128
MobileActionLayout.dockRightInset = 10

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

return MobileActionLayout
