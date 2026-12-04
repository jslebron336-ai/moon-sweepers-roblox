local RegolithTrail = {}

function RegolithTrail.topOffset(x, z, pixelsPerStud)
	return -z * pixelsPerStud, x * pixelsPerStud
end

function RegolithTrail.style(remaining, original, tileSize, variation)
	local cleared = 1 - remaining / original
	local width = tileSize * (0.85 + 0.94 * math.sqrt(cleared))
	return width * (1 + variation), width, 1 - 0.36 * math.sqrt(cleared)
end

function RegolithTrail.dustTransparency(remaining, original)
	return 1 - 0.46 * math.clamp(remaining / original, 0, 1)
end

return RegolithTrail
