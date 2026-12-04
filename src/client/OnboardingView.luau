local UserInputService = game:GetService("UserInputService")

local DispatchLayout = require(script.Parent.DispatchLayout)
local Layout = require(script.Parent.OnboardingLayout)
local View = {}
local ink = Color3.fromRGB(13, 24, 45)
local ice = Color3.fromRGB(114, 249, 225)
local amber = Color3.fromRGB(255, 209, 105)
local white = Color3.fromRGB(242, 249, 255)
local muted = Color3.fromRGB(184, 203, 222)
local icons = {"✦", "¤", "↑", "◇", "≫"}

local function new(class, parent, properties)
	local instance = Instance.new(class)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function label(parent, class, position, size, font, textSize, textColor)
	local object = new(class, parent, {
		Position = position, Size = size, BackgroundTransparency = 1, Text = "",
		Font = font, TextSize = textSize, TextColor3 = textColor, ZIndex = 6,
	})
	object:SetAttribute("Localized", true)
	object.AutoLocalize = false
	return object
end

function View.create(gui, L)
	local root = new("Frame", gui, {
		Name = "Onboarding", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4,
	})
	root:SetAttribute("Localized", true)
	local card = new("Frame", root, {BackgroundColor3 = ink, BackgroundTransparency = 0.04, ZIndex = 5})
	new("UICorner", card, {CornerRadius = UDim.new(0, 12)})
	new("UIStroke", card, {Color = amber, Transparency = 0.34})
	local tile = new("Frame", card, {
		Position = UDim2.fromOffset(10, 17), Size = UDim2.fromOffset(42, 42),
		BackgroundColor3 = amber, ZIndex = 6,
	})
	new("UICorner", tile, {CornerRadius = UDim.new(0, 10)})
	local icon = label(tile, "TextLabel", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), Enum.Font.GothamBold, 24, ink)
	icon.ZIndex = 7
	local header = label(card, "TextLabel", UDim2.fromOffset(62, 6), UDim2.new(1, -111, 0, 14), Enum.Font.GothamBold, 10, ice)
	local title = label(card, "TextLabel", UDim2.fromOffset(62, 22), UDim2.new(1, -111, 0, 19), Enum.Font.GothamBold, 16, white)
	local detail = label(card, "TextLabel", UDim2.fromOffset(62, 42), UDim2.new(1, -75, 0, 30), Enum.Font.GothamMedium, 12, muted)
	header.TextXAlignment, title.TextXAlignment, detail.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
	detail.TextWrapped = true
	detail.TextYAlignment = Enum.TextYAlignment.Top
	title.TextTruncate = Enum.TextTruncate.AtEnd
	local close = label(card, "TextButton", UDim2.new(1, -54, 0, 0), UDim2.fromOffset(52, 44), Enum.Font.GothamBold, 12, ice)
	close.Text = L.t("onboarding.skip")
	local arrow = label(root, "TextLabel", UDim2.fromOffset(0, 0), UDim2.fromOffset(34, 34), Enum.Font.GothamBold, 21, ink)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.BackgroundTransparency = 0
	arrow.BackgroundColor3 = amber
	arrow.Text = "▲"
	arrow.Visible = false
	arrow.ZIndex = 4
	new("UICorner", arrow, {CornerRadius = UDim.new(1, 0)})
	local waypoint = label(root, "TextLabel", UDim2.fromOffset(0, 0), UDim2.fromOffset(146, 24), Enum.Font.GothamBold, 12, white)
	waypoint.AnchorPoint = Vector2.new(0.5, 1)
	waypoint.BackgroundTransparency = 0.08
	waypoint.BackgroundColor3 = ink
	waypoint.Visible = false
	waypoint.ZIndex = 4
	new("UICorner", waypoint, {CornerRadius = UDim.new(0, 8)})

	local bottom
	local markerTop = 24
	local lastName, lastDistance
	local function fit()
		local size = root.AbsoluteSize
		local touch = UserInputService.TouchEnabled
		local x, y, width, height, compact, controlsTop = Layout.fit(size.X, size.Y, touch,
			DispatchLayout.onboardingRight(size.X, size.Y, DispatchLayout.compact(touch, size.X, size.Y)))
		bottom = controlsTop
		card.Visible = width >= 190 and (not bottom or y + height <= bottom)
		gui:SetAttribute("OnboardingOwnsObjective", card.Visible)
		card.Size = UDim2.fromOffset(width, height)
		card.Position = UDim2.fromOffset(x, y)
		markerTop = if card.Visible and y == 8 then y + height + 24 else 24
		if compact then
			tile.Position, tile.Size = UDim2.fromOffset(8, 16), UDim2.fromOffset(34, 34)
			header.Position, header.Size = UDim2.fromOffset(50, 4), UDim2.new(1, -105, 0, 14)
			title.Position, title.Size = UDim2.fromOffset(50, 18), UDim2.new(1, -105, 0, 19)
			detail.Position, detail.Size = UDim2.fromOffset(50, 37), UDim2.new(1, -60, 0, 30)
		else
			tile.Position, tile.Size = UDim2.fromOffset(10, 17), UDim2.fromOffset(42, 42)
			header.Position, header.Size = UDim2.fromOffset(62, 6), UDim2.new(1, -111, 0, 14)
			title.Position, title.Size = UDim2.fromOffset(62, 22), UDim2.new(1, -111, 0, 19)
			detail.Position, detail.Size = UDim2.fromOffset(62, 42), UDim2.new(1, -75, 0, 30)
		end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	return {
		dismiss = close.Activated,
		destroy = function()
			root:Destroy()
			gui:SetAttribute("OnboardingOwnsObjective", false)
		end,
		update = function(step, total, objective, hint)
			icon.Text = icons[step]
			header.Text = ("%s  ·  %d/%d"):format(L.t("onboarding.title"), step, total)
			title.Text, detail.Text = objective, hint
		end,
		point = function(target, targetName, origin)
			local camera = workspace.CurrentCamera
			local size = root.AbsoluteSize
			if not target or not camera or size.X < 90 or size.Y < 160 then
				arrow.Visible = false
				waypoint.Visible = false
				return
			end
			local point = camera:WorldToViewportPoint(target + Vector3.new(0, 2.6, 0))
			local screen = Vector2.new(point.X, point.Y) - root.AbsolutePosition
			local center = size / 2
			local direction = (screen - center) * (if point.Z < 0 then -1 else 1)
			if direction.Magnitude < 0.01 then
				direction = Vector2.new(0, 1)
			end
			local maxY = if bottom then bottom - 17 else size.Y - 75
			local minY = if markerTop <= maxY then markerTop else 24
			if maxY < minY then
				arrow.Visible = false
				waypoint.Visible = false
				return
			end
			local onScreen = point.Z > 0 and screen.X >= 24 and screen.X <= size.X - 24
				and screen.Y >= minY and screen.Y <= maxY
			local anchor = Vector2.new(center.X, (minY + maxY) / 2)
			local horizontal = (anchor.X - 24) / math.abs(direction.X)
			local vertical = (if direction.Y > 0 then maxY - anchor.Y else anchor.Y - minY) / math.abs(direction.Y)
			local position = if onScreen then screen else anchor + direction * math.min(horizontal, vertical)
			local bob = if onScreen then -2 + 2 * math.sin(time() * 5) else 0
			arrow.Position = UDim2.fromOffset(position.X, position.Y + bob)
			arrow.Rotation = if onScreen then 180 else math.deg(math.atan2(direction.Y, direction.X)) + 90
			arrow.Visible = true
			waypoint.Visible = origin ~= nil and targetName ~= nil and position.Y >= markerTop + 43
				and position.X >= 77 and position.X <= size.X - 77
			if waypoint.Visible then
				local distance = math.round((target - origin).Magnitude)
				if targetName ~= lastName or distance ~= lastDistance then
					waypoint.Text = L.t("onboarding.waypoint.distance", {name = targetName, distance = distance})
					lastName, lastDistance = targetName, distance
				end
				waypoint.Position = UDim2.fromOffset(position.X, position.Y + bob - 20)
			end
		end,
	}
end

return View
