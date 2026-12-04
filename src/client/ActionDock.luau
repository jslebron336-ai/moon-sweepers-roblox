local touch = game:GetService("UserInputService").TouchEnabled
local Layout = require(script.Parent.MissionLayout)
local TouchJump = require(script.Parent.TouchJump)
local Dock = {}
local column
local boundsChanged = Instance.new("BindableEvent")
local fitDock
local items = {}
local width, height = if touch then 128 else 118, if touch then 56 else 44

function Dock.observeBounds(callback)
	local function notify()
		if column then
			callback(column.AbsolutePosition, column.AbsoluteSize)
		end
	end
	boundsChanged.Event:Connect(notify)
	notify()
end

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
			Size = UDim2.fromOffset(width, 0), CanvasSize = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
		})
		for _, property in {"AbsolutePosition", "AbsoluteSize"} do
			column:GetPropertyChangedSignal(property):Connect(function()
				boundsChanged:Fire()
			end)
		end
		local getJump
		local grid = make("UIGridLayout", column, { CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder })
		make("UIPadding", column, { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 3) })
		fitDock = function()
			local size = screen.AbsoluteSize
			local origin = screen.AbsolutePosition
			local narrow = size.X < 540 and size.Y > size.X
			local top = if narrow then math.max(Layout.Margin, math.floor(size.Y * 0.29)) else Layout.Margin
			local bottom = size.Y - Layout.Margin
			local jump = getJump and getJump(origin)
			if jump and jump.right > size.X - Layout.DockRight - width - Layout.Margin
				and jump.left < size.X - Layout.DockRight + Layout.Margin then
				bottom = math.min(bottom, jump.top - Layout.Margin)
			end
			local columns, cellHeight, content, visible = Layout.dockGrid(math.max(0, bottom - top), touch, #items)
			local scrolling = visible < content
			local cellWidth = math.floor((width - (columns - 1) * 4 - (if scrolling then 4 else 0)) / columns)
			grid.FillDirectionMaxCells = columns
			grid.CellSize = UDim2.fromOffset(cellWidth, cellHeight)
			column.Position = UDim2.new(1, -Layout.DockRight, 0, top)
			column.Size = UDim2.fromOffset(width, visible)
			column.CanvasSize = UDim2.fromOffset(0, content)
			column.ScrollingEnabled = scrolling
			column.ScrollBarThickness = if scrolling then 4 else 0
			for _, item in items do
				item.icon.Size = if columns == 2 then UDim2.fromOffset(16, 16) else UDim2.fromOffset(28, 28)
				item.icon.Position = if columns == 2 then UDim2.fromOffset(math.floor((cellWidth - 16) / 2), 3)
					else UDim2.fromOffset(6, math.floor((cellHeight - 28) / 2))
				item.icon.TextSize = if columns == 2 then 12 else 18
				item.caption.Size = if columns == 2 then UDim2.new(1, -6, 0, 24) else UDim2.new(1, -46, 1, -8)
				item.caption.Position = if columns == 2 then UDim2.fromOffset(3, 19) else UDim2.fromOffset(40, 4)
				item.caption.TextXAlignment = if columns == 2 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
				item.caption.TextScaled = columns == 2
			end
		end
		if touch then
			getJump = TouchJump.observe(playerGui, fitDock)
		end
		screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitDock)
		screen:GetPropertyChangedSignal("AbsolutePosition"):Connect(fitDock)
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
	make("UITextSizeConstraint", caption, { MinTextSize = 9, MaxTextSize = if touch then 17 else 14 })
	local badge = make("Frame", button, {
		Position = UDim2.new(1, -7, 0, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.fromRGB(255, 81, 97),
		BorderSizePixel = 0, Visible = false,
	})
	make("UICorner", badge, { CornerRadius = UDim.new(1, 0) })
	make("UIStroke", badge, { Color = Color3.fromRGB(30, 40, 57), Thickness = 2 })
	table.insert(items, {icon = icon, caption = caption})
	fitDock()
	return button, caption, badge
end

return Dock
