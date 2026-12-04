local StationLayout = { halfWidth = 7.05, halfDepth = 7.5, terminalZ = -4.6, terminalHeight = 3.05, ceiling = 8.6 }

function StationLayout.inside(x: number, yFromTerminal: number, zFromTerminal: number): boolean
	local y = StationLayout.terminalHeight + yFromTerminal
	return math.abs(x) < StationLayout.halfWidth
		and y > 0 and y < StationLayout.ceiling
		and math.abs(zFromTerminal + StationLayout.terminalZ) < StationLayout.halfDepth
end

return StationLayout
