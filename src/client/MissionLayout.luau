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

function Layout.waypointCenter(x, y, width, height, safeLeft, safeTop, safeRight, safeBottom, obstacles)
	local halfWidth, halfHeight = width / 2, height / 2
	local margin = Layout.Margin
	local left, right = safeLeft + halfWidth + margin, safeRight - halfWidth - margin
	local top, bottom = safeTop + halfHeight + margin, safeBottom - halfHeight - margin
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
	if clear(startX, startY) then
		return startX, startY
	end

	local xs, ys = {startX}, {startY}
	for _, rect in obstacles do
		local ox, oy, ow, oh = table.unpack(rect)
		if ow > 0 and oh > 0 then
			table.insert(xs, math.clamp(ox - halfWidth - margin, left, right))
			table.insert(xs, math.clamp(ox + ow + halfWidth + margin, left, right))
			table.insert(ys, math.clamp(oy - halfHeight - margin, top, bottom))
			table.insert(ys, math.clamp(oy + oh + halfHeight + margin, top, bottom))
		end
	end
	local bestX, bestY, nearest = startX, startY, math.huge
	for _, px in xs do
		for _, py in ys do
			local distance = (px - x) ^ 2 + (py - y) ^ 2
			if (distance < nearest or (distance == nearest and (py < bestY or (py == bestY and px < bestX))))
				and clear(px, py) then
				bestX, bestY, nearest = px, py, distance
			end
		end
	end
	return bestX, bestY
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
