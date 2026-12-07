local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MobileActionLayout = require(script.Parent.MobileActionLayout)
local Style = require(script.Parent.ButtonStyle)
local Dock = {}
local panel
local make = Style.make

local function drawIcon(parent, kind)
	local white = Color3.fromRGB(255, 247, 220)
	local amber = Color3.fromRGB(255, 180, 66)
	local cyan = Color3.fromRGB(100, 227, 255)
	local violet = Color3.fromRGB(176, 132, 255)
	local mint = Color3.fromRGB(96, 242, 195)
	local function block(x, y, w, h, color, radius, angle)
		local part = make("Frame", parent, {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = color, BorderSizePixel = 0, Rotation = angle or 0,
		})
		make("UICorner", part, { CornerRadius = UDim.new(0, radius) })
	end
	if kind == "shop" then
		block(10, 5, 14, 13, amber, 5)
		block(13, 8, 8, 8, Style.ink, 4)
		block(6, 12, 22, 17, amber, 4)
		block(8, 13, 18, 4, white, 2)
		block(13, 20, 8, 4, Style.ink, 2)
	elseif kind == "missions" then
		block(7, 7, 20, 23, white, 4)
		block(11, 4, 12, 7, cyan, 3)
		block(11, 15, 4, 7, cyan, 2, -40)
		block(16, 14, 4, 10, cyan, 2, 39)
		block(11, 25, 12, 2, Style.ink, 1)
	elseif kind == "outfits" then
		block(4, 9, 11, 10, violet, 2, -30)
		block(19, 9, 11, 10, violet, 2, 30)
		block(9, 7, 16, 21, violet, 3)
		block(13, 6, 8, 6, Style.ink, 3)
		block(12, 20, 10, 4, white, 2)
	elseif kind == "map" then
		block(5, 9, 8, 17, cyan, 2, -12)
		block(13, 8, 8, 17, white, 2, 10)
		block(21, 7, 8, 17, cyan, 2, -12)
	elseif kind == "settings" then
		for row = 0, 2 do
			block(5, 8 + row * 8, 24, 2, cyan, 1)
			block(10 + row % 2 * 10, 5 + row * 8, 5, 8, white, 2)
		end
	elseif kind == "camera" then
		block(10, 7, 12, 8, amber, 3)
		block(4, 11, 26, 16, white, 4)
		block(11, 12, 14, 14, Style.ink, 7)
		block(14, 15, 8, 8, cyan, 4)
		block(15, 16, 3, 3, white, 2)
	else
		block(6, 6, 22, 22, mint, 11)
		block(11, 10, 7, 6, cyan, 4)
		block(20, 15, 5, 5, Style.ink, 3)
		block(11, 19, 7, 6, cyan, 4)
		block(25, 5, 4, 4, white, 2)
	end
end

function Dock.add(playerGui, order, kind, title, tint, key)
	if not panel then
		local screen = make("ScreenGui", playerGui, {
			Name = "Lunar Action Dock", ResetOnSpawn = false, DisplayOrder = 7,
			ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		})
		panel = make("Frame", screen, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	end

	local isShop = kind == "shop"
	local desktop = not UserInputService.TouchEnabled
	local shortcut = desktop and key ~= nil
	local labeled = isShop or shortcut
	local button = make("TextButton", panel, {
		Name = title, LayoutOrder = order,
		Text = "", BorderSizePixel = 0, BackgroundColor3 = tint,
	})
	local function fit()
		local width, height = panel.AbsoluteSize.X, panel.AbsoluteSize.Y
		if not desktop and MobileActionLayout.shortLandscape(width, height) then
			local layout = MobileActionLayout.landscape(width, height, nil, false, false)
			if isShop or kind == "map" then
				local item = if isShop then layout.dock else layout.map
				button.Size = UDim2.fromOffset(item.width, if isShop then 44 else 34)
				button.Position = UDim2.fromOffset(item.x, item.y)
			else
				button.Size = UDim2.fromOffset(36, 36)
				button.Position = UDim2.fromOffset(10 + (order - 1) % 3 * 41, 57 + math.floor((order - 1) / 3) * 41)
			end
			return
		end
		local _, size, top = MobileActionLayout.launcher(width)
		if desktop then
			button.Size = if labeled then UDim2.fromOffset(112, 44) else UDim2.fromOffset(44, 44)
			button.Position = if isShop then UDim2.fromOffset(10, top)
				elseif shortcut then UDim2.fromOffset(10, top + (if kind == "map" then 49 else 98))
				else UDim2.fromOffset(10 + (order - 1) % 4 * 49, top + 147)
			return
		end
		button.Size = if isShop then UDim2.fromOffset(112, 44) else UDim2.fromOffset(size, size)
		button.Position = if isShop then UDim2.fromOffset(10, top)
			elseif kind == "map" then UDim2.fromOffset(MobileActionLayout.mapPosition(panel.AbsoluteSize.X))
			else UDim2.fromOffset(MobileActionLayout.launcherPosition(panel.AbsoluteSize.X, order))
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local body = Style.face(button, UDim.new(0, 10), false, true)
	local icon = make("Frame", body, {
		AnchorPoint = if labeled then Vector2.new(0, 0.5) else Vector2.new(0.5, 0.5),
		Position = UDim2.new(if labeled then 0 else 0.5, if labeled then 6 else 0, 0.5, -2),
		Size = UDim2.fromOffset(34, 34), BackgroundColor3 = Style.ink, BorderSizePixel = 0,
	})
	make("UICorner", icon, { CornerRadius = UDim.new(0, 8) })
	drawIcon(icon, kind)
	if shortcut then
		local label = make("TextLabel", body, {
			Position = UDim2.fromOffset(44, 0), Size = UDim2.fromOffset(44, 39),
			Text = title, TextColor3 = Style.ink, TextScaled = true,
			Font = Enum.Font.SourceSansBold, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
		})
		make("UITextSizeConstraint", label, { MaxTextSize = 17 })
		make("TextLabel", body, {
			Position = UDim2.fromOffset(88, 0), Size = UDim2.fromOffset(22, 39),
			Text = "[" .. key .. "]", TextColor3 = Style.ink, TextSize = 14,
			Font = Enum.Font.SourceSansBold, BackgroundTransparency = 1,
		})
	elseif isShop then
		make("TextLabel", body, {
			Position = UDim2.fromOffset(45, 0), Size = UDim2.fromOffset(62, 39),
			Text = title, TextColor3 = Style.ink, TextSize = 17,
			Font = Enum.Font.SourceSansBold, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
	if kind ~= "missions" then
		return button
	end

	local badge = make("TextLabel", button, {
		Position = UDim2.new(1, -8, 0, 5), AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(19, 19), BackgroundColor3 = Color3.fromRGB(228, 51, 77),
		BorderSizePixel = 0, Visible = false, Text = "", TextColor3 = Color3.new(1, 1, 1),
		TextSize = 14, Font = Enum.Font.GothamBold, ZIndex = 2,
	})
	make("UICorner", badge, { CornerRadius = UDim.new(1, 0) })
	make("UIStroke", badge, { Color = Style.ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local badgeScale = make("UIScale", badge, { Scale = 1 })
	return button, function(count)
		if badge.Visible == (count > 0) and badge.Text == tostring(count) then
			return
		end
		badge.Text, badge.Visible = tostring(count), count > 0
		if badge.Visible then
			badgeScale.Scale = 0.55
			TweenService:Create(badgeScale, TweenInfo.new(0.34, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
end

return Dock
