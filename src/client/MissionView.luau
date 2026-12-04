local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("PlayerLocale"))(Players.LocalPlayer)
local TweenService = game:GetService("TweenService")

local DispatchLayout = require(script.Parent.DispatchLayout)
local StationCard = require(script.Parent.StationCard)
local StationView = require(script.Parent.StationView)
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

function View.create(playerGui, touch)
	local gui = new("ScreenGui", playerGui, {
		Name = "Lunar Mission HUD", ResetOnSpawn = false, DisplayOrder = 2,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local viewport = new("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local stationView = StationView.create(viewport)
	local card = panel(viewport, 14, 12, 316, 195, navy, 15)
	outline(card)
	new("UIGradient", card, { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 183, 224)), Rotation = 65 })
	local hudScale = new("UIScale", card, { Scale = 1 })
	if touch then
		card.Size = pos(316, 150)
	else
		local pulse = panel(card, 13, 13, 3, 34, View.ice, 2)
		pulse.Name = "Mission light"
		text(card, 24, 9, 273, 15, T("OUTPOST 07   /   SURFACE OPERATIONS"), 10, View.ice, Enum.Font.GothamBold)
		text(card, 24, 25, 277, 24, T("MOON SWEEPERS"), 21, white, Enum.Font.GothamBold)
	end

	local creditTile = panel(card, 13, 55, 136, 52, tile, 9)
	local cargoTile = panel(card, 157, 55, 146, 52, tile, 9)
	icon(creditTile, 8, 11, "¤", View.ice)
	icon(cargoTile, 8, 11, "▣", View.amber)
	text(creditTile, 41, 5, 88, 16, T("CREDITS"), 10, muted, Enum.Font.GothamBold)
	local creditLabel = text(creditTile, 41, 22, 89, 24, "", 17, white, Enum.Font.GothamBold)
	local cargoHeading = text(cargoTile, 41, 5, 98, 16, T("DUST CARGO"), 10, muted, Enum.Font.GothamBold)
	local cargoLabel = text(cargoTile, 41, 22, 100, 24, "", 16, white, Enum.Font.GothamBold)
	local cargoBar = meter(cargoTile, 8, 47, 130, View.amber)
	local setCredits = counter(creditLabel, function(value)
		return T("%d CR", value)
	end)
	local setCargo = counter(cargoLabel, function(value, capacity)
		return T("%d / %d", value, capacity)
	end)
	local zoneHeading = text(card, 13, 116, 140, 15, T("SECTOR CLEAN"), 10, View.ice, Enum.Font.GothamBold)
	local progress = text(card, 155, 113, 147, 19, "", 13, white, Enum.Font.GothamBold)
	progress.TextXAlignment = Enum.TextXAlignment.Right
	local sectorBar = meter(card, 13, 137, 290, View.ice)
	local tool = text(card, 13, 151, 290, 16, "", 12, white, Enum.Font.GothamBold)
	local hint = text(card, 13, 169, 290, 20, "", 15, View.ice, Enum.Font.GothamBold)
	if touch then
		for _, item in {creditTile, cargoTile, zoneHeading, progress, sectorBar, tool, hint} do
			item.Position = pos(item.Position.X.Offset, item.Position.Y.Offset - 45)
		end
	end
	hint:SetAttribute("Localized", true)
	hint.AutoLocalize = false
	local objective = ""
	local hintFade

	local action = new("TextButton", viewport, {
		Size = pos(216, 54), AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -67), BackgroundColor3 = View.ice,
		Text = "", BorderSizePixel = 0, Visible = false, AutoButtonColor = false,
	})
	local actionCorner = new("UICorner", action, { CornerRadius = UDim.new(0, 12) })
	outline(action, Color3.fromRGB(220, 250, 247))
	local primary = text(action, 8, 6, 200, 22, "", 15, navy, Enum.Font.GothamBold)
	local secondary = text(action, 8, 29, 200, 17, "", 11, navy, Enum.Font.GothamMedium)
	primary.TextXAlignment, secondary.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
	local holdBar = panel(action, 9, 49, 0, 3, navy, 2)
	holdBar.BackgroundTransparency = 0.48
	local actionScale = new("UIScale", action, { Scale = 1 })
	local holdTween
	local restingScale = 1
	local holdWidth = 198
	local autoSweep = new("TextButton", viewport, {
		Size = pos(168, 44), AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -122), BackgroundColor3 = navy,
		TextColor3 = white, TextSize = 13, Font = Enum.Font.GothamBold,
		BorderSizePixel = 0, Visible = false,
	})
	round(autoSweep, 12)
	outline(autoSweep)
	local cargoStatus = text(viewport, 0, 0, 166, 28, "", 13, View.amber, Enum.Font.GothamBold)
	cargoStatus.AnchorPoint = Vector2.new(0.5, 1)
	cargoStatus.BackgroundColor3 = navy
	cargoStatus.BackgroundTransparency = 0
	cargoStatus.TextXAlignment = Enum.TextXAlignment.Center
	cargoStatus.Visible = false
	cargoStatus.AutoLocalize = false
	cargoStatus:SetAttribute("Localized", true)
	round(cargoStatus, 14)
	outline(cargoStatus, View.amber)

	local toast = new("CanvasGroup", viewport, {
		Size = pos(304, 50), BackgroundColor3 = navy, BorderSizePixel = 0,
	})
	round(toast, 12)
	toast.AnchorPoint = Vector2.new(0.5, 1)
	toast.Visible = false
	local toastLine = outline(toast)
	local toastMotion = new("UIScale", toast, { Scale = 1 })
	local toastGlyph = icon(toast, 10, 12, "✓", View.ice)
	local toastTitle = text(toast, 46, 5, 249, 19, "", 13, white, Enum.Font.GothamBold)
	local toastDetail = text(toast, 46, 25, 249, 17, "", 11, muted)
	local toastScale = 1
	local toastFits = not touch
	local toastFade
	local sequence = 0
	local roundAction = false
	local statusText
	local stationContent
	local autoRequested = false
	local function fitControls()
		local size = viewport.AbsoluteSize
		local split, statusOffset, statusFits = DispatchLayout.mobileStatus(size.X, size.Y, hudScale.Scale, action.Visible, touch and roundAction)
		local sweepCenter = if split then DispatchLayout.sweepCenter(size.X) else size.X * 0.5
		action.ClipsDescendants = split
		action.Size = if split then pos(76, 76) else pos(216, 54)
		actionCorner.CornerRadius = if split then UDim.new(0.5, 0) else UDim.new(0, 12)
		action.Position = UDim2.new(0, sweepCenter, 1, if touch then -62 else -68)
		primary.Size = if split then pos(66, 42) else pos(200, 22)
		primary.Position = if split then pos(5, 15) else pos(8, if secondary.Visible then 6 else 15)
		primary.TextWrapped = split
		primary.TextSize = if split then 12 else 15
		holdWidth = if split then 46 else 198
		holdBar.Position = if split then pos(15, 58) else pos(9, 49)
		autoSweep.Size = if split then pos(120, 44) else pos(168, 44)
		autoSweep.Position = UDim2.new(0, if split then sweepCenter - 111 else sweepCenter, 1,
			if split then -78 elseif action.Visible then -122 else -62)
		local cargoCenter = if touch and not statusFits then DispatchLayout.compactCargoCenter(size.X, size.Y, hudScale.Scale, statusOffset) else nil
		cargoStatus.Position = UDim2.new(0, cargoCenter or size.X / 2, 1, -statusOffset)
		cargoStatus.Visible = statusText ~= nil and (statusFits or cargoCenter ~= nil)
		autoSweep.Visible = autoRequested
		playerGui:SetAttribute("CompactStationCard", stationContent ~= nil and touch and size.X < 660)
		if not touch then
			toast.Position = UDim2.new(0.5, 0, 1, if stationContent then -(68 + StationCard.Height + 8) else -132)
		end
		if stationContent then
			local hudRight = if touch then 9 + 316 * hudScale.Scale else 330
			local hudBottom = if touch then DispatchLayout.mobileHudBottom(hudScale.Scale) else 207
			local x, bottom, width, autoX, autoBottom, autoFits = StationCard.fit(size.X, size.Y, touch, hudRight, hudBottom)
			stationView.position(x, bottom, width)
			autoSweep.Size = pos(112, 44)
			autoSweep.Position = pos(autoX, autoBottom)
			autoSweep.Visible = autoRequested and autoFits
			local cargoBottom = bottom - StationCard.Height - 8
			if autoSweep.Visible and math.abs(autoX - size.X / 2) < 147 then
				cargoBottom = math.min(cargoBottom, autoBottom - 52)
			end
			cargoStatus.Position = pos(size.X / 2, cargoBottom)
			cargoStatus.Visible = statusText ~= nil and cargoBottom >= 112
				and (size.X / 2 - 83 >= hudRight + 8 or cargoBottom >= hudBottom + 36)
			if touch then
				toast.Visible = false
			end
		end
	end
	local function fit()
		local size = viewport.AbsoluteSize
		local factor = if touch then math.clamp(math.min(size.X / 520, size.Y / 470), 0.71, 1) else 1
		hudScale.Scale = factor
		card.Position = if touch then pos(9, 60) else pos(14, 12)
		restingScale = math.clamp(size.X / 335, 0.9, 1)
		actionScale.Scale = restingScale
		fitControls()
		if touch then
			local y = DispatchLayout.mobileHudBottom(factor) + 8
			toast.AnchorPoint = Vector2.new(0, 0)
			toast.Position = pos(9, y)
			toastScale = math.min(factor, math.max(1, size.X - 18) / 304)
			toastFits = y + 50 * toastScale <= size.Y * 0.62
			if not toastFits then
				toast.Visible = false
			end
			toastMotion.Scale = toastScale
		end
	end
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	gui:GetAttributeChangedSignal("OnboardingOwnsObjective"):Connect(function()
		if touch and gui:GetAttribute("OnboardingOwnsObjective") then
			toast.Visible = false
		end
	end)
	fit()

	return {
		gui = gui,
		action = action,
		autoSweep = autoSweep,
		stationButton = stationView.button,
		stationHold = stationView.hold,
		showStation = function(content, hint)
			stationContent = content
			stationView.set(content, hint)
			fitControls()
		end,
		cargoStatus = function(content)
			statusText = content
			cargoStatus.Text = content or ""
			fitControls()
		end,
		showAutoSweep = function(visible, enabled)
			autoRequested = visible
			autoSweep.Text = if enabled then "AUTO SWEEP: ON" else "AUTO SWEEP: OFF"
			autoSweep.BackgroundColor3 = if enabled then Color3.fromRGB(39, 77, 71) else navy
			fitControls()
		end,
		showAction = function(title, subtitle, tint, isSweep)
			action.Visible = title ~= nil
			roundAction = isSweep == true
			if title then
				primary.Text, secondary.Text = title, subtitle or ""
				secondary.Visible = subtitle ~= nil
				action.BackgroundColor3 = tint
			end
			fitControls()
		end,
		hold = function(seconds)
			if holdTween then
				holdTween:Cancel()
			end
			holdBar.Size = pos(0, 3)
			animate(actionScale, { Scale = if seconds then restingScale * 0.96 else restingScale }, 0.11)
			if seconds and seconds > 0 then
				holdTween = TweenService:Create(holdBar, TweenInfo.new(seconds, Enum.EasingStyle.Linear), {
					Size = pos(holdWidth, 3),
				})
				holdTween:Play()
			end
		end,
		update = function(credits, dust, capacity, cleaned, total, name, instruction, zoneName)
			setCredits(credits)
			setCargo(dust, capacity)
			cargoHeading.Text = if dust >= capacity then T("CARGO FULL") else T("DUST CARGO")
			cargoHeading.TextColor3 = if dust >= capacity then View.amber else muted
			animate(cargoBar, { Size = UDim2.fromScale(math.clamp(dust / capacity, 0, 1), 1) })
			local ratio = math.clamp(cleaned / math.max(1, total), 0, 1)
			zoneHeading.Text = zoneName
			progress.Text = T("%d%%  ·  %d / %d", math.floor(ratio * 100), cleaned, total)
			animate(sectorBar, { Size = UDim2.fromScale(ratio, 1.05) })
			tool.Text = name
			if objective ~= instruction then
				objective = instruction
				hint.Text = instruction
				if hintFade then
					hintFade:Cancel()
				end
				hint.TextTransparency = 0
				if instruction ~= "" then
					hintFade = TweenService:Create(hint, TweenInfo.new(0.35, Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out, 0, false, 7), { TextTransparency = 1 })
					hintFade:Play()
				end
			end
		end,
		toast = function(title, detail, tint, glyph)
			if not toastFits or (touch and (stationContent or gui:GetAttribute("OnboardingOwnsObjective"))) then
				return
			end
			sequence += 1
			local id = sequence
			if toastFade then
				toastFade:Cancel()
			end
			toastTitle.Text, toastDetail.Text = title, detail
			toastLine.Color, toastGlyph.TextColor3, toastGlyph.Text = tint, tint, glyph
			toast.GroupTransparency = 0
			toast.Visible = true
			toastMotion.Scale = toastScale * 0.91
			animate(toastMotion, { Scale = toastScale }, 0.19)
			toastFade = TweenService:Create(toast, TweenInfo.new(0.25, Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out, 0, false, 2.55), { GroupTransparency = 1 })
			toastFade.Completed:Connect(function(state)
				if id == sequence and state == Enum.PlaybackState.Completed then
					toast.Visible = false
				end
			end)
			toastFade:Play()
		end,
	}
end

return View
