local Layout = {}

Layout.Margin = 8
Layout.DockWidth = 128
Layout.DockRight = 10

function Layout.dockTop(topInset, originY)
	return math.max(0, topInset - originY) + Layout.Margin
end

function Layout.touchControls(width, height, scale, jump)
	local sweepWidth, autoWidth = 92 * scale, 66 * scale
	local rowWidth = sweepWidth + 9 + autoWidth
	local right = width - Layout.DockWidth - Layout.DockRight - Layout.Margin
	local bottom = height - 76
	if jump and bottom > jump.top - Layout.Margin and bottom - sweepWidth < jump.bottom + Layout.Margin
		and right > jump.left - Layout.Margin and right - rowWidth < jump.right + Layout.Margin then
		if jump.left - Layout.Margin - rowWidth >= Layout.Margin then
			right = jump.left - Layout.Margin
		else
			bottom = jump.top - Layout.Margin
		end
	end
	return right, bottom, right - sweepWidth - 9, bottom - sweepWidth
end

function Layout.cargoPlacement(width, height, clearance, hasStation, hudRight, hudBottom, autoLeft)
	local bottom = height - clearance - (if hasStation then 48 else 0)
	local left = if bottom - 27 < hudBottom + Layout.Margin then hudRight + Layout.Margin else Layout.Margin
	local right = if autoLeft then autoLeft - Layout.Margin else width - Layout.Margin
	local pillWidth = math.max(0, math.min(206, right - left))
	return math.clamp(width / 2, left + pillWidth / 2, math.max(left, right) - pillWidth / 2), bottom, pillWidth
end

return Layout
