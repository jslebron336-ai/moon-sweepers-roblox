local TweenService = game:GetService("TweenService")
local Card = require(script.Parent.StationCard)

local View = {}
local ink = Color3.fromRGB(35, 33, 30)
local orange = Color3.fromRGB(255, 180, 105)

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function round(parent, radius)
	make("UICorner", parent, {CornerRadius = UDim.new(0, radius)})
end

local function label(parent, position, size, color, textSize, align)
	local object = make("TextLabel", parent, {
		Position = position, Size = size, BackgroundTransparency = 1, Text = "",
		TextColor3 = color, TextSize = textSize, TextXAlignment = align or Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Font = Enum.Font.GothamBold, AutoLocalize = false,
	})
	object:SetAttribute("Localized", true)
	return object
end

function View.create(parent)
	local card = make("Frame", parent, {
		Name = "Station card", AnchorPoint = Vector2.new(0, 1), Visible = false,
		BackgroundColor3 = Color3.fromRGB(250, 245, 233), BorderSizePixel = 0,
	})
	round(card, 12)
	make("UIStroke", card, {Color = Color3.fromRGB(217, 206, 187)})
	local center = Enum.TextXAlignment.Center
	local icon = label(card, UDim2.fromOffset(9, 7), UDim2.fromOffset(24, 24), ink, 17, center)
	icon.BackgroundColor3, icon.BackgroundTransparency = orange, 0
	round(icon, 6)
	local title = label(card, UDim2.fromOffset(40, 7), UDim2.new(1, -50, 0, 24), ink, 14)
	local detail = label(card, UDim2.fromOffset(10, 32), UDim2.new(1, -20, 0, 20),
		Color3.fromRGB(91, 78, 67), 12)
	local price = label(card, UDim2.new(1, -90, 0, 32), UDim2.fromOffset(80, 20), ink, 12, center)
	detail.TextWrapped, detail.TextScaled, price.TextScaled = true, true, true
	for _, item in {detail, price} do
		make("UITextSizeConstraint", item, {MinTextSize = 9, MaxTextSize = 12})
	end
	price.BackgroundColor3, price.BackgroundTransparency = orange, 0
	round(price, 5)

	local button = make("TextButton", card, {
		Position = UDim2.fromOffset(8, 55), Size = UDim2.new(1, -16, 0, 50),
		BackgroundColor3 = orange, BorderSizePixel = 0, Text = "", Selectable = false,
	})
	round(button, 8)
	local action = label(button, UDim2.fromOffset(6, 3), UDim2.new(1, -12, 0, 22), ink, 14, center)
	local control = label(button, UDim2.fromOffset(6, 24), UDim2.new(1, -12, 0, 17), ink, 12, center)
	local progress = make("Frame", button, {
		Position = UDim2.new(0, 6, 1, -6), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = ink, BorderSizePixel = 0,
	})
	round(progress, 2)
	local tween

	return {
		button = button,
		set = function(content, hint)
			if content then
				icon.Text, title.Text, action.Text = content.icon, content.title, content.action
				detail.Text, price.Text = content.detail, content.cost or ""
				price.Visible = content.cost ~= nil
				detail.Size = UDim2.new(1, if content.cost then -105 else -20, 0, 20)
				control.Text = hint
			end
			card.Visible = content ~= nil
		end,
		position = function(x, bottom, width)
			card.Position = UDim2.fromOffset(x, bottom)
			card.Size = UDim2.fromOffset(width, Card.Height)
		end,
		hold = function(seconds)
			if tween then
				tween:Cancel()
			end
			progress.Size = UDim2.fromOffset(0, 3)
			if seconds and seconds > 0 then
				tween = TweenService:Create(progress, TweenInfo.new(seconds, Enum.EasingStyle.Linear),
					{Size = UDim2.new(1, -12, 0, 3)})
				tween:Play()
			end
		end,
	}
end

return View
