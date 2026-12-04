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

function Layout.buttonTop(width: number, height: number, compact: boolean): number
	return if compact and width < 660 and height < 420 then 84 else Layout.Margin
end

function Layout.buttonRight(width: number, height: number, compact: boolean): number
	return if Layout.buttonTop(width, height, compact) == Layout.Margin then Layout.Margin else 132
end

function Layout.onboardingRight(width: number, height: number, compact: boolean): number
	return width - (if Layout.buttonTop(width, height, compact) == Layout.Margin then Layout.ButtonWidth + 2 * Layout.Margin else Layout.Margin)
end

function Layout.mobileStatus(width: number, height: number, scale: number, actionVisible: boolean, isSweep: boolean): (boolean, number, boolean)
	local split = isSweep and width >= 370
	local offset = if split then 146 elseif actionVisible then 174 else 114
	return split, offset, height - offset - 28 >= 16 + 195 * scale
end

return Layout
