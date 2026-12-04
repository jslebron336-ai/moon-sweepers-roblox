local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("PlayerLocale"))(Players.LocalPlayer)
local Rules = require(ReplicatedStorage.MoonSweepers.Rules)
local TweenService = game:GetService("TweenService")
local MobileActionLayout = require(script.Parent.MobileActionLayout)
local ButtonStyle = require(script.Parent.ButtonStyle)

local View = {}

View.ice = Color3.fromRGB(112, 245, 223)
View.amber = Color3.fromRGB(255, 202, 123)
View.lilac = Color3.fromRGB(198, 177, 255)
local white = Color3.fromRGB(236, 246, 255)
local muted = Color3.fromRGB(177, 197, 221)
local navy = Color3.fromRGB(13, 22, 39)
local tile = Color3.fromRGB(27, 45, 66)
local stroke = Color3.fromRGB(72, 111, 145)

local function new(class, parent, properties)
	local item = Instance.new(class)
	for key, value in properties do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local function pos(x, y)
	return UDim2.fromOffset(x, y)
end

local function round(item, radius)
	new("UICorner", item, { CornerRadius = UDim.new(0, radius) })
end

local function panel(parent, x, y, width, height, color, radius)
	local frame = new("Frame", parent, {
		Position = pos(x, y), Size = pos(width, height), BorderSizePixel = 0, BackgroundColor3 = color,
	})
	round(frame, radius)
	return frame
end

