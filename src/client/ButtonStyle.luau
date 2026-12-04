local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Style = {}
Style.ink = Color3.fromRGB(24, 34, 57)

function Style.make(class, parent, properties)
	local item = Instance.new(class)
	for key, value in properties do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local make = Style.make
local snow = Color3.fromRGB(255, 255, 255)

function Style.face(button, radius, round, press)
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	local body = make("Frame", button, {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	})
	local function layer(size, color)
		local frame = make("Frame", body, { Size = size, BackgroundColor3 = color, BorderSizePixel = 0 })
		make("UICorner", frame, { CornerRadius = radius })
		make("UIStroke", frame, { Color = Style.ink, Thickness = 2.5 })
		return frame
	end
	layer(UDim2.fromScale(1, 1), Style.ink)
	local front = layer(UDim2.new(1, 0, 1, if round then -3 else -5), snow)
	local gradient = make("UIGradient", front, { Rotation = 90 })
	local function paint()
		local tint = button.BackgroundColor3
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, tint:Lerp(snow, 0.68)),
			ColorSequenceKeypoint.new(0.25, tint:Lerp(snow, 0.24)),
			ColorSequenceKeypoint.new(0.26, tint),
			ColorSequenceKeypoint.new(1, tint:Lerp(Style.ink, 0.21)),
		})
	end
	button:GetPropertyChangedSignal("BackgroundColor3"):Connect(paint)
	paint()
	if press then
		local scale = make("UIScale", body, { Scale = 1 })
		local motion, held
		local function move(target, seconds, easing)
			if motion then
				motion:Cancel()
			end
			motion = TweenService:Create(scale, TweenInfo.new(seconds, easing), { Scale = target })
			motion:Play()
		end
		button.InputBegan:Connect(function(input)
			if not held and button.Interactable and (input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1) then
				held = input
				move(0.91, 0.09, Enum.EasingStyle.Quad)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input == held then
				held = nil
				move(1, 0.27, Enum.EasingStyle.Elastic)
			end
		end)
	end
	return body
end

return Style
