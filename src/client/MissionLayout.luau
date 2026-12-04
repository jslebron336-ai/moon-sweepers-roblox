local Layout = {}

Layout.Margin = 8
Layout.DockWidth = 128
Layout.DockRight = 10

function Layout.overlaps(x, y, width, height, otherX, otherY, otherWidth, otherHeight)
	return width > 0 and height > 0 and otherWidth > 0 and otherHeight > 0
		and x < otherX + otherWidth and otherX < x + width
		and y < otherY + otherHeight and otherY < y + height
end

function Layout.compassCenter(width, labelWidth, angle)
	local travel = math.max(0, (width - labelWidth) / 2 - Layout.Margin)
	return width / 2 + math.clamp(angle / 85, -1, 1) * travel
end

local function intersection(ax, ay, aw, ah, bx, by, bw, bh)
	return math.max(ax, bx), math.max(ay, by), math.min(ax + aw, bx + bw), math.min(ay + ah, by + bh)
end

local function occludedRegions(obstacles)
	local regions = {}
	for _, rect in obstacles do
		local pieces = {rect}
		for _, region in regions do
			local remaining = {}
			for _, piece in pieces do
				local x, y, w, h = table.unpack(piece)
				local l, t, r, b = intersection(x, y, w, h, table.unpack(region))
				if l < r and t < b then
					if x < l then table.insert(remaining, {x, y, l - x, h}) end
					if r < x + w then table.insert(remaining, {r, y, x + w - r, h}) end
					if y < t then table.insert(remaining, {l, y, r - l, t - y}) end
					if b < y + h then table.insert(remaining, {l, b, r - l, y + h - b}) end
				else
					table.insert(remaining, piece)
				end
			end
			pieces = remaining
		end
		for _, piece in pieces do
			table.insert(regions, piece)
		end
	end
	return regions
end

local function waypointCenter(x, y, width, height, safeLeft, safeTop, safeRight, safeBottom, obstacles, leastOverlap)
	local halfWidth, halfHeight = width / 2, height / 2
	local margin = if leastOverlap then 0 else Layout.Margin
	local left, right = safeLeft + halfWidth + margin, safeRight - halfWidth - margin
	local top, bottom = safeTop + halfHeight + margin, safeBottom - halfHeight - margin
	if not leastOverlap and (left > right or top > bottom) then return nil end
	if left > right then left, right = (safeLeft + safeRight) / 2, (safeLeft + safeRight) / 2 end
	if top > bottom then top, bottom = (safeTop + safeBottom) / 2, (safeTop + safeBottom) / 2 end
	local startX, startY = math.clamp(x, left, right), math.clamp(y, top, bottom)
	local function clear(px, py)
		for _, rect in obstacles do
			local ox, oy, ow, oh = table.unpack(rect)
			if ow > 0 and oh > 0 and px > ox - halfWidth - margin and px < ox + ow + halfWidth + margin
				and py > oy - halfHeight - margin and py < oy + oh + halfHeight + margin then
				return false
			end
		end
		return true
	end
	if not leastOverlap and clear(startX, startY) then
		return startX, startY
	end

	local xs, ys = {startX, left, right}, {startY, top, bottom}
	for _, rect in obstacles do
		local ox, oy, ow, oh = table.unpack(rect)
		if ow > 0 and oh > 0 then
			table.insert(xs, math.clamp(ox - halfWidth - margin, left, right))
			table.insert(xs, math.clamp(ox + ow + halfWidth + margin, left, right))
			table.insert(ys, math.clamp(oy - halfHeight - margin, top, bottom))
			table.insert(ys, math.clamp(oy + oh + halfHeight + margin, top, bottom))
			if leastOverlap then
				table.insert(xs, math.clamp(ox + halfWidth, left, right))
				table.insert(xs, math.clamp(ox + ow - halfWidth, left, right))
				table.insert(ys, math.clamp(oy + halfHeight, top, bottom))
				table.insert(ys, math.clamp(oy + oh - halfHeight, top, bottom))
			end
		end
	end
	if leastOverlap then
		table.insert(xs, math.clamp(x - 1, left, right))
		table.insert(xs, math.clamp(x + 1, left, right))
		table.insert(ys, math.clamp(y - 1, top, bottom))
		table.insert(ys, math.clamp(y + 1, top, bottom))
	end
	local regions = if leastOverlap then occludedRegions(obstacles) else nil
	local bestX, bestY, nearest, leastArea = startX, startY, math.huge, math.huge
	for _, px in xs do
		for _, py in ys do
			if (leastOverlap and (px ~= x or py ~= y)) or (not leastOverlap and clear(px, py)) then
				local area = 0
				if regions then
					for _, rect in regions do
						local l, t, r, b = intersection(px - halfWidth, py - halfHeight, width, height, table.unpack(rect))
						area += math.max(0, r - l) * math.max(0, b - t)
					end
				end
				local distance = (px - x) ^ 2 + (py - y) ^ 2
				if area < leastArea or (area == leastArea and
					(distance < nearest or (distance == nearest and (py < bestY or (py == bestY and px < bestX))))) then
					bestX, bestY, nearest, leastArea = px, py, distance, area
				end
			end
		end
	end
	if not leastOverlap and nearest == math.huge then return nil end
	return bestX, bestY
end

Layout.waypointSize = { X = 166, Y = 72 }
local waypointSizes = {
	{Layout.waypointSize.X, Layout.waypointSize.Y, true},
	{Layout.waypointSize.X * 0.75, Layout.waypointSize.Y * 0.75, true},
	{Layout.waypointSize.X * 0.6, Layout.waypointSize.Y * 0.6, true},
	{38, 38, false},
}

function Layout.waypointPlacement(x, y, safeLeft, safeTop, safeRight, safeBottom, obstacles)
	for _, size in waypointSizes do
		local width, height, caption = table.unpack(size)
		local px, py = waypointCenter(x, y, width, height, safeLeft, safeTop, safeRight, safeBottom, obstacles)
		if px then
			return px, py, width, height, caption
		end
	end
	local width, height = table.unpack(waypointSizes[#waypointSizes])
	local px, py = waypointCenter(x, y, width, height, safeLeft, safeTop, safeRight, safeBottom, obstacles, true)
	return px, py, width, height, false
end

function Layout.dockGrid(available, touch, count)
	local gap, padding = 4, 10
	local normalHeight = if touch then 56 else 44
	local single = padding + count * normalHeight + math.max(0, count - 1) * gap
	local columns = if touch and single > available then 2 else 1
	local cellHeight = if columns == 2 then 44 else normalHeight
	local rows = math.ceil(count / columns)
	local content = padding + rows * cellHeight + math.max(0, rows - 1) * gap
	local visibleRows = math.max(0, math.floor((available - padding + gap) / (cellHeight + gap)))
	local wholeRows = padding + visibleRows * cellHeight + math.max(0, visibleRows - 1) * gap
	return columns, cellHeight, content, math.min(available, content, wholeRows)
end

function Layout.cargoPlacement(width, height, clearance, hasStation, hudRight, hudBottom, autoLeft)
	local bottom = height - clearance - (if hasStation then 48 else 0)
	local left = if bottom - 27 < hudBottom + Layout.Margin then hudRight + Layout.Margin else Layout.Margin
	local right = if autoLeft then autoLeft - Layout.Margin else width - Layout.Margin
	local pillWidth = math.max(0, math.min(206, right - left))
	return math.clamp(width / 2, left + pillWidth / 2, math.max(left, right) - pillWidth / 2), bottom, pillWidth
end

return Layout
