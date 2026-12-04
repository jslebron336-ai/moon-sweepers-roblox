local touch = game:GetService("UserInputService").TouchEnabled
local TweenService = game:GetService("TweenService")
local MobileActionLayout = require(script.Parent.MobileActionLayout)
local Style = require(script.Parent.ButtonStyle)
local Dock = {}
local column
local width, height = if touch then MobileActionLayout.dockWidth else 118, if touch then 56 else 44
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

function Dock.add(playerGui, order, kind, title, tint)
	if not column then
		local screen = make("ScreenGui", playerGui, {
			Name = "Lunar Action Dock", ResetOnSpawn = false, DisplayOrder = 7,
			ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		})
		column = make("Frame", screen, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -MobileActionLayout.dockRightInset, 0, 8),
			Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
		})
		local scale = make("UIScale", column, { Scale = 1 })
		local function fit()
			local size = screen.AbsoluteSize
			local narrow = size.X < 540 and size.Y > size.X
			scale.Scale = if touch then math.clamp((size.Y - 164) / (height * 5 + 16), 0.79, 1)
				else math.clamp(size.Y / 430, 0.67, 1)
			column.Position = UDim2.new(1, -MobileActionLayout.dockRightInset, if narrow then 0.29 else 0, if touch then 3 else 8)
		end
		screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
		make("UIListLayout", column, {
			Padding = UDim.new(0, if touch then 4 else 6), SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
		})
	end

	local buttonWidth = if kind == "camera" then height else width
	local button = make("TextButton", column, {
		Name = title, LayoutOrder = order, Size = UDim2.fromOffset(buttonWidth, height),
		Text = "", BorderSizePixel = 0, BackgroundColor3 = tint,
	})
	local body = Style.face(button, UDim.new(0, 10), false, true)
	local icon = make("Frame", body, {
		Position = UDim2.fromOffset(if kind == "camera" then (buttonWidth - 34) / 2 else 5, (height - 39) / 2),
		Size = UDim2.fromOffset(34, 34), BackgroundColor3 = Style.ink, BorderSizePixel = 0,
	})
	make("UICorner", icon, { CornerRadius = UDim.new(0, 8) })
	drawIcon(icon, kind)
	if kind ~= "camera" then
		make("TextLabel", body, {
			Position = UDim2.fromOffset(43, 0), Size = UDim2.fromOffset(width - 48, height - 5),
			Text = title, TextColor3 = Style.ink, TextSize = if touch then 17 else 16,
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
