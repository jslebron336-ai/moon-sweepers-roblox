local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local View = {}
local rgb = Color3.fromRGB
local shell = rgb(250, 245, 233)
local ink = rgb(35, 33, 30)
local muted = rgb(91, 78, 67)
local orange = rgb(255, 176, 100)
local seam = rgb(217, 206, 187)
local auxiliaryPanels = {}

local function new(class, parent, props)
	local item = Instance.new(class)
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local function rounded(parent, radius)
	new("UICorner", parent, { CornerRadius = UDim.new(0, radius) })
end

local function label(parent, position, size, font, color, minSize, maxSize)
	local item = new("TextLabel", parent, {
		Position = position, Size = size, BackgroundTransparency = 1,
		Text = "", Font = font, TextColor3 = color, TextScaled = true,
		TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left,
	})
	new("UITextSizeConstraint", item, { MinTextSize = minSize, MaxTextSize = maxSize })
	return item
end

function View.styleShortcut(button, spec)
	button.TextTransparency = 1
	button.BackgroundColor3 = shell
	button.AutoButtonColor = true
	new("UIStroke", button, { Color = orange, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local icon = label(button, UDim2.fromOffset(8, 8), UDim2.fromOffset(23, 32), Enum.Font.GothamBold, ink, 14, 19)
	icon.Text = spec.icon
	icon.TextXAlignment = Enum.TextXAlignment.Center
	icon.BackgroundColor3 = rgb(table.unpack(spec.color))
	icon.BackgroundTransparency = 0
	rounded(icon, 4)
	label(button, UDim2.fromOffset(38, 0), UDim2.new(1, -44, 1, 0), Enum.Font.GothamBold, ink, 11, 13).Text = button.Text
end

function View.styleHeader(card, width, title, subtitle)
	local header = new("Frame", card, {
		Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(width, 52),
		BackgroundColor3 = shell, BorderSizePixel = 0,
	})
	rounded(header, 6)
	local marker = new("Frame", header, {
		Position = UDim2.fromOffset(6, 7), Size = UDim2.fromOffset(4, 38),
		BackgroundColor3 = orange, BorderSizePixel = 0,
	})
	rounded(marker, 2)
	label(header, UDim2.fromOffset(17, 4), UDim2.new(1, -23, 0, 16), Enum.Font.GothamBold, muted, 9, 11).Text = subtitle
	label(header, UDim2.fromOffset(17, 21), UDim2.new(1, -23, 0, 25), Enum.Font.GothamBold, ink, 15, 22).Text = title
end

function View.connectPrompt(player, id, overlay, open)
	auxiliaryPanels[id] = overlay
	ProximityPromptService.PromptTriggered:Connect(function(prompt, owner)
		if owner == player and prompt:GetAttribute("MissionStation") == id then
			for _, panel in auxiliaryPanels do
				if panel.Visible then
					return
				end
			end
			open()
		end
	end)
end

function View.create(playerGui, touch)
	local gui = new("ScreenGui", playerGui, {
		Name = "Lunar Station Terminal", ResetOnSpawn = false, DisplayOrder = 2,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false,
	})
	local card = new("Frame", gui, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(.5, 0, 1, if touch then -62 else -68),
		Size = UDim2.new(1, -28, 0, 124), BackgroundColor3 = shell, BorderSizePixel = 0,
	})
	new("UISizeConstraint", card, { MaxSize = Vector2.new(316, 124) })
	rounded(card, 10)
	new("UIStroke", card, { Color = seam, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local badge = label(card, UDim2.fromOffset(10, 9), UDim2.fromOffset(24, 24), Enum.Font.GothamBold, ink, 13, 17)
	badge.BackgroundTransparency = 0
	badge.TextXAlignment = Enum.TextXAlignment.Center
	rounded(badge, 5)
	local heading = label(card, UDim2.fromOffset(42, 9), UDim2.new(1, -52, 0, 24), Enum.Font.GothamBold, ink, 11, 15)
	local detail = label(card, UDim2.fromOffset(10, 37), UDim2.new(1, -20, 0, 22), Enum.Font.GothamMedium, muted, 10, 13)
	local price = label(card, UDim2.new(1, -112, 0, 37), UDim2.fromOffset(102, 22), Enum.Font.GothamBold, ink, 10, 13)
	price.BackgroundColor3 = orange
	price.BackgroundTransparency = 0
	price.TextXAlignment = Enum.TextXAlignment.Center
	rounded(price, 4)

	local button = new("TextButton", card, {
		Position = UDim2.fromOffset(8, 66), Size = UDim2.new(1, -16, 0, 50),
		Text = "", BackgroundColor3 = orange, BorderSizePixel = 0,
	})
	rounded(button, 6)
	local primary = label(button, UDim2.fromOffset(6, 4), UDim2.new(1, -12, 0, 21), Enum.Font.GothamBold, ink, 11, 15)
	local secondary = label(button, UDim2.fromOffset(6, 25), UDim2.new(1, -12, 0, 16), Enum.Font.GothamMedium, ink, 10, 12)
	primary.TextXAlignment, secondary.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
	local fill = new("Frame", button, {
		Position = UDim2.fromOffset(5, 44), Size = UDim2.fromOffset(0, 3),
		BackgroundColor3 = ink, BorderSizePixel = 0,
	})
	rounded(fill, 2)
	local tween

	return {
		button = button,
		hide = function()
			gui.Enabled = false
		end,
		show = function(spec, title, action, description, cost, control)
			badge.Text = spec.icon
			badge.BackgroundColor3 = rgb(table.unpack(spec.color))
			heading.Text, primary.Text, secondary.Text = title, action, control
			detail.Text, price.Text = description, cost or ""
			price.Visible = cost ~= nil
			detail.Size = UDim2.new(1, if cost then -128 else -20, 0, 22)
			gui.Enabled = true
		end,
		hold = function(seconds)
			if tween then
				tween:Cancel()
			end
			fill.Size = UDim2.fromOffset(0, 3)
			if seconds and seconds > 0 then
				tween = TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), {
					Size = UDim2.new(1, -10, 0, 3),
				})
				tween:Play()
			end
		end,
	}
end

return View
