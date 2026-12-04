local Style = {}

Style.icons = {
	shop = "rbxasset://textures/ui/Backpack/Backpack@2x.png",
	missions = "rbxasset://textures/ui/MenuBar/icon_leaderboard.png",
	outfits = "rbxasset://textures/ui/MenuBar/icon_standing.png",
	camera = "rbxasset://textures/ui/ScreenshotHud/Camera@3x.png",
	moons = "rbxasset://textures/whiteCircle.png",
}

Style.depth = 4

function Style.content(columns, width, height)
	local faceWidth, faceHeight = width - 2, height - Style.depth - 2
	if columns == 2 then
		local icon = 23
		return math.floor((faceWidth - icon) / 2), 1, icon, 3, 24, faceWidth - 6, faceHeight - 24
	end
	local icon = 34
	return 5, math.floor((faceHeight - icon) / 2), icon, 44, 2, faceWidth - 49, faceHeight - 4
end

return Style
