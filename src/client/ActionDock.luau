local touch = game:GetService("UserInputService").TouchEnabled
local TweenService = game:GetService("TweenService")
local Layout = require(script.Parent.MissionLayout)
local HudOccluders = require(script.Parent.HudOccluders)
local TouchJump = require(script.Parent.TouchJump)
local Style = require(script.Parent.ActionDockStyle)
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

local function rounded(parent, pixels)
	make("UICorner", parent, { CornerRadius = UDim.new(0, pixels) })
end

local function pressFeedback(button, face)
	local scale = make("UIScale", face, { Scale = 1 })
	local activeInput, stateChanged, sizeTween, positionTween
	local function move(pressed)
		if sizeTween then sizeTween:Cancel() end
		if positionTween then positionTween:Cancel() end
		local info = if pressed then TweenInfo.new(0.07, Enum.EasingStyle.Quad)
			else TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		sizeTween = TweenService:Create(scale, info, { Scale = if pressed then 0.94 else 1 })
		positionTween = TweenService:Create(face, info, { Position = UDim2.new(0.5, 0, 0.5, if pressed then 1 else -2) })
		sizeTween:Play()
		positionTween:Play()
	end
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if activeInput or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch
			and input.KeyCode ~= Enum.KeyCode.ButtonA) then
			return
		end
		activeInput = input
		move(true)
		stateChanged = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
				stateChanged:Disconnect()
				activeInput, stateChanged = nil, nil
				move(false)
			end
		end)
	end)
end

function Dock.add(playerGui, order, iconId, title, tint)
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
		HudOccluders.add(column)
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
				local ix, iy, iconSize, tx, ty, tw, th = Style.content(columns, cellWidth, cellHeight)
				item.icon.Size = UDim2.fromOffset(iconSize, iconSize)
				item.icon.Position = UDim2.fromOffset(ix, iy)
				item.caption.Size = UDim2.fromOffset(tw, th)
				item.caption.Position = UDim2.fromOffset(tx, ty)
				item.caption.TextXAlignment = if columns == 2 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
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
		Text = "", BorderSizePixel = 0, BackgroundTransparency = 1, AutoButtonColor = false,
	})
	local ink = Color3.fromRGB(21, 31, 45)
	local pearl = Color3.fromRGB(255, 249, 231)
	local featured = iconId == "shop"
	if featured then
		tint = Color3.fromRGB(249, 170, 44)
	end
	local depth = make("Frame", button, {
		Position = UDim2.fromOffset(1, Style.depth + 1), Size = UDim2.new(1, -2, 1, -Style.depth - 2),
		BackgroundColor3 = ink:Lerp(tint, 0.28), BorderSizePixel = 0,
	})
	rounded(depth, 10)
	local face = make("Frame", button, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -Style.depth / 2),
		Size = UDim2.new(1, -2, 1, -Style.depth - 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
	})
	rounded(face, 10)
	make("UIGradient", face, { Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, pearl),
		ColorSequenceKeypoint.new(0.32, pearl:Lerp(tint, 0.48)),
		ColorSequenceKeypoint.new(1, tint),
	}), Rotation = 90 })
	make("UIStroke", face, {
		Color = if featured then Color3.fromRGB(165, 99, 23) else ink:Lerp(tint, 0.38),
		Thickness = if featured then 2.4 else 1.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	local icon = make("Frame", face, { BackgroundColor3 = ink, BorderSizePixel = 0 })
	rounded(icon, 8)
	make("UIStroke", icon, { Color = Color3.fromRGB(151, 105, 55), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local image = make("ImageLabel", icon, {
		Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4),
		Image = Style.icons[iconId], ScaleType = Enum.ScaleType.Fit,
		ImageColor3 = if iconId == "outfits" then Color3.new(1, 1, 1) else pearl, BackgroundTransparency = 1,
	})
	if iconId == "moons" then
		for _, crater in {{0.28, 0.24, 0.22}, {0.55, 0.51, 0.25}, {0.27, 0.61, 0.12}} do
			local mark = make("Frame", image, {
				Position = UDim2.fromScale(crater[1], crater[2]), Size = UDim2.fromScale(crater[3], crater[3]),
				BackgroundColor3 = Color3.fromRGB(166, 160, 149), BorderSizePixel = 0,
			})
			make("UICorner", mark, { CornerRadius = UDim.new(1, 0) })
		end
	end
	local caption = make("TextLabel", face, {
		Text = title, TextColor3 = ink, TextScaled = true,
		Font = Enum.Font.SourceSansBold, TextWrapped = true, BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	make("UITextSizeConstraint", caption, { MinTextSize = 8, MaxTextSize = if featured then 19 elseif touch then 17 else 15 })
	local badge = make("Frame", button, {
		Position = UDim2.new(1, -3, 0, 2), AnchorPoint = Vector2.new(1, 0), ZIndex = 2,
		Size = UDim2.fromOffset(13, 13), BackgroundColor3 = Color3.fromRGB(241, 45, 65),
		BorderSizePixel = 0, Visible = false,
	})
	make("UICorner", badge, { CornerRadius = UDim.new(1, 0) })
	make("UIStroke", badge, { Color = pearl, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local glint = make("Frame", badge, {
		Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(5, 4), ZIndex = 2,
		BackgroundColor3 = Color3.fromRGB(255, 181, 161), BorderSizePixel = 0,
	})
	rounded(glint, 2)
	pressFeedback(button, face)
	table.insert(items, {icon = icon, caption = caption})
	fitDock()
	return button, caption, badge
end

return Dock
