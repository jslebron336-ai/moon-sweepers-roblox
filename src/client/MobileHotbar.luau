local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Layout = require(script.Parent.MobileActionLayout)
local ToolPreview = require(script.Parent.ToolPreview)
local Tools = require(script.Parent.HotbarTools)
local MobileHotbar = {}
local active = Color3.fromRGB(112, 245, 223)
local idle = Color3.fromRGB(54, 75, 103)

function MobileHotbar.mount(player, viewport, touch)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	local container = Instance.new("Frame")
	container.Name = "Tool Hotbar"
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -Layout.hotbarBottom)
	container.Size = UDim2.fromOffset(136, Layout.hotbarHeight)
	container.BackgroundTransparency = 1
	container.Parent = viewport
	if touch then
		local scale = Instance.new("UIScale", container)
		local function fit()
			local size = viewport.AbsoluteSize
			scale.Scale = if Layout.shortLandscape(size.X, size.Y) then Layout.shortHotbarScale else 1
		end
		viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
	end

	local buttons = {}
	local function refresh()
		for _, entry in buttons do
			local tool = Tools.find(player, entry.attribute)
			entry.button.Visible = tool ~= nil
			entry.showIcon(tool)
			if tool then
				entry.button.Name = tool.Name
				entry.border.Color = if tool.Parent == player.Character then active else idle
			end
		end
	end
	local function equip(attribute)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local tool = Tools.find(player, attribute)
		if humanoid and tool then
			if tool.Parent == character then
				humanoid:UnequipTools()
			else
				humanoid:EquipTool(tool)
			end
		end
	end
	for index, attribute in Tools.slots do
		local button = Instance.new("TextButton")
		button.Name = attribute
		button.Position = UDim2.fromOffset((index - 1) * 70, 0)
		button.Size = UDim2.fromOffset(66, Layout.hotbarHeight)
		button.BackgroundColor3 = Color3.fromRGB(20, 35, 53)
		button.BorderSizePixel = 0
		button.TextWrapped = true
		button.Text = tostring(index)
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.TextYAlignment = Enum.TextYAlignment.Top
		button.TextSize = 15
		button.Font = Enum.Font.SourceSansBold
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Visible = false
		button.Parent = container
		local corner = Instance.new("UICorner", button)
		corner.CornerRadius = UDim.new(0, 10)
		local border = Instance.new("UIStroke", button)
		border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		border.Thickness = 2
		local showIcon = ToolPreview.icon(button, UDim2.fromOffset(6, 4), UDim2.new(1, -12, 1, -8))
		table.insert(buttons, { button = button, border = border, attribute = attribute, showIcon = showIcon })
		button.Activated:Connect(function()
			equip(attribute)
		end)
	end
	local function showShortcuts(inputType)
		local controller = inputType.Name:match("^Gamepad") ~= nil
		for index, entry in buttons do
			entry.button.Text = if controller then (if index == 1 then "RB" else "") else tostring(index)
		end
	end
	UserInputService.LastInputTypeChanged:Connect(showShortcuts)
	showShortcuts(UserInputService:GetLastInputType())
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.ButtonR1 then
			local nextTool = Tools.cycle(player)
			if nextTool then equip(nextTool) end
		elseif not touch and input.KeyCode == Enum.KeyCode.One then
			equip("MoonSweeper")
		elseif not touch and input.KeyCode == Enum.KeyCode.Two then
			equip("MoonBuildHammer")
		end
	end)
	Tools.watch(player, refresh)
end

return MobileHotbar
