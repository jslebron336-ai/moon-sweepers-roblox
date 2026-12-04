--!strict
local Layout = {}

Layout.ButtonWidth = 112
Layout.ButtonHeight = 48
Layout.Margin = 8

function Layout.compact(touch: boolean, width: number, height: number): boolean
	return touch or width < 650 or height < 470
end

function Layout.panel(width: number, height: number, compact: boolean): (number, number)
	local panelHeight = if compact then 260 else 302
	return panelHeight, math.clamp(math.min((width - 28) / 372, (height - 24) / panelHeight), 0, 1)
end

function Layout.buttonTop(touch: boolean): number
	return if touch then Layout.Margin else 215
end

function Layout.mobileHudBottom(scale: number): number
	return 60 + 150 * scale
end

function Layout.cameraTop(width: number): number
	return if width >= 650 then 8 else 84
end

function Layout.sweepCenter(width: number): number
	return math.min(width * 0.78, width - 150)
end

function Layout.mobileStatus(width: number, height: number, scale: number, actionVisible: boolean, isSweep: boolean): (boolean, number, boolean)
	local split = isSweep and width >= 370
	local offset = if split then 146 elseif actionVisible then 174 else 114
	local statusBottom = height - offset
	local clear = if width >= 830 and not actionVisible then statusBottom - 28 >= 84
		else statusBottom - 28 >= Layout.mobileHudBottom(scale) + 6
	return split, offset, clear
end

function Layout.compactCargoCenter(width: number, height: number, scale: number, offset: number): number?
	local halfWidth = 83
	local hudRight = 9 + 316 * scale
	local center = math.max(width / 2, hudRight + Layout.Margin + halfWidth)
	if height - offset - 28 >= 84 and center + halfWidth <= width - Layout.Margin then
		return center
	end
	return nil
end

return Layout
