local Layout = {}

Layout.Margin = 8
Layout.DockWidth = 128
Layout.DockRight = 10
Layout.FullCargoName = "Full cargo capsule"

function Layout.overlaps(x, y, width, height, otherX, otherY, otherWidth, otherHeight)
	return width > 0 and height > 0 and otherWidth > 0 and otherHeight > 0
		and x < otherX + otherWidth and otherX < x + width
		and y < otherY + otherHeight and otherY < y + height
end

function Layout.compassCenter(width, labelWidth, angle)
	local travel = math.max(0, (width - labelWidth) / 2 - Layout.Margin)
	return width / 2 + math.clamp(angle / 85, -1, 1) * travel
end

function Layout.waypointLift(x, y, width, height, cargoX, cargoY, cargoWidth, cargoHeight)
	if Layout.overlaps(x, y, width, height, cargoX, cargoY, cargoWidth, cargoHeight) then
		return y + height - cargoY + Layout.Margin
	end
	return 0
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
