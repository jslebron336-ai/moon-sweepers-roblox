local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("Rules"))
local TweenService = game:GetService("TweenService")
local MobileActionLayout = require(script.Parent.MobileActionLayout)
local HudTextFit = require(script.Parent.HudTextFit)
local HudLocale = require(script.Parent.HudLocale)
local HudOccluders = require(script.Parent.HudOccluders)
local T = HudLocale.translate

local L = require(script.Parent.OnboardingText)
local Layout = require(script.Parent.MissionLayout)
local TouchJump = require(script.Parent.TouchJump)
local ToolPortrait = require(script.Parent.ToolPortrait)
local View = {}

View.ice = Color3.fromRGB(112, 245, 223)
View.amber = Color3.fromRGB(255, 202, 123)
View.lilac = Color3.fromRGB(198, 177, 255)
local white = Color3.fromRGB(236, 246, 255)
local muted = Color3.fromRGB(177, 197, 221)
local navy = Color3.fromRGB(13, 22, 39)
local tile = Color3.fromRGB(27, 45, 66)
local stroke = Color3.fromRGB(72, 111, 145)
local warning = Color3.fromRGB(255, 101, 118)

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

local function fitText(label, maximum)
	label.TextTruncate = Enum.TextTruncate.None
	label.TextScaled = true
	label.AutoLocalize = false
	label:SetAttribute("Localized", true)
	new("UITextSizeConstraint", label, { MinTextSize = 9, MaxTextSize = maximum })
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
	local outpostHeading = text(card, 24, 9, 279, 15, T("OUTPOST 07   /   SURFACE OPERATIONS"), 10, View.ice, Enum.Font.GothamBold)
	local missionHeading = text(card, 24, 25, 279, 24, T("MOON SWEEPERS"), 21, white, Enum.Font.GothamBold)
	fitText(outpostHeading, 12)
	fitText(missionHeading, 21)

	local creditTile = panel(card, 13, 55, 136, 52, tile, 9)
	local cargoTile = panel(card, 157, 55, 146, 52, tile, 9)
	local coin = panel(creditTile, 9, 15, 23, 23, Color3.fromRGB(229, 142, 46), 12)
	outline(coin, View.amber).Thickness = 2
	local coinInset = panel(coin, 5, 5, 13, 13, View.amber, 7)
	outline(coinInset, Color3.fromRGB(171, 100, 33))
	local tank = panel(cargoTile, 9, 6, 22, 37, navy, 6)
	local tankLine = outline(tank, View.amber)
	local tankFill = panel(tank, 0, 0, 0, 0, View.amber, 4)
	tankFill.AnchorPoint = Vector2.new(0, 1)
	tankFill.Position = UDim2.new(0, 2, 1, -2)
	tankFill.Size = UDim2.new(1, -4, 0, 0)
	local creditHeading = text(creditTile, 40, 4, 89, 15, T("CREDITS"), 10, muted, Enum.Font.GothamBold)
	local creditLabel = text(creditTile, 40, 18, 89, 29, "", 24, View.amber, Enum.Font.GothamBold)
	local cargoHeading = text(cargoTile, 38, 5, 102, 16, T("DUST CARGO"), 10, muted, Enum.Font.GothamBold)
	local cargoLabel = text(cargoTile, 39, 22, 105, 24, "", 13, white, Enum.Font.SourceSansBold)
	fitText(creditHeading, 12)
	fitText(cargoHeading, 12)
	fitText(creditLabel, 26)
	fitText(cargoLabel, 23)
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
	fitText(zoneHeading, 12)
	fitText(progress, 13)
	local sectorBar = meter(card, 13, 137, 290, View.ice)
	local tool = text(card, 13, 151, 290, 16, "", 12, white, Enum.Font.GothamBold)
	fitText(tool, 12)
	local compassWidth, compassHeight, targetWidth = 288, 39, 132
	local compass = panel(viewport, 0, 0, compassWidth, compassHeight, navy, 7)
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
	panel(compass, 15, 17, 258, 2, stroke, 1)
	for i = 0, 16 do
		panel(compass, 15 + i * 16, 15, 2, 4, muted, 1)
	end
	local targetBadge = panel(compass, 0, 8, 18, 18, tile, 7)
	targetBadge.AnchorPoint = Vector2.new(0.5, 0)
	outline(targetBadge)
	local targetIcon = new("ImageLabel", targetBadge, {
		Position = pos(2, 2), Size = pos(14, 14), BackgroundTransparency = 1,
		ImageColor3 = View.amber, ScaleType = Enum.ScaleType.Fit,
	})
	local targetMark = text(compass, 0, 24, targetWidth, 15, "", 12, View.ice, Enum.Font.SourceSansBold)
	targetMark.AnchorPoint = Vector2.new(0.5, 0)
	targetMark.TextXAlignment = Enum.TextXAlignment.Center
	fitText(targetMark, 12)

	local objective = panel(viewport, 0, 0, 328, 62, navy, 11)
	objective.AnchorPoint = Vector2.new(0.5, 0)
	objective.Position = UDim2.new(0.5, 0, 0, 42)
	objective.Visible = false
	outline(objective, View.ice)
	local objectiveScale = new("UIScale", objective, { Scale = 1 })
	icon(objective, 10, 9, "➜", View.ice)
	local stepLabel = text(objective, 10, 36, 25, 17, "", 12, View.ice, Enum.Font.GothamBold)
	stepLabel.TextXAlignment = Enum.TextXAlignment.Center
	local objectiveTitle = text(objective, 45, 2, 213, 20, "", 17, white, Enum.Font.SourceSansBold)
	local objectiveDetail = text(objective, 45, 20, 217, 29, "", 14, white, Enum.Font.SourceSansSemibold)
	objectiveDetail.TextWrapped = true
	fitText(objectiveTitle, 17)
	fitText(objectiveDetail, 14)
	local objectiveCargo = text(objective, 45, 49, 94, 12, "", 12, muted, Enum.Font.SourceSansSemibold)
	local objectiveDistance = text(objective, 143, 49, 113, 12, "", 12, View.ice, Enum.Font.SourceSansSemibold)
	fitText(objectiveCargo, 12)
	fitText(objectiveDistance, 12)
	local skip = new("TextButton", objective, {
		Position = pos(266, 9), Size = pos(53, 44), Text = L.t("onboarding.skip"), TextSize = 15,
		Font = Enum.Font.SourceSansBold, TextColor3 = white, BackgroundColor3 = tile, BorderSizePixel = 0,
	})
	round(skip, 8)
	outline(skip)
	skip.AutoLocalize = false
	skip:SetAttribute("Localized", true)

	local fullPill = panel(viewport, 0, 0, 206, 27, navy, 14)
	fullPill.AnchorPoint = Vector2.new(0.5, 1)
	fullPill.Visible = false
	outline(fullPill, warning).Thickness = 2
	new("ImageLabel", fullPill, {
		Position = pos(5, 3), Size = pos(21, 21), BackgroundTransparency = 1,
		Image = "rbxasset://textures/ui/MenuBar/arrow_up.png", ImageColor3 = warning,
	})
	local fullCaption = text(fullPill, 28, 0, 104, 27, "", 14, white, Enum.Font.SourceSansBold)
	fitText(fullCaption, 14)
	local fullDistance = text(fullPill, 0, 0, 62, 27, "", 14, warning, Enum.Font.SourceSansBold)
	fullDistance.Position = UDim2.new(1, -69, 0, 0)
	fullDistance.TextXAlignment = Enum.TextXAlignment.Right
	fitText(fullDistance, 14)

	local function mobileButton(tint)
		local button = new("TextButton", viewport, {
			AnchorPoint = Vector2.new(1, 1), Text = "",
			AutoLocalize = false, AutoButtonColor = false,
			BorderSizePixel = 0, BackgroundColor3 = navy, Visible = false,
		})
		button:SetAttribute("Localized", true)
		new("UICorner", button, { CornerRadius = UDim.new(0.5, 0) })
		local rim = outline(button, tint)
		rim.Thickness = 2
		new("UIGradient", button, {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(155, 178, 217)), Rotation = 72,
		})
		local glow = TweenService:Create(rim, TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Transparency = 0.45 })
		local glowing = false
		local function setGlow(on)
			if glowing == on then return end
			glowing = on
			rim.Color, rim.Thickness = if on then View.amber else tint, if on then 3 else 2
			if on then glow:Play() else glow:Cancel() end
			rim.Transparency = 0
		end
		local caption = text(button, 0, 0, 0, 0, "", 16, white, Enum.Font.SourceSansBold)
		caption.TextTruncate = Enum.TextTruncate.None
		caption.TextXAlignment = Enum.TextXAlignment.Center
		caption.AutoLocalize = false
		caption:SetAttribute("Localized", true)
		return button, caption, setGlow
	end
	local sweep, sweepCaption, glowSweep = mobileButton(View.ice)
	local auto, autoCaption, glowAuto = mobileButton(View.lilac)
	for _, guiObject in {card, compass, objective, fullPill, sweep, auto} do
		HudOccluders.add(guiObject)
	end
	local showTool = ToolPortrait.mount(sweep, UDim2.fromScale(0.13, 0.02), UDim2.fromScale(0.74, 0.56))
	new("ImageLabel", auto, {
		Position = UDim2.fromScale(0.34, 0.10), Size = UDim2.fromScale(0.32, 0.32),
		BackgroundTransparency = 1, Image = "rbxasset://textures/ui/Settings/MenuBarIcons/GameSettingsTab@2x.png",
		ImageColor3 = View.lilac, ScaleType = Enum.ScaleType.Fit,
	})
	sweepCaption.Position, sweepCaption.Size = UDim2.fromScale(0.10, 0.58), UDim2.fromScale(0.80, 0.29)
	autoCaption.Position, autoCaption.Size = UDim2.fromScale(0.09, 0.44), UDim2.fromScale(0.82, 0.42)

	local action = new("TextButton", viewport, {
		Size = pos(184, 42), AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -67), BackgroundColor3 = View.ice,
		Text = "", BorderSizePixel = 0, Visible = false, AutoButtonColor = false,
	})
	round(action, 12)
	outline(action, Color3.fromRGB(220, 250, 247))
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
	local getJump
	local mobileReady, mobileEquipped, mobileEnabled, mobileAuto = false, false, false, false
	local function fit()
		local size = viewport.AbsoluteSize
		local left = if touch then 9 else 14
		local factor = if touch then MobileActionLayout.statsScale(size.X, size.Y, left, cardWidth) else 1
		local dockLeft = size.X - Layout.DockWidth - Layout.DockRight - Layout.Margin
		local bannerScale = math.clamp((dockLeft - 12) / 328, 0.1, 1)
		local bannerCenter = math.min(size.X / 2, dockLeft - 164 * bannerScale)
		objectiveScale.Scale = bannerScale
		compassScale.Scale = bannerScale
		compass.Position = pos(bannerCenter, 5)
		objective.Position = pos(bannerCenter, 12 + compassHeight * bannerScale)
		hudScale.Scale = factor
		local navigationWidth = if objective.Visible then 328 else 288
		local stack = (objective.Visible or compass.Visible) and bannerCenter - navigationWidth / 2 * bannerScale < left + cardWidth * factor + 8
		local cardTop = if not stack then 8 elseif objective.Visible then 20 + (62 + compassHeight) * bannerScale else 13 + compassHeight * bannerScale
		card.Position = pos(left, cardTop)
		restingScale = math.clamp(size.X / 335, 0.9, 1)
		actionScale.Scale = restingScale
		local clearance = if touch then 75 else 68
		action.Position = UDim2.new(0.5, 0, 1, -clearance)
		local jump = getJump and getJump(viewport.AbsolutePosition)
		local right, bottomInset, sweepSize, autoRight, autoSize = MobileActionLayout.fit(size.X, size.Y, jump and jump.left)
		local bottom = size.Y - bottomInset
		sweep.Size, auto.Size = pos(sweepSize, sweepSize), pos(autoSize, autoSize)
		if touch and sweepSize > 0 and autoSize > 0 then
			HudTextFit.apply(sweepCaption, T(if mobileEquipped then "HOLD TO SWEEP" else "EQUIP"), sweepSize * 0.8, sweepSize * 0.29, 16)
			HudTextFit.apply(autoCaption, T(if mobileAuto then "AUTO ON" else "AUTO OFF"), autoSize * 0.82, autoSize * 0.42, 15)
		end
		local showControls = touch and mobileReady and not action.Visible
		sweep.Visible = showControls and mobileEnabled
		auto.Visible = showControls and mobileEquipped and (mobileEnabled or mobileAuto)
		glowAuto(auto.Visible and mobileAuto)
		sweep.Position = pos(right, bottom)
		local toggleRight = if sweep.Visible then autoRight else right
		auto.Position = pos(toggleRight, bottom)
		local cargoX, cargoBottom, cargoWidth = Layout.cargoPlacement(size.X, size.Y, clearance, action.Visible,
			left + cardWidth * factor, cardTop + 175 * factor, if auto.Visible then toggleRight - autoSize else nil)
		fullPill.Position, fullPill.Size = pos(cargoX, cargoBottom), pos(cargoWidth, 27)
		fullCaption.Size = UDim2.new(1, if fullDistance.Visible then -100 else -34, 1, 0)
		toast.Position = pos(size.X / 2, if fullPill.Visible then cargoBottom - 35 else size.Y - clearance - 50)
		toastScale = math.min(1, (size.X - 18) / 304)
		toastMotion.Scale = math.max(0.3, toastScale)
	end
	if touch then
		getJump = TouchJump.observe(playerGui, fit)
		viewport:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)
	end
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	HudLocale.changed:Connect(function()
		outpostHeading.Text = T("OUTPOST 07   /   SURFACE OPERATIONS")
		missionHeading.Text = T("MOON SWEEPERS")
		creditHeading.Text = T("CREDITS")
		skip.Text = L.t("onboarding.skip")
		fit()
	end)
	fit()

	return {
		viewport = viewport,
		action = action,
		skip = skip,
		sweep = sweep,
		auto = auto,
		showMobile = function(visible, equipped, enabled, toggled, tool)
			showTool(if visible then tool else nil)
			if mobileReady ~= visible or mobileEquipped ~= equipped or mobileEnabled ~= enabled or mobileAuto ~= toggled then
				mobileReady, mobileEquipped, mobileEnabled, mobileAuto = visible, equipped, enabled, toggled
				fit()
			end
			sweep.Interactable, auto.Interactable = enabled, enabled or toggled
		end,
		showSweepActive = glowSweep,
		showCompass = function(captions, angle, image, distance, pointsDown)
			local visible = captions ~= nil
			if compass.Visible ~= visible then
				compass.Visible = visible
				fit()
			end
			if visible then
				for i, tick in ticks do
					tick.Text = captions[i]
				end
				local center = Layout.compassCenter(compassWidth, targetWidth, angle)
				targetBadge.Position = pos(center, 8)
				targetIcon.Image = image
				targetIcon.Rotation = if pointsDown then 180 else 0
				targetMark.Position = pos(center, 24)
				targetMark.Text = distance
			end
		end,
		showFull = function(caption, distance)
			local visible = caption ~= nil
			local showDistance = distance ~= nil
			local resize = fullPill.Visible ~= visible or fullDistance.Visible ~= showDistance
			fullPill.Visible, fullDistance.Visible = visible, showDistance
			if resize then
				fit()
			end
			if visible then
				fullCaption.Text = caption
				fullDistance.Text = distance or ""
			end
		end,
		showObjective = function(step, title, detail, cargo, distance)
			local visible = step ~= nil
			if objective.Visible ~= visible then
				objective.Visible = visible
				fit()
			end
			if visible then
				stepLabel.Text = string.format("%d/5", step)
				objectiveDetail.Text = detail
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
			local full = dust >= capacity
			cargoHeading.TextColor3 = if full then warning else muted
			cargoLabel.TextColor3 = if full then warning else white
			tankLine.Color = if full then warning else View.amber
			tankFill.BackgroundColor3, cargoBar.BackgroundColor3 = tankLine.Color, tankLine.Color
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
