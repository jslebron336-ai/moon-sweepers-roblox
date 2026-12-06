local UserInputService = game:GetService("UserInputService")
local Dock = require(script.Parent.ActionDock)
local make = require(script.Parent.ButtonStyle).make
local Shortcuts = {}

function Shortcuts.mount(player, playerGui, shared, Rules, T, toggleCamera)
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
		Size = UDim2.fromOffset(440, 182), BackgroundColor3 = navy,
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
	local title = label(panel, "TextLabel", "", 16, 12, 310, 28)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = label(panel, "TextButton", "×", 390, 8, 36, 36)
	close.Modal = true
	local camera = label(panel, "TextButton", "", 30, 69, 380, 42)
	camera.BackgroundColor3 = cyan
	camera.BackgroundTransparency = 0
	camera.TextColor3 = navy
	make("UICorner", camera, { CornerRadius = UDim.new(0, 8) })
	make("UITextSizeConstraint", camera, { MaxTextSize = 22 })
	local rows = {}
	for column, index in { 2, 1, 3 } do
		local zone = Rules.Zones[index]
		local tile = make("Frame", panel, {
			Position = UDim2.fromOffset(16 + (column - 1) * 138, 58), Size = UDim2.fromOffset(132, 103),
			BackgroundColor3 = Color3.fromRGB(table.unpack(zone.accent)):Lerp(navy, 0.72),
		})
		make("UICorner", tile, { CornerRadius = UDim.new(0, 9) })
		local name = label(tile, "TextLabel", T(zone.name:upper()), 4, 9, 124, 23)
		make("UITextSizeConstraint", name, { MaxTextSize = 18 })
		rows[index] = { tile, label(tile, "TextLabel", "", 4, 37, 124, 22),
			label(tile, "TextLabel", T("CURRENT ZONE"), 4, 65, 124, 21) }
	end
	local progress = shared:WaitForChild("ZoneProgress")
	local function refresh()
		camera.Text = T("%s [V]", T(if player.CameraMode == Enum.CameraMode.LockFirstPerson then "Third person" else "First person"))
		for index, row in rows do
			local zone = Rules.Zones[index]
			local count = progress:FindFirstChild(tostring(index))
			row[2].Text = T("Tool Lv %d · %d/%d", zone.requiredTool, count and count.Value or 0, zone.rows * zone.columns)
			row[3].Visible = (player:GetAttribute("MoonZoneIndex") or 1) == index
		end
	end
	local opened
	local function open(kind)
		opened = if opened == kind then nil else kind
		title.Text = if opened then T(opened) else ""
		camera.Visible = opened == "Settings"
		for _, row in rows do
			row[1].Visible = opened == "Map"
		end
		screen.Enabled = opened ~= nil
		refresh()
	end
	close.Activated:Connect(function()
		if opened then open(opened) end
	end)
	camera.Activated:Connect(toggleCamera)
	Dock.add(playerGui, 0, "map", T("Map"), cyan, "M").Activated:Connect(function() open("Map") end)
	Dock.add(playerGui, 0, "settings", T("Settings"), Color3.fromRGB(255, 202, 123), "K").Activated:Connect(function() open("Settings") end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed then
			if input.KeyCode == Enum.KeyCode.M then
				open("Map")
			elseif input.KeyCode == Enum.KeyCode.K then
				open("Settings")
			end
		end
	end)
	for index in Rules.Zones do
		progress:WaitForChild(tostring(index)).Changed:Connect(refresh)
	end
	player:GetAttributeChangedSignal("MoonZoneIndex"):Connect(refresh)
	player:GetPropertyChangedSignal("CameraMode"):Connect(refresh)
end

return Shortcuts
