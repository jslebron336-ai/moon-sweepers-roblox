--!strict
local SweepPattern = {}

function SweepPattern.score(pattern: string?, reach: number, spread: number?, dx: number, dz: number,
	fx: number, fz: number, aimX: number, aimZ: number): number?
	local distance = dx * dx + dz * dz
	if distance > reach * reach then
		return nil
	end
	if pattern == "Pull" then
		return distance
	end
	local forward = dx * fx + dz * fz
	if pattern == "Fan" and forward < math.sqrt(distance) * (spread or 0.5) then
		return nil
	end
	if pattern == "Strip" then
		if forward < 0 or math.abs(dx * fz - dz * fx) > (spread or 8) then
			return nil
		end
		return distance
	end
	return (dx - aimX) ^ 2 + (dz - aimZ) ^ 2
end

return SweepPattern
