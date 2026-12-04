local StationApproach = {}

function StationApproach.inside(doorX, doorZ, targetX, targetZ, playerX, playerZ)
	local dx, dz = targetX - doorX, targetZ - doorZ
	local length = math.sqrt(dx * dx + dz * dz)
	if length < 1 then
		return true
	end
	local x, z = playerX - doorX, playerZ - doorZ
	local depth = (x * dx + z * dz) / length
	local side = (x * dz - z * dx) / length
	return depth >= 1.25 and depth <= length + 3 and math.abs(side) <= 6
end

return StationApproach
