local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("PlayerLocale"))(Players.LocalPlayer)
local Rules = require(ReplicatedStorage.MoonSweepers.Rules)
local Passes = require(ReplicatedStorage.MoonSweepers.Passes)
local TweenService = game:GetService("TweenService")
local MobileActionLayout = require(script.Parent.MobileActionLayout)
local ButtonStyle = require(script.Parent.ButtonStyle)
local ToolPreview = require(script.Parent.ToolPreview)

local View = {}

View.ice = Color3.fromRGB(112, 245, 223)
View.amber = Color3.fromRGB(255, 202, 123)
View.lilac = Color3.fromRGB(198, 177, 255)
local white = Color3.fromRGB(236, 246, 255)
local muted = Color3.fromRGB(177, 197, 221)
local navy = Color3.fromRGB(13, 22, 39)
local tile = Color3.fromRGB(27, 45, 66)
local stroke = Color3.fromRGB(72, 111, 145)
local red = Color3.fromRGB(255, 91, 102)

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

function View.create(playerGui, touch, player)
	local gui = new("ScreenGui", playerGui, {
		Name = "Lunar Mission HUD", ResetOnSpawn = false, DisplayOrder = 2,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local viewport = new("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local card = panel(viewport, 10, 12, 151, 145, navy, 12)
	card.BackgroundTransparency = 1
	local hudScale = new("UIScale", card, { Scale = 1 })
	local creditTile = panel(card, 0, 0, 128, 37, Color3.fromRGB(38, 144, 68), 9)
	outline(creditTile, Color3.fromRGB(165, 255, 155))
	new("UIGradient", creditTile, { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(157, 206, 171)), Rotation = 90 })
	icon(creditTile, 4, 6, "$", Color3.fromRGB(171, 255, 170))
	local cargoTile = panel(card, 0, 44, 149, 58, navy, 9)
	outline(cargoTile, View.ice)
	local tank = panel(cargoTile, 6, 5, 25, 48, tile, 7)
	outline(tank, View.ice)
	local tankFill = panel(tank, 0, 0, 0, 0, View.amber, 4)
	tankFill.AnchorPoint = Vector2.new(0, 1)
	tankFill.Position = UDim2.new(0, 2, 1, -2)
	tankFill.Size = UDim2.new(1, -4, 0, 0)
	local creditLabel = text(creditTile, 34, 3, 88, 31, "", 20, white, Enum.Font.GothamBold)
	local cargoHeading = text(cargoTile, 38, 5, 105, 14, T("DUST CARGO"), 10, muted, Enum.Font.GothamBold)
	local cargoLabel = text(cargoTile, 38, 18, 105, 34, "", 20, white, Enum.Font.SourceSansBold)
	for label, maximum in { [creditLabel] = 24, [cargoLabel] = 22 } do
		label.TextScaled = true
		new("UITextSizeConstraint", label, { MaxTextSize = maximum })
	end
	local setCredits = counter(creditLabel, function(value)
		return T("%d CR", value)
	end)
	local setCargo = counter(cargoLabel, function(value, capacity)
		if capacity == math.huge then return T("%.2f / ∞ KG", value * Rules.DustKgPerUnit) end
		return T(if touch then "%.1f / %.1f KG" else "%.2f / %.2f KG",
			value * Rules.DustKgPerUnit, capacity * Rules.DustKgPerUnit)
	end)
	local offer = panel(card, 153, 51, 185, 44, Color3.fromRGB(150, 67, 111), 8)
	offer.Visible = false
	local offerOpen = new("TextButton", offer, {
		Size = UDim2.new(1, -39, 1, 0), BackgroundTransparency = 1, TextColor3 = white,
		Font = Enum.Font.SourceSansBold, TextSize = 15, TextWrapped = true,
	})
	local dismissOffer = new("TextButton", offer, {
		Size = UDim2.fromOffset(39, 44), Position = UDim2.new(1, -39, 0, 0),
		Text = "×", TextColor3 = white, TextSize = 23, BackgroundTransparency = 1,
	})
	local offerSeen = false
	offerOpen.Activated:Connect(function()
		offer.Visible = false
		player:SetAttribute("MoonOpenPasses", os.clock())
	end)
	dismissOffer.Activated:Connect(function() offer.Visible = false end)
	local function showOffer(full)
		local price = player:GetAttribute("MoonPassInfinitePrice")
		local infinite = player:GetAttribute("MoonInfiniteCanister")
		if not full or not price or infinite then
			offer.Visible = false
		elseif Passes.offer(offerSeen, full, infinite, price) then
			offerSeen, offer.Visible = true, true
			offerOpen.Text = T("Never fill again · %d R$", price)
		end
	end
	local sector = panel(viewport, 0, 0, 103, 55, navy, 9)
	sector.AnchorPoint = Vector2.new(1, 0)
	local sectorScale = new("UIScale", sector, { Scale = 1 })
	outline(sector)
	local zoneHeading = text(sector, 7, 35, 89, 13, "", 10, white, Enum.Font.SourceSansBold)
	local tileAward = panel(sector, 103, 60, 148, 24, navy, 7)
	tileAward.AnchorPoint = Vector2.new(1, 0)
	tileAward.Visible = false
	outline(tileAward, View.ice)
	local tileAwardText = text(tileAward, 5, 0, 138, 24, "", 13, View.ice, Enum.Font.SourceSansBold)
	tileAwardText.TextXAlignment = Enum.TextXAlignment.Center
	new("UITextSizeConstraint", tileAwardText, { MaxTextSize = 13 })
	local pendingTileBonus, pendingShards, tileSequence = 0, 0, 0
	zoneHeading.TextScaled = true
	local progress = text(sector, 7, 5, 89, 29, "", 25, View.ice, Enum.Font.GothamBold)
	progress.TextXAlignment, zoneHeading.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
	local tool = text(card, 1, 107, 149, 17, "", 11, white, Enum.Font.SourceSansBold)
	tool.TextStrokeTransparency = 0.3
	local drone = text(card, 1, 126, 149, MobileActionLayout.droneBottom - 126, "", 11, View.ice, Enum.Font.SourceSansBold)
	drone.TextWrapped = true
	drone.TextStrokeTransparency = 0.3
	local cargoFull = false
	player:GetAttributeChangedSignal("MoonPassInfinitePrice"):Connect(function() showOffer(cargoFull) end)
	local function updateDrone()
		drone.Visible = player:GetAttribute("DroneDeployed") == true
		drone.Text = if cargoFull then T("CARGO FULL • SELL AT DEPOT")
			elseif player:GetAttribute("DroneWorking") then T("DRONE SWEEPING") else T("DRONE STANDING BY")
		drone.TextColor3 = if cargoFull then View.amber else View.ice
	end
	player:GetAttributeChangedSignal("DroneDeployed"):Connect(updateDrone)
	player:GetAttributeChangedSignal("DroneWorking"):Connect(updateDrone)
	updateDrone()
	local compass = panel(viewport, 0, 0, 328, 51, navy, 7)
	compass.AnchorPoint = Vector2.new(0.5, 0)
	compass.Position = UDim2.new(0.5, 0, 0, 5)
	compass.Visible = false
	outline(compass)
	local compassScale = new("UIScale", compass, { Scale = 1 })
	local ticks = {}
	for i = 1, 3 do
		ticks[i] = text(compass, 26 + (i - 1) * 126, 1, 24, 15, "", 12,
			if i == 2 then white else muted, Enum.Font.SourceSansBold)
		ticks[i].TextXAlignment = Enum.TextXAlignment.Center
	end
	panel(compass, 8, 17, 312, 2, tile, 1)
	local markers = {}
	for i = 1, 4 do
		local cell = panel(compass, 5 + (i - 1) * 80, 22, 78, 25, tile, 5)
		local tint = if i == 4 then View.ice else white
		local arrow = text(cell, 3, 5, 14, 14, "▲", 12, tint, Enum.Font.SourceSansBold)
		arrow.TextXAlignment = Enum.TextXAlignment.Center
		local name = text(cell, 19, 0, 57, 13, "", 11, tint, Enum.Font.SourceSansBold)
		local distance = text(cell, 19, 12, 57, 12, "", 11, muted, Enum.Font.SourceSansBold)
		markers[i] = { cell, arrow, name, distance }
	end

	local objective = panel(viewport, 0, 0, 328, 62, navy, 11)
	objective.AnchorPoint = Vector2.new(0.5, 0)
	objective.Position = UDim2.new(0.5, 0, 0, 42)
	objective.Visible = false
	outline(objective, View.ice)
	local objectiveScale = new("UIScale", objective, { Scale = 1 })
	local objectiveIcon = icon(objective, 10, 9, "➜", View.ice).Parent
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

	local fullPill = panel(viewport, 0, 0, MobileActionLayout.cargoPillWidth, MobileActionLayout.cargoPillHeight, navy, 12)
	fullPill.AnchorPoint = Vector2.new(0.5, 1)
	fullPill.Visible = false
	outline(fullPill, red)
	local fullArrow = text(fullPill, 9, 4, 19, 19, "▲", 16, red, Enum.Font.SourceSansBold)
	fullArrow.TextXAlignment = Enum.TextXAlignment.Center
	local fullCaption = text(fullPill, 32, 0, 168, 27, "", 14, white, Enum.Font.SourceSansBold)
	fullCaption.Size = UDim2.new(1, -42, 1, 0)
	fullCaption.TextScaled = true
	new("UITextSizeConstraint", fullCaption, { MaxTextSize = 14 })
	fullCaption.TextXAlignment = Enum.TextXAlignment.Center

	local function mobileButton(tint, toolButton)
		local button = new("TextButton", viewport, {
			AnchorPoint = Vector2.new(1, 1), Text = "",
			BorderSizePixel = 0, BackgroundColor3 = tint, Visible = false,
		})
		local body = ButtonStyle.face(button, UDim.new(0.5, 0), true, true)
		local caption = new("TextLabel", body, {
			Position = UDim2.fromScale(0.09, if toolButton then 0.57 else 0.15),
			Size = UDim2.fromScale(0.82, if toolButton then 0.28 else 0.65),
			Text = "", TextColor3 = white, TextScaled = true, TextWrapped = true,
			Font = Enum.Font.SourceSansBold, BackgroundTransparency = 1,
		})
		new("UITextSizeConstraint", caption, { MaxTextSize = 21 })
		if toolButton then
			local glow = new("Frame", body, {
				Position = UDim2.fromScale(0.26, 0.09), Size = UDim2.fromScale(0.48, 0.48),
				BackgroundColor3 = View.amber, BackgroundTransparency = 0.77, BorderSizePixel = 0,
			})
			new("UICorner", glow, { CornerRadius = UDim.new(1, 0) })
			return button, caption, ToolPreview.icon(body, UDim2.fromScale(0.12, 0.025), UDim2.fromScale(0.76, 0.59))
		end
		return button, caption
	end
	local sweep, sweepCaption, showSweepIcon = mobileButton(Color3.fromRGB(33, 40, 64), true)
	local auto, autoCaption = mobileButton(Color3.fromRGB(56, 49, 89), false)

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
	local toastBadge = toastGlyph.Parent
	local toastTitle = text(toast, 46, 5, 249, 19, "", 13, white, Enum.Font.GothamBold)
	local toastDetail = text(toast, 46, 25, 249, 17, "", 11, muted)
	new("UITextSizeConstraint", toastTitle, { MaxTextSize = 13 })
	new("UITextSizeConstraint", toastDetail, { MaxTextSize = 11 })
	local toastScale = 1
	local sequence = 0
	local jump
	local hammerEquipped = false
	local function fit()
		local size = viewport.AbsoluteSize
		local jumpLeft = if jump and jump:IsDescendantOf(playerGui) and jump.AbsoluteSize.X > 0
			then jump.AbsolutePosition.X - viewport.AbsolutePosition.X else nil
		local short = touch and MobileActionLayout.shortLandscape(size.X, size.Y)
		toastBadge.Visible = not short
		toastTitle.TextScaled, toastDetail.TextScaled = short, short
		toastTitle.Position, toastDetail.Position = if short then pos(4, 1) else pos(46, 5),
			if short then pos(4, 11) else pos(46, 25)
		toastTitle.Size, toastDetail.Size = if short then UDim2.new(1, -8, 0, 10) else pos(249, 19),
			if short then UDim2.new(1, -8, 0, 10) else pos(249, 17)
		local bannerScale = math.clamp((size.X - 20) / 328, 0.55, 1)
		objective.Size = pos(328, if short then 34 else 62)
		objectiveIcon.Visible, stepLabel.Visible = not short, not short
		objectiveCargo.Visible, objectiveDistance.Visible = not short, not short
		objectiveTitle.Position, objectiveTitle.Size = if short then pos(10, 0) else pos(45, 4),
			if short then pos(248, 34) else pos(213, 36)
		skip.Position, skip.Size = if short then pos(266, 2) else pos(266, 11),
			if short then pos(53, 30) else pos(53, 40)
		if short then
			local layout = MobileActionLayout.landscape(size.X, size.Y, jumpLeft, action.Visible, fullPill.Visible)
			offer.Parent = viewport
			offer.Position, offer.Size = UDim2.new(1, -78, 0, 106), pos(70, 44)
			offerOpen.Size, offerOpen.TextScaled = UDim2.new(1, -22, 1, 0), true
			dismissOffer.Position, dismissOffer.Size = pos(48, 0), pos(22, 44)
			hudScale.Scale, sectorScale.Scale = layout.statsScale, layout.sectorScale
			card.Position, sector.Position = pos(10, layout.statsY), UDim2.new(1, -8, 0, layout.sectorY)
			compassScale.Scale, objectiveScale.Scale = layout.headerScale, layout.headerScale
			compass.Position, objective.Position = pos(layout.center, 5), pos(layout.center, layout.objectiveY)
			sweep.Size, auto.Size = pos(layout.sweepSize, layout.sweepSize), pos(layout.autoSize, layout.autoSize)
			sweep.Position = UDim2.new(0, layout.rightEdge, 1, -layout.bottom)
			auto.Position = UDim2.new(0, layout.autoRight, 1, -layout.bottom)
			restingScale = layout.actionWidth / 184
			actionScale.Scale, action.Position = restingScale, pos(layout.actionX, layout.trayBottom)
			fullPill.Position, fullPill.Size = pos(layout.cargoX, layout.trayBottom),
				pos(layout.cargoWidth, MobileActionLayout.cargoPillHeight)
			local notice = layout.toast
			toast.Position, toast.Size = pos(notice.x + notice.width / 2, notice.y + notice.height), pos(notice.width, notice.height)
			toastScale = 1
			toastMotion.Scale = toastScale
			return
		end
		local factor = if touch then math.clamp(size.Y / 460, 0.68, 1) else 1
		hudScale.Scale = factor
		offer.Parent = card
		offer.Position = pos(153, 51)
		offer.Size = pos(math.clamp(size.X / factor - 164, 115, 185), 44)
		offerOpen.Size, offerOpen.TextScaled = UDim2.new(1, -39, 1, 0), false
		dismissOffer.Position, dismissOffer.Size = UDim2.new(1, -39, 0, 0), pos(39, 44)
		sectorScale.Scale = 1
		compassScale.Scale, objectiveScale.Scale = bannerScale, bannerScale
		compass.Position = UDim2.new(0.5, 0, 0, 5)
		objective.Position = UDim2.new(0.5, 0, 0, 12 + 51 * bannerScale)
		card.Position = if touch then pos(10, MobileActionLayout.statsTop(size.X)) else UDim2.new(0, 10, 1, -154)
		sector.Position = UDim2.new(1, -10, 0, if size.X < 570 then MobileActionLayout.narrowHudTop else 8)
		restingScale = math.clamp(size.X / 335, 0.9, 1)
		local clearance = if touch then 75 else 68
		local stackX, maxWidth = size.X / 2, MobileActionLayout.cargoPillWidth
		if touch then
			local right, bottom, sweepSize, autoRight, autoSize = MobileActionLayout.fit(size.X, size.Y, jumpLeft)
			sweep.Size, auto.Size = pos(sweepSize, sweepSize), pos(autoSize, autoSize)
			sweep.Position = UDim2.new(0, right, 1, -bottom)
			auto.Position = UDim2.new(0, autoRight, 1, -bottom)
			local stackWidth = math.max(if fullPill.Visible then MobileActionLayout.cargoPillWidth else 0, if action.Visible then 184 * restingScale else 0)
			if stackWidth > 0 then
				clearance = MobileActionLayout.promptClearance(size.X, stackWidth, bottom,
					right, if sweep.Visible then sweepSize else 0, autoRight,
					if auto.Visible then autoSize else 0, hammerEquipped)
				if drone.Visible then
					stackX, maxWidth = MobileActionLayout.promptStack(size.X, size.Y, clearance,
						action.Visible, fullPill.Visible, factor, stackWidth)
					clearance = math.max(clearance, MobileActionLayout.promptClearance(size.X, maxWidth, bottom,
						right, if sweep.Visible then sweepSize else 0, autoRight,
						if auto.Visible then autoSize else 0, hammerEquipped, stackX))
				end
			end
		end
		local fullOffset = if action.Visible then MobileActionLayout.cargoPillOffset else 0
		restingScale = math.min(restingScale, maxWidth / 184)
		actionScale.Scale = restingScale
		action.Position = UDim2.new(0, stackX, 1, -clearance)
		fullPill.Position = UDim2.new(0, stackX, 1, -clearance - fullOffset)
		fullPill.Size = pos(math.min(MobileActionLayout.cargoPillWidth, maxWidth), MobileActionLayout.cargoPillHeight)
		toast.Position = UDim2.new(0.5, 0, 1, -clearance - (if fullPill.Visible and action.Visible then 81 else 41))
		toast.Size = pos(304, 50)
		toastScale = math.min(1, (size.X - 18) / 304)
		toastMotion.Scale = math.max(0.3, toastScale)
	end
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	drone:GetPropertyChangedSignal("Visible"):Connect(fit)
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
		showMobile = function(visible, equipped, enabled, toggled, hammer, previewTool)
			local showSweep, showAuto = touch and visible, touch and visible and equipped
			if sweep.Visible ~= showSweep or auto.Visible ~= showAuto or hammerEquipped ~= hammer then
				sweep.Visible, auto.Visible = showSweep, showAuto
				hammerEquipped = hammer
				if action.Visible or fullPill.Visible then
					fit()
				end
			end
			sweep.Interactable, auto.Interactable = enabled, enabled or toggled
			sweepCaption.Text = if equipped then T("SWEEP") else T("EQUIP")
			autoCaption.Text = if toggled then T("AUTO ON") else T("AUTO OFF")
			auto.BackgroundColor3 = if toggled then Color3.fromRGB(21, 94, 91) else Color3.fromRGB(56, 49, 89)
			showSweepIcon(previewTool)
		end,
		showCompass = function(captions, waypoints)
			local visible = captions ~= nil
			if compass.Visible ~= visible then
				compass.Visible = visible
				fit()
			end
			if visible then
				for i, tick in ticks do
					tick.Text = captions[i]
				end
				for i, marker in markers do
					local waypoint = waypoints[i]
					local cell, arrow, name, distance = table.unpack(marker)
					cell.Visible = waypoint ~= nil
					if waypoint then
						name.Text, distance.Text, arrow.Rotation = table.unpack(waypoint)
					end
				end
			end
		end,
		showFull = function(caption, angle)
			local visible = caption ~= nil
			if fullPill.Visible ~= visible then
				fullPill.Visible = visible
				fit()
			end
			if visible then
				fullCaption.Text = caption
				fullArrow.Visible = angle ~= nil
				fullArrow.Rotation = angle or 0
			end
		end,
		showObjective = function(step, title, cargo, distance, canSkip)
			local visible = step ~= nil
			if objective.Visible ~= visible then
				objective.Visible = visible
				fit()
			end
			if visible then
				skip.Visible = canSkip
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
		update = function(credits, dust, capacity, cleaned, total, name)
			setCredits(credits)
			setCargo(dust, capacity)
			cargoHeading.Text = if dust >= capacity then T("CARGO FULL") else T("DUST CARGO")
			cargoHeading.TextColor3 = if dust >= capacity then red else muted
			cargoFull = dust >= capacity
			showOffer(cargoFull)
			updateDrone()
			local cargoRatio = math.clamp(dust / capacity, 0, 1)
			animate(tankFill, { Size = UDim2.new(1, -4, 0, math.round(cargoRatio * 44)),
				BackgroundColor3 = if cargoFull then red else View.amber })
			local ratio = math.clamp(cleaned / math.max(1, total), 0, 1)
			zoneHeading.Text = T("MOON CLEAN")
			progress.Text = string.format("%d%%", math.floor(ratio * 100))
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
		tileBonus = function(amount, shards)
			pendingTileBonus += amount
			pendingShards += shards or 0
			tileSequence += 1
			local id = tileSequence
			tileAwardText.TextScaled = pendingShards > 0
			tileAwardText.Text = if pendingShards > 0 then T("+%d CR · +%d Shards", pendingTileBonus, pendingShards)
				else T("Tile clean   +%d CR", pendingTileBonus)
			tileAward.Visible = true
			task.delay(2, function()
				if id == tileSequence then
					tileAward.Visible = false
					pendingTileBonus = 0
					pendingShards = 0
				end
			end)
		end,
	}
end

return View
