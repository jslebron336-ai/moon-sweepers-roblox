local Map = {}

function Map.scale(width, height, spanX, spanZ, tileSize, minimumPixels)
	return math.max((minimumPixels or 3) / tileSize, math.min((width - 14) / spanX, (height - 14) / spanZ))
end

function Map.encode(tiles)
	local cells = table.create(#tiles)
	for i, tile in tiles do
		cells[i] = if tile.remaining == 0 then "2" elseif tile.remaining < tile.original then "1" else "0"
	end
	return table.concat(cells)
end

function Map.counts(cells)
	local clean, partial = 0, 0
	for i = 1, #cells do
		local cell = string.byte(cells, i)
		if cell == 50 then
			clean += 1
		elseif cell == 49 then
			partial += 1
		end
	end
	return clean, partial, #cells - clean - partial
end

function Map.cellPosition(zone, tileSize, index)
	local column = (index - 1) % zone.columns
	local row = math.floor((index - 1) / zone.columns)
	return zone.centerX + (column - (zone.columns - 1) / 2) * tileSize, zone.firstRowZ + row * tileSize
end

function Map.project(x, z, minX, minZ, maxX, maxZ)
	local u, v = (x - minX) / (maxX - minX), (z - minZ) / (maxZ - minZ)
	if u >= 0 and u <= 1 and v >= 0 and v <= 1 then
		return u, v
	end
	return nil, nil
end

function Map.sameCrew(a, b)
	return a ~= nil and a == b
end

return Map
