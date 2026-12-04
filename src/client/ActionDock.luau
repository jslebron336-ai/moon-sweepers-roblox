local touch = game:GetService("UserInputService").TouchEnabled
local MobileActionLayout = require(script.Parent.MobileActionLayout)
local Dock = {}
local column
local width, height = if touch then MobileActionLayout.dockWidth else 118, if touch then 56 else 44

local function make(class, parent, properties)
	local item = Instance.new(class)
	for key, value in properties do
		item[key] = value
	end
	item.Parent = parent
	return item
end

function Dock.add(playerGui, order, glyph, title, tint)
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
		make("UIListLayout", column, { Padding = UDim.new(0, if touch then 4 else 6), SortOrder = Enum.SortOrder.LayoutOrder })
	end

	local button = make("TextButton", column, {
		Name = title, LayoutOrder = order, Size = UDim2.fromOffset(width, height),
		Text = "", BorderSizePixel = 0, BackgroundColor3 = tint,
	})
	make("UICorner", button, { CornerRadius = UDim.new(0, 10) })
	make("UIGradient", button, { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(155, 182, 205)), Rotation = 90 })
	make("UIStroke", button, { Color = tint, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local icon = make("TextLabel", button, {
		Position = UDim2.fromOffset(6, (height - 28) / 2), Size = UDim2.fromOffset(28, 28),
		Text = glyph, TextColor3 = tint, TextSize = 18, Font = Enum.Font.GothamBold,
		BackgroundColor3 = Color3.fromRGB(32, 53, 72), BorderSizePixel = 0,
	})
	make("UICorner", icon, { CornerRadius = UDim.new(0, 7) })
	local caption = make("TextLabel", button, {
		Position = UDim2.fromOffset(40, 4), Size = UDim2.fromOffset(width - 46, height - 8),
		Text = title, TextColor3 = Color3.fromRGB(18, 29, 47), TextSize = if touch then 17 else 14,
		Font = Enum.Font.SourceSansBold, TextWrapped = true, BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local badge = make("Frame", button, {
		Position = UDim2.new(1, -7, 0, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.fromRGB(255, 81, 97),
		BorderSizePixel = 0, Visible = false,
	})
	make("UICorner", badge, { CornerRadius = UDim.new(1, 0) })
	make("UIStroke", badge, { Color = Color3.fromRGB(30, 40, 57), Thickness = 2 })
	return button, caption, badge
end

return Dock
