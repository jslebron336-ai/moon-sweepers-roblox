--!strict
local Grid = {}
type Zone = { centerX: number, firstRowZ: number, columns: number, rows: number }

function Grid.window(zone: Zone, size: number, x: number, z: number, reach: number): (number, number, number, number)
	local column = (x - zone.centerX) / size + (zone.columns + 1) / 2
	local row = (z - zone.firstRowZ) / size + 1
	local radius = reach / size
	return math.max(1, math.ceil(column - radius)), math.min(zone.columns, math.floor(column + radius)),
		math.max(1, math.ceil(row - radius)), math.min(zone.rows, math.floor(row + radius))
end

function Grid.nearby<T>(tiles: { T }, zone: Zone, size: number, x: number, z: number, reach: number): () -> T?
	local left, right, top, bottom = Grid.window(zone, size, x, z, reach)
	local column, row = left, top
	return function()
		if column > right or row > bottom then return nil end
		local tile = tiles[(row - 1) * zone.columns + column]
		column += 1
		if column > right then
			column, row = left, row + 1
		end
		return tile
	end
end

return Grid
