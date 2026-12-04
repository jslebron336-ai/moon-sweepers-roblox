local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("PlayerLocale"))(Players.LocalPlayer)
local TweenService = game:GetService("TweenService")

local View = {}

View.ice = Color3.fromRGB(112, 245, 223)
View.amber = Color3.fromRGB(255, 202, 123)
View.lilac = Color3.fromRGB(198, 177, 255)
local white = Color3.fromRGB(236, 246, 255)
local muted = Color3.fromRGB(177, 197, 221)
local navy = Color3.fromRGB(13, 22, 39)
local tile = Color3.fromRGB(27, 45, 66)
local stroke = Color3.fromRGB(72, 111, 145)
local amber = Color3.fromRGB(255, 176, 100)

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

local function meter(parent, x, y, width, color, height)
	local track = panel(parent, x, y, width, height or 5, tile, 3)
	local fill = panel(track, 0, 0, 0, height or 5, color, 3)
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
	local card = panel(viewport, 14, 12, 316, 172, navy, 15)
	outline(card)
	new("UIGradient", card, { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 183, 224)), Rotation = 65 })
	local hudScale = new("UIScale", card, { Scale = 1 })
	local pulse = panel(card, 13, 13, 3, 34, View.ice, 2)
	pulse.Name = "Mission light"
	text(card, 24, 9, 273, 15, T("OUTPOST 07   /   SURFACE OPERATIONS"), 10, View.ice, Enum.Font.GothamBold)
	text(card, 24, 25, 277, 24, T("MOON SWEEPERS"), 21, white, Enum.Font.GothamBold)

	local creditTile = panel(card, 13, 55, 136, 52, tile, 9)
	local cargoTile = panel(card, 157, 55, 146, 52, tile, 9)
	icon(creditTile, 8, 11, "¤", View.ice)
	icon(cargoTile, 8, 11, "▣", View.amber)
	text(creditTile, 41, 5, 88, 16, T("CREDITS"), 10, muted, Enum.Font.GothamBold)
	local creditLabel = text(creditTile, 41, 22, 89, 24, "", 17, white, Enum.Font.GothamBold)
	local cargoHeading = text(cargoTile, 41, 5, 98, 16, T("DUST CARGO"), 10, muted, Enum.Font.GothamBold)
	local cargoLabel = text(cargoTile, 41, 22, 100, 24, "", 16, white, Enum.Font.GothamBold)
	local cargoBar = meter(cargoTile, 8, 44, 130, amber, 7)
	cargoBar.Parent.BackgroundColor3 = navy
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
	local quest = panel(viewport, 0, 0, 0, 64, navy, 9)
	quest.AnchorPoint = Vector2.new(0.5, 0)
	quest.Visible = false
	outline(quest, amber)
	local objective = icon(quest, 10, 20, "◆", amber)
	local instructionLabel = text(quest, 43, 5, 0, 54, "", 14, white, Enum.Font.GothamBold)
	instructionLabel.Size = UDim2.new(1, -117, 0, 54)
	instructionLabel.TextWrapped = true
	local skip = new("TextButton", quest, {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 10),
		Size = pos(59, 44), BackgroundColor3 = tile, BorderSizePixel = 0,
		Text = T("SKIP"), TextColor3 = View.ice, TextSize = 12, Font = Enum.Font.GothamBold,
	})
	round(skip, 6)
	outline(skip)

	local actionWidth = if touch then 88 else 216
	local actionHeight = if touch then 88 else 54
	local action = new("TextButton", viewport, {
		Size = pos(actionWidth, actionHeight), AnchorPoint = Vector2.new(if touch then 1 else 0.5, 1),
		Position = if touch then UDim2.new(1, -16, 1, -119) else UDim2.new(0.5, 0, 1, -68),
		BackgroundColor3 = View.ice,
		Text = "", BorderSizePixel = 0, Visible = false, AutoButtonColor = false,
	})
	round(action, if touch then 44 else 12)
	outline(action, navy).Thickness = 2
	local primary = text(action, 8, if touch then 20 else 6, actionWidth - 16, 22, "", 15, navy, Enum.Font.GothamBold)
	local secondary = text(action, 8, if touch then 43 else 29, actionWidth - 16, 17, "", 11, navy, Enum.Font.GothamMedium)
	primary.TextXAlignment, secondary.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
	local holdBar = panel(action, if touch then 22 else 9, if touch then 65 else 49, 0, 3, navy, 2)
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
	local stationActive = false
	local hasGuide = false
	local function fit()
		local size = viewport.AbsoluteSize
		local factor = if touch then math.clamp(math.min(size.X / 520, size.Y / 470), 0.71, 1) else 1
		hudScale.Scale = factor
		card.Position = if touch then pos(9, 8) else pos(14, 12)
		restingScale = math.clamp(size.X / 335, 0.9, 1)
		actionScale.Scale = restingScale
		local cardEdge = 16 + 316 * factor
		local wideQuest = size.X >= 760
		local rightReserve = if touch and size.Y < 420 then 116 else 10
		local questLeft = if wideQuest then cardEdge else 10
		local questWidth = math.min(424, math.max(124, size.X - rightReserve - questLeft))
		local questCenter = math.clamp(size.X / 2, questLeft + questWidth / 2,
			math.max(questLeft + questWidth / 2, size.X - rightReserve - questWidth / 2))
		quest.Size = UDim2.fromOffset(questWidth, 64)
		quest.Position = pos(questCenter, if wideQuest then 64 else 20 + 172 * factor)
		quest.Visible = hasGuide and not (touch and stationActive and size.Y < 405)
		if touch then
			if size.X >= cardEdge + 304 * factor + 110 then
				toast.AnchorPoint = Vector2.new(1, 0)
				toast.Position = UDim2.new(1, -9, 0, 8)
			else
				toast.AnchorPoint = Vector2.new(0, 0)
				toast.Position = pos(9, 20 + 172 * factor + (if not wideQuest and quest.Visible then 70 else 0))
			end
			toastScale = math.min(factor, math.max(1, size.X - 18) / 304)
			toastMotion.Scale = toastScale
		else
			toast.Position = UDim2.new(0.5, 0, 1, -132)
		end
	end
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	return {
		action = action,
		skipGuide = skip,
		setStationActive = function(active)
			if stationActive ~= active then
				stationActive = active
				fit()
			end
		end,
		showAction = function(title, subtitle, tint)
			action.Visible = title ~= nil
			if title then
				primary.Text, secondary.Text = title, subtitle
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
					Size = pos(if touch then 44 else 198, 3),
				})
				holdTween:Play()
			end
		end,
		update = function(credits, dust, capacity, cleaned, total, name, zoneName)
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
		end,
		guide = function(step, instruction)
			local visible = instruction ~= ""
			objective.Text = if step == "Sell" then "↓" elseif step == "Upgrade" then "✦" else "◆"
			instructionLabel.Text = instruction
			if hasGuide ~= visible then
				hasGuide = visible
				fit()
			end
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
