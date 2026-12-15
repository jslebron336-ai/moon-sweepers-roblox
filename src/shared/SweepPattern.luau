--!strict
local SweepPattern = {}

function SweepPattern.target(pattern: string?, reach: number, fx: number, fz: number, dx: number?, dz: number?,
	clampAim: (number, number, number) -> (number?, number?)): (number, number)
	if pattern ~= "Pull" and dx and dz then
		local x, z = clampAim(dx, dz, reach)
		if x and z then
			return x, z
		end
	end
	return fx * 4, fz * 4
end

function SweepPattern.previewBox(pattern: string?, reach: number, spread: number?, tiles: number, tileSize: number): (number, number, number?)
	if pattern == "Pull" then
		return reach * 2, reach * 2, 0
	elseif pattern == "Strip" then
		return math.min(reach, spread or 8) * 2, reach, reach / 2
	elseif pattern == "Fan" then
		return 2 * reach * math.sqrt(1 - (spread or 0.5) ^ 2), reach, reach / 2
	end
	local span = math.min(2 * reach, tileSize * math.sqrt(tiles))
	return span, span, nil
end

function SweepPattern.score(pattern: string?, reach: number, spread: number?, dx: number, dz: number,
	fx: number, fz: number, aimX: number, aimZ: number, width: number?): number?
	if width and width ~= 1 then
		local stretch = 1 / width - 1
		local side = (dx * fz - dz * fx) * stretch
		local aimSide = (aimX * fz - aimZ * fx) * stretch
		dx, dz = dx + side * fz, dz - side * fx
		aimX, aimZ = aimX + aimSide * fz, aimZ - aimSide * fx
	end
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
