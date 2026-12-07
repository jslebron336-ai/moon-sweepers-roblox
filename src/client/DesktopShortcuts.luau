local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Dock = require(script.Parent.ActionDock)
local make = require(script.Parent.ButtonStyle).make
local Audio = require(script.Parent.MissionAudio)
local Shortcuts = {}

function Shortcuts.mount(player, playerGui, T, toggleCamera)
	local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
	local remote = shared:WaitForChild("GuidanceAction")
	local Guidance = require(shared:WaitForChild("ProgressionGuidance"))
	local Settings = require(shared:WaitForChild("MissionSettings"))
	local toolLevel = player:WaitForChild("MoonInventory"):WaitForChild("ToolLevel")
	local cyan = Color3.fromRGB(112, 245, 223)
	local white = Color3.fromRGB(239, 247, 255)
	local navy = Color3.fromRGB(24, 34, 57)
	local screen = make("ScreenGui", playerGui, {
		Name = "Desktop Shortcuts", ResetOnSpawn = false, DisplayOrder = 9, Enabled = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local shade = make("Frame", screen, {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.48, Active = true,
	})
	local panel = make("Frame", shade, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(440, 388), BackgroundColor3 = navy,
		SelectionGroup = true,
	})
	make("UICorner", panel, { CornerRadius = UDim.new(0, 14) })
	make("UIStroke", panel, { Color = cyan, Transparency = 0.3 })
	local scale = make("UIScale", panel, {})
	local function fit()
		scale.Scale = math.clamp(math.min((shade.AbsoluteSize.X - 24) / 440, (shade.AbsoluteSize.Y - 16) / 388), 0.35, 1)
	end
	shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local function label(parent, class, caption, x, y, width, height)
		return make(class, parent, {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height),
			Text = caption, TextColor3 = white, TextScaled = true, Font = Enum.Font.SourceSansBold,
			BackgroundTransparency = 1,
		})
	end
	local title = label(panel, "TextLabel", T("Settings"), 16, 12, 310, 28)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = label(panel, "TextButton", "×", 390, 8, 36, 36)
	close.Modal = true
	local camera = label(panel, "TextButton", "", 30, 69, 380, 42)
	camera.BackgroundColor3 = cyan
	camera.BackgroundTransparency = 0
	camera.TextColor3 = navy
	make("UICorner", camera, { CornerRadius = UDim.new(0, 8) })
	make("UITextSizeConstraint", camera, { MaxTextSize = 22 })
	local guide = label(panel, "TextButton", "", 30, 120, 380, 48)
	guide.BackgroundColor3, guide.BackgroundTransparency, guide.TextColor3 = cyan, 0, navy
	make("UICorner", guide, { CornerRadius = UDim.new(0, 8) })
	make("UITextSizeConstraint", guide, { MaxTextSize = 22 })
	local hint = label(panel, "TextLabel", T("Auto hides the line at tool level 3."), 30, 173, 380, 24)
	make("UITextSizeConstraint", hint, { MaxTextSize = 17 })

	local adjustSlider = {}
	local function slider(channel, y)
		local attribute = "Moon" .. channel .. "Volume"
		local value = label(panel, "TextLabel", "", 30, y, 380, 20)
		value.TextXAlignment = Enum.TextXAlignment.Left
		make("UITextSizeConstraint", value, { MaxTextSize = 18 })
		local hit = label(panel, "TextButton", "", 30, y + 16, 380, 34)
		hit.Selectable = true
		local track = make("Frame", hit, {
			Size = UDim2.new(1, -16, 0, 6), Position = UDim2.new(0, 8, 0.5, -3),
			BackgroundColor3 = Color3.fromRGB(57, 77, 104), BorderSizePixel = 0,
		})
		local fill = make("Frame", track, { BackgroundColor3 = cyan, BorderSizePixel = 0 })
		local thumb = make("Frame", track, {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = cyan, BorderSizePixel = 0,
		})
		make("UICorner", thumb, { CornerRadius = UDim.new(1, 0) })
		local drag, current
		local function draw(volume)
			current = volume
			fill.Size = UDim2.fromScale(volume / 100, 1)
			thumb.Position = UDim2.fromScale(volume / 100, 0.5)
			value.Text = T("%s · %d%%", T(channel), volume)
		end
		local function apply(input)
			local ratio = (input.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X)
			draw(math.round(math.clamp(ratio, 0, 1) * 100))
			Audio[channel].Volume = current / 100
		end
		hit.InputBegan:Connect(function(input)
			if drag or player:GetAttribute(attribute) == nil then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				drag = input
				apply(input)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if drag and (input == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement)) then apply(input) end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input == drag then
				drag = nil
				remote:FireServer(channel, current)
			end
		end)
		adjustSlider[hit] = function(direction)
			if drag or player:GetAttribute(attribute) == nil then return end
			local volume = Settings.stepVolume(current, direction)
			if volume ~= current then
				draw(volume)
				Audio[channel].Volume = volume / 100
				remote:FireServer(channel, volume)
			end
		end
		local function sync()
			if not drag then draw(Settings.volume(player:GetAttribute(attribute))) end
		end
		player:GetAttributeChangedSignal(attribute):Connect(sync)
		sync()
	end
	slider("Music", 203)
	slider("SFX", 255)
	local controllerAction = "MoonAdjustVolume"
	local previousSelection
	screen:GetPropertyChangedSignal("Enabled"):Connect(function()
		if screen.Enabled then
			local inputType = UserInputService:GetLastInputType()
			if inputType.Name:match("^Gamepad") then
				previousSelection = GuiService.SelectedObject
				GuiService.SelectedObject = if camera.Visible then camera else guide
			end
			ContextActionService:BindActionAtPriority(controllerAction, function(_, inputState, input)
				local adjust = adjustSlider[GuiService.SelectedObject]
				if not adjust then return Enum.ContextActionResult.Pass end
				if inputState == Enum.UserInputState.Begin then
					adjust(if input.KeyCode == Enum.KeyCode.DPadLeft then -1 else 1)
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight)
		else
			ContextActionService:UnbindAction(controllerAction)
			local selected = GuiService.SelectedObject
			if selected and selected:IsDescendantOf(panel) then
				GuiService.SelectedObject = if previousSelection and previousSelection.Parent then previousSelection else nil
			end
			previousSelection = nil
		end
	end)

	local rescue = label(panel, "TextButton", "", 30, 314, 380, 48)
	rescue.BackgroundColor3, rescue.BackgroundTransparency, rescue.TextColor3 = cyan, 0, navy
	make("UICorner", rescue, { CornerRadius = UDim.new(0, 8) })
	make("UITextSizeConstraint", rescue, { MaxTextSize = 20 })
	local function refreshRescue()
		local remaining = Settings.cooldownRemaining(player:GetAttribute("MoonSafeGroundAt"), workspace:GetServerTimeNow())
		local driving = player:GetAttribute("MoonFleetVehicle") ~= nil
		rescue.Interactable = not driving and remaining == 0
		rescue.Text = if driving then T("Exit your vehicle first") elseif remaining > 0
			then T("Safe ground available in %d s", remaining) else T("Stuck? Move to safe ground")
		rescue.BackgroundColor3 = if rescue.Interactable then cyan else Color3.fromRGB(156, 173, 196)
	end
	rescue.Activated:Connect(function()
		remote:FireServer("SafeGround")
	end)
	player:GetAttributeChangedSignal("MoonSafeGroundAt"):Connect(refreshRescue)
	player:GetAttributeChangedSignal("MoonFleetVehicle"):Connect(refreshRescue)
	screen:GetPropertyChangedSignal("Enabled"):Connect(refreshRescue)
	task.spawn(function()
		while screen.Parent do
			if screen.Enabled then refreshRescue() end
			task.wait(0.25)
		end
	end)
	local function refresh()
		camera.Visible = player:GetAttribute("MoonFleetVehicle") == nil
		local cameraMode = T(if player.CameraMode == Enum.CameraMode.LockFirstPerson then "Third person" else "First person")
		camera.Text = if UserInputService.TouchEnabled then cameraMode else T("%s [V]", cameraMode)
		local mode = player:GetAttribute("MoonGuideMode")
		local state = if Guidance.showLine(mode, toolLevel.Value, false) then T("On") else T("Off")
		guide.Text = T("Guide line: %s", if mode == "On" or mode == "Off" then state else T("Auto (%s)", state))
		guide.Interactable = mode ~= nil
	end
	close.Activated:Connect(function()
		screen.Enabled = false
	end)
	camera.Activated:Connect(toggleCamera)
	guide.Activated:Connect(function()
		remote:FireServer("Guide", Guidance.nextMode(player:GetAttribute("MoonGuideMode")))
	end)
	Dock.add(playerGui, 5, "settings", T("Settings"), Color3.fromRGB(255, 202, 123), "K").Activated:Connect(function()
		screen.Enabled = not screen.Enabled
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed then
			if input.KeyCode == Enum.KeyCode.M then
				screen.Enabled = false
			elseif input.KeyCode == Enum.KeyCode.K then
				screen.Enabled = not screen.Enabled
			end
		end
	end)
	player:GetPropertyChangedSignal("CameraMode"):Connect(refresh)
	player:GetAttributeChangedSignal("MoonFleetVehicle"):Connect(refresh)
	player:GetAttributeChangedSignal("MoonGuideMode"):Connect(refresh)
	toolLevel.Changed:Connect(refresh)
	refresh()
	refreshRescue()
end

return Shortcuts
