local GuiService = game:GetService("GuiService")
local touch = game:GetService("UserInputService").TouchEnabled
local Layout = require(script.Parent.MissionLayout)
local TouchJump = require(script.Parent.TouchJump)
local Dock = {}
local column
local width, height = if touch then 128 else 118, if touch then 56 else 44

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
		column = make("ScrollingFrame", screen, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -Layout.DockRight, 0, Layout.Margin),
			Size = UDim2.fromOffset(width, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
		})
		local scale = make("UIScale", column, { Scale = 1 })
		local getJump
		make("UIListLayout", column, { Padding = UDim.new(0, if touch then 4 else 6), SortOrder = Enum.SortOrder.LayoutOrder })
		make("UIPadding", column, { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 3) })
		local function fit()
			local size = screen.AbsoluteSize
			local origin = screen.AbsolutePosition
			local inset = GuiService:GetGuiInset()
			local narrow = size.X < 540 and size.Y > size.X
			scale.Scale = if touch then math.clamp((size.Y - 164) / (height * 5 + 16), 0.79, 1)
				else math.clamp(size.Y / 430, 0.67, 1)
			local top = math.max(Layout.dockTop(inset.Y, origin.Y), if narrow then size.Y * 0.29 else 0)
			local bottom = size.Y - Layout.Margin
			local jump = getJump and getJump(origin)
			if jump and jump.right > size.X - Layout.DockRight - width * scale.Scale - Layout.Margin then
				bottom = math.min(bottom, jump.top - Layout.Margin)
			end
			column.Position = UDim2.new(1, -Layout.DockRight, 0, top)
			column.Size = UDim2.fromOffset(width, math.min(math.max(0, (bottom - top) / scale.Scale), (height + 6) * 5 + 10))
		end
		if touch then
			getJump = TouchJump.observe(playerGui, fit)
		end
		screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		screen:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
		fit()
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
