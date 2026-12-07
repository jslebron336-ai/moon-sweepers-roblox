local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Dock = require(script.Parent.ActionDock)
local make = require(script.Parent.ButtonStyle).make
local Shortcuts = {}

function Shortcuts.mount(player, playerGui, T, toggleCamera)
	local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
	local remote = shared:WaitForChild("GuidanceAction")
	local Guidance = require(shared:WaitForChild("ProgressionGuidance"))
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
		Size = UDim2.fromOffset(440, 210), BackgroundColor3 = navy,
	})
	make("UICorner", panel, { CornerRadius = UDim.new(0, 14) })
	make("UIStroke", panel, { Color = cyan, Transparency = 0.3 })
	local scale = make("UIScale", panel, {})
	local function fit()
		scale.Scale = math.clamp((shade.AbsoluteSize.X - 24) / 440, 0.5, 1)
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
end

return Shortcuts
