local MobileActionLayout = {}

function MobileActionLayout.fit(width: number, height: number, jumpLeft: number?)
	local right = math.min(width - 148, if jumpLeft then jumpLeft - 12 else width)
	local scale = math.clamp(math.min(height / 360, (right - 22) / 158), 0.65, 1)
	local sweepSize, autoSize = math.round(92 * scale), math.round(66 * scale)
	return right, 76, sweepSize, right - sweepSize - 12, autoSize
end

return MobileActionLayout