local function outline(item, color)
	return new("UIStroke", item, { Color = color or stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(parent, x, y, width, height, content, size, color, font)
	return new("TextLabel", parent, {
		Position = pos(x, y), Size = pos(width, height), Text = content, TextSize = size,
		TextColor3 = color or white, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Font = font or Enum.Font.GothamMedium, BackgroundTransparency = 1,
	})
end

local function icon(parent, x, y, glyph, tint)
	local badge = panel(parent, x, y, 25, 25, tile, 7)
	outline(badge)
	local mark = text(badge, 0, 0, 25, 25, glyph, 15, tint, Enum.Font.GothamBold)
	mark.TextXAlignment = Enum.TextXAlignment.Center
	return mark
end

local function meter(parent, x, y, width, color)
	local track = panel(parent, x, y, width, 5, tile, 3)
	local fill = panel(track, 0, 0, 0, 5, color, 3)
	fill.Size = UDim2.fromScale(0, 1)
	return fill
end

local function animate(instance, goals, seconds)
	TweenService:Create(instance, TweenInfo.new(seconds or 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
end

local function counter(label, format)
	local value = new("NumberValue", label, {})
	local suffix
	local initialized = false
	local function repaint()
		label.Text = format(math.round(value.Value), suffix)
	end
	value.Changed:Connect(repaint)
	return function(target, nextSuffix)
		suffix = nextSuffix
		if initialized then
			animate(value, { Value = target }, 0.28)
		else
			initialized = true
			value.Value = target
		end
		repaint()
	end
end

function View.stationPicker(playerGui, selectStation)
	local gui = new("ScreenGui", playerGui, {
		Name = "Upgrade Stations", ResetOnSpawn = false, DisplayOrder = 8,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false,
	})
	local cover = new("TextButton", gui, {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = navy, BackgroundTransparency = 0.45,
		Text = "", BorderSizePixel = 0, AutoButtonColor = false,
	})
	local card = panel(cover, 0, 0, 276, 153, navy, 13)
	card.Position, card.AnchorPoint = UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
	outline(card, View.amber)
	text(card, 13, 9, 200, 26, T("Upgrade stations"), 19, white, Enum.Font.SourceSansBold)
	local function option(x, y, width, height, title, tint, select)
		local item = new("TextButton", card, {
			Position = pos(x, y), Size = pos(width, height), Text = title, TextSize = 16,
			Font = Enum.Font.SourceSansBold, TextColor3 = white, BackgroundColor3 = tile, BorderSizePixel = 0,
		})
		round(item, 8)
		outline(item, tint)
		item.Activated:Connect(function()
			gui.Enabled = false
			if select then
				selectStation(select)
			end
		end)
	end
	option(227, 7, 40, 32, "×", muted)
	option(13, 45, 250, 43, T("02 Tools"), View.amber, "Upgrade")
	option(13, 98, 250, 43, T("03 Backpack"), View.lilac, "Backpack")
	cover.Activated:Connect(function()
		gui.Enabled = false
	end)
	return function()
		gui.Enabled = not gui.Enabled
	end
end

function View.create(playerGui, touch)
	local gui = new("ScreenGui", playerGui, {
		Name = "Lunar Mission HUD", ResetOnSpawn = false, DisplayOrder = 2,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local viewport = new("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local cardWidth = 316
	local card = panel(viewport, 14, 12, cardWidth, 175, navy, 15)
	outline(card)
	new("UIGradient", card, { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 183, 224)), Rotation = 65 })
	local hudScale = new("UIScale", card, { Scale = 1 })
	local pulse = panel(card, 13, 13, 3, 34, View.ice, 2)
	pulse.Name = "Mission light"
	text(card, 24, 9, 273, 15, T("OUTPOST 07   /   SURFACE OPERATIONS"), 10, View.ice, Enum.Font.GothamBold)
	text(card, 24, 25, 277, 24, T("MOON SWEEPERS"), 21, white, Enum.Font.GothamBold)

	local creditTile = panel(card, 13, 55, 136, 52, tile, 9)
	local cargoTile = panel(card, 157, 55, 146, 52, tile, 9)
	if not touch then
		icon(creditTile, 8, 11, "¤", View.ice)
	end
	local tank = panel(cargoTile, 9, 6, 22, 37, navy, 6)
	outline(tank, View.amber)
	local tankFill = panel(tank, 0, 0, 0, 0, View.amber, 4)
	tankFill.AnchorPoint = Vector2.new(0, 1)
	tankFill.Position = UDim2.new(0, 2, 1, -2)
	tankFill.Size = UDim2.new(1, -4, 0, 0)
	text(creditTile, if touch then 10 else 41, 5, 88, 16, T("CREDITS"), 10, muted, Enum.Font.GothamBold)
	local creditLabel = text(creditTile, if touch then 10 else 41, 22, if touch then 116 else 89, 24, "", 17, white, Enum.Font.GothamBold)
	local cargoHeading = text(cargoTile, 41, 5, 98, 16, T("DUST CARGO"), 10, muted, Enum.Font.GothamBold)
	local cargoLabel = text(cargoTile, 39, 22, 105, 24, "", 13, white, Enum.Font.SourceSansBold)
	if touch then
		for label, maximum in { [creditLabel] = 26, [cargoLabel] = 23 } do
			label.TextScaled = true
			new("UITextSizeConstraint", label, { MaxTextSize = maximum })
		end
	end
	local cargoBar = meter(cargoTile, 8, 47, 130, View.amber)
	local setCredits = counter(creditLabel, function(value)
		return T("%d CR", value)
	end)
	local setCargo = counter(cargoLabel, function(value, capacity)
		return T("%.1f / %.1f KG", value * Rules.DustKgPerUnit, capacity * Rules.DustKgPerUnit)
	end)
	local zoneHeading = text(card, 13, 116, 140, 15, T("SECTOR CLEAN"), 10, View.ice, Enum.Font.GothamBold)
	local progress = text(card, 155, 113, 147, 19, "", 13, white, Enum.Font.GothamBold)
	progress.TextXAlignment = Enum.TextXAlignment.Right
	local sectorBar = meter(card, 13, 137, 290, View.ice)
	local tool = text(card, 13, 151, 290, 16, "", 12, white, Enum.Font.GothamBold)
	local compass = panel(viewport, 0, 0, 288, 31, navy, 7)
	compass.AnchorPoint = Vector2.new(0.5, 0)
	compass.Position = UDim2.new(0.5, 0, 0, 5)
	compass.Visible = false
	outline(compass)
	local compassScale = new("UIScale", compass, { Scale = 1 })
	local ticks = {}
	for i = 1, 3 do
		ticks[i] = text(compass, 12 + (i - 1) * 120, 1, 24, 13, "", 10, muted, Enum.Font.SourceSansBold)
		ticks[i].TextXAlignment = Enum.TextXAlignment.Center
	end
	meter(compass, 15, 14, 258, View.ice)
	local targetMark = text(compass, 0, 16, 57, 15, "", 12, View.ice, Enum.Font.SourceSansBold)
	targetMark.AnchorPoint = Vector2.new(0.5, 0)
	targetMark.TextXAlignment = Enum.TextXAlignment.Center

	local objective = panel(viewport, 0, 0, 328, 62, navy, 11)
	objective.AnchorPoint = Vector2.new(0.5, 0)
	objective.Position = UDim2.new(0.5, 0, 0, 42)
	objective.Visible = false
	outline(objective, View.ice)
	local objectiveScale = new("UIScale", objective, { Scale = 1 })
	icon(objective, 10, 9, "➜", View.ice)
	local stepLabel = text(objective, 10, 36, 25, 17, "", 12, View.ice, Enum.Font.GothamBold)
	stepLabel.TextXAlignment = Enum.TextXAlignment.Center
	local objectiveTitle = text(objective, 45, 4, 213, 36, "", 17, white, Enum.Font.SourceSansBold)
	objectiveTitle.TextWrapped = true
	objectiveTitle.TextTruncate = Enum.TextTruncate.None
	local objectiveCargo = text(objective, 45, 41, 94, 14, "", 12, muted, Enum.Font.SourceSansSemibold)
	local objectiveDistance = text(objective, 143, 41, 113, 14, "", 12, View.ice, Enum.Font.SourceSansSemibold)
	local skip = new("TextButton", objective, {
		Position = pos(266, 11), Size = pos(53, 40), Text = T("Skip"), TextSize = 15,
		Font = Enum.Font.SourceSansBold, TextColor3 = white, BackgroundColor3 = tile, BorderSizePixel = 0,
	})
	round(skip, 8)
	outline(skip)

	local fullPill = panel(viewport, 0, 0, 206, 27, navy, 12)
	fullPill.AnchorPoint = Vector2.new(0.5, 1)
	fullPill.Visible = false
	outline(fullPill, View.amber)
	local fullCaption = text(fullPill, 6, 0, 194, 27, "", 14, View.amber, Enum.Font.SourceSansBold)
	fullCaption.TextXAlignment = Enum.TextXAlignment.Center

	local function mobileButton(tint)
		local button = new("TextButton", viewport, {
			AnchorPoint = Vector2.new(1, 1), Text = "",
			BorderSizePixel = 0, BackgroundColor3 = tint, Visible = false,
		})
		local body = ButtonStyle.face(button, UDim.new(0.5, 0), true, true)
		local caption = new("TextLabel", body, {
			Position = UDim2.fromScale(0.09, 0.15), Size = UDim2.fromScale(0.82, 0.65),
			Text = "", TextColor3 = ButtonStyle.ink, TextScaled = true, TextWrapped = true,
			Font = Enum.Font.SourceSansBold, BackgroundTransparency = 1,
		})
		new("UITextSizeConstraint", caption, { MaxTextSize = 21 })
		return button, caption
	end
	local sweep, sweepCaption = mobileButton(View.ice)
	local auto, autoCaption = mobileButton(View.lilac)

	local action = new("TextButton", viewport, {
		Size = pos(184, 42), AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -67), BackgroundColor3 = View.ice,
		Text = "", BorderSizePixel = 0, Visible = false, AutoButtonColor = false,
	})
	ButtonStyle.face(action, UDim.new(0, 12), false, false)
	local primary = text(action, 6, 3, 172, 20, "", 14, navy, Enum.Font.GothamBold)
	local secondary = text(action, 6, 21, 172, 15, "", 11, navy, Enum.Font.GothamMedium)
	primary.TextXAlignment, secondary.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
	local holdBar = panel(action, 8, 37, 0, 3, navy, 2)
	holdBar.BackgroundTransparency = 0.48
	local actionScale = new("UIScale", action, { Scale = 1 })
	local holdTween
	local restingScale = 1

	local toast = panel(viewport, 0, 0, 304, 50, navy, 12)
	toast.AnchorPoint = Vector2.new(0.5, 1)
	toast.Visible = false
	local toastLine = outline(toast)
	local toastMotion = new("UIScale", toast, { Scale = 1 })
	local toastGlyph = icon(toast, 10, 12, "✓", View.ice)
	local toastTitle = text(toast, 46, 5, 249, 19, "", 13, white, Enum.Font.GothamBold)
	local toastDetail = text(toast, 46, 25, 249, 17, "", 11, muted)
	local toastScale = 1
	local sequence = 0
	local jump
	local function fit()
		local size = viewport.AbsoluteSize
		local left = if touch then 9 else 14
		local factor = if touch then MobileActionLayout.statsScale(size.X, size.Y, left, cardWidth) else 1
		local bannerScale = math.clamp((size.X - 20) / 328, 0.55, 1)
		objectiveScale.Scale = bannerScale
		compassScale.Scale = bannerScale
		objective.Position = UDim2.new(0.5, 0, 0, 12 + 31 * bannerScale)
		hudScale.Scale = factor
		local navigationWidth = if objective.Visible then 328 else 288
		local stack = (objective.Visible or compass.Visible) and size.X / 2 - navigationWidth / 2 * bannerScale < left + cardWidth * factor + 8
		card.Position = pos(left, if not stack then 8 elseif objective.Visible then 20 + 93 * bannerScale else 13 + 31 * bannerScale)
		restingScale = math.clamp(size.X / 335, 0.9, 1)
		actionScale.Scale = restingScale
		local clearance = if touch then 75 else 68
		if touch then
			local jumpLeft = if jump and jump:IsDescendantOf(playerGui) and jump.AbsoluteSize.X > 0
				then jump.AbsolutePosition.X - viewport.AbsolutePosition.X else nil
			local right, bottom, sweepSize, autoRight, autoSize = MobileActionLayout.fit(size.X, size.Y, jumpLeft)
			sweep.Size, auto.Size = pos(sweepSize, sweepSize), pos(autoSize, autoSize)
			sweep.Position = UDim2.new(0, right, 1, -bottom)
			auto.Position = UDim2.new(0, autoRight, 1, -bottom)
			if action.Visible and sweep.Visible then
				clearance = MobileActionLayout.promptClearance(size.X, 184 * restingScale, bottom,
					right, sweepSize, autoRight, if auto.Visible then autoSize else 0)
			end
		end
		action.Position = UDim2.new(0.5, 0, 1, -clearance)
		fullPill.Position = UDim2.new(0.5, 0, 1, -clearance - (if action.Visible then 48 else 0))
		toast.Position = UDim2.new(0.5, 0, 1, -clearance - (if fullPill.Visible and action.Visible then 81 else 41))
		toastScale = math.min(1, (size.X - 18) / 304)
		toastMotion.Scale = math.max(0.3, toastScale)
	end
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	if touch then
		local function watchJump(item)
			local touchGui = playerGui:FindFirstChild("TouchGui")
			if touchGui and item.Name == "JumpButton" and item:IsA("GuiButton") and item:IsDescendantOf(touchGui) then
				jump = item
				item:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)
				item:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
				fit()
			end
		end
		playerGui.DescendantAdded:Connect(watchJump)
		local touchGui = playerGui:FindFirstChild("TouchGui")
		local jumpButton = touchGui and touchGui:FindFirstChild("JumpButton", true)
		if jumpButton then
			watchJump(jumpButton)
		end
	end
	fit()

	return {
		viewport = viewport,
		action = action,
		skip = skip,
		sweep = sweep,
		auto = auto,
		showMobile = function(visible, equipped, enabled, toggled)
			local showSweep, showAuto = touch and visible, touch and visible and equipped
			if sweep.Visible ~= showSweep or auto.Visible ~= showAuto then
				sweep.Visible, auto.Visible = showSweep, showAuto
				if action.Visible then
					fit()
				end
			end
			sweep.Interactable, auto.Interactable = enabled, enabled or toggled
			sweepCaption.Text = if equipped then T("SWEEP") else T("EQUIP")
			autoCaption.Text = if toggled then T("AUTO ON") else T("AUTO OFF")
			auto.BackgroundColor3 = if toggled then View.ice else View.lilac
		end,
		showCompass = function(captions, angle, target)
			local visible = captions ~= nil
			if compass.Visible ~= visible then
				compass.Visible = visible
				fit()
			end
			if visible then
				for i, tick in ticks do
					tick.Text = captions[i]
				end
				targetMark.Position = pos(144 + math.clamp(angle / 85, -1, 1) * 110, 16)
				targetMark.Text = target
			end
		end,
		showFull = function(caption)
			local visible = caption ~= nil
			if fullPill.Visible ~= visible then
				fullPill.Visible = visible
				fit()
			end
			if visible then
				fullCaption.Text = caption
			end
		end,
		showObjective = function(step, title, cargo, distance)
			local visible = step ~= nil
			if objective.Visible ~= visible then
				objective.Visible = visible
				fit()
			end
			if visible then
				stepLabel.Text = string.format("%02d", step)
				objectiveTitle.Text, objectiveCargo.Text, objectiveDistance.Text = title, cargo, distance
			end
		end,
		showAction = function(title, subtitle, tint)
			if action.Visible ~= (title ~= nil) then
				action.Visible = title ~= nil
				fit()
			end
			if title then
				primary.Text, secondary.Text = title, subtitle
				primary.Position = pos(6, if subtitle == "" then 10 else 3)
				action.BackgroundColor3 = tint
			end
		end,
		hold = function(seconds)
			if holdTween then
				holdTween:Cancel()
			end
			holdBar.Size = pos(0, 3)
			animate(actionScale, { Scale = if seconds then restingScale * 0.96 else restingScale }, 0.11)
			if seconds and seconds > 0 then
				holdTween = TweenService:Create(holdBar, TweenInfo.new(seconds, Enum.EasingStyle.Linear), {
					Size = pos(168, 3),
				})
				holdTween:Play()
			end
		end,
		update = function(credits, dust, capacity, cleaned, total, name, zoneName)
			setCredits(credits)
			setCargo(dust, capacity)
			cargoHeading.Text = if dust >= capacity then T("CARGO FULL") else T("DUST CARGO")
			cargoHeading.TextColor3 = if dust >= capacity then View.amber else muted
			local cargoRatio = math.clamp(dust / capacity, 0, 1)
			animate(cargoBar, { Size = UDim2.fromScale(cargoRatio, 1) })
			animate(tankFill, { Size = UDim2.new(1, -4, 0, math.round(cargoRatio * 33)) })
			local ratio = math.clamp(cleaned / math.max(1, total), 0, 1)
			zoneHeading.Text = zoneName
			progress.Text = T("%d%%  ·  %d / %d", math.floor(ratio * 100), cleaned, total)
			animate(sectorBar, { Size = UDim2.fromScale(ratio, 1.05) })
			tool.Text = name
		end,
		toast = function(title, detail, tint, glyph)
			sequence += 1
			local id = sequence
			toastTitle.Text, toastDetail.Text = title, detail
			toastLine.Color, toastGlyph.TextColor3, toastGlyph.Text = tint, tint, glyph
			toast.Visible = true
			toastMotion.Scale = toastScale * 0.91
			animate(toastMotion, { Scale = toastScale }, 0.19)
			task.delay(2.8, function()
				if id == sequence then
					toast.Visible = false
				end
			end)
		end,
	}
end

return View
