local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local ToolPreview = require(script.Parent.ToolPreview)
local MobileHotbar = {}
local active = Color3.fromRGB(112, 245, 223)
local idle = Color3.fromRGB(54, 75, 103)

function MobileHotbar.mount(player, viewport, touch)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	local container = Instance.new("Frame")
	container.Name = "Tool Hotbar"
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -8)
	container.Size = UDim2.fromOffset(136, 58)
	container.BackgroundTransparency = 1
	container.Parent = viewport

	local backpack = player:WaitForChild("Backpack")
	local connections = {}
	local buttons = {}
	local function findTool(attribute)
		local character = player.Character
		for _, parent in { character or backpack, backpack } do
			for _, item in parent:GetChildren() do
				if item:IsA("Tool") and item:GetAttribute(attribute) then
					return item
				end
			end
		end
		return nil
	end
	local function refresh()
		for _, entry in buttons do
			local tool = findTool(entry.attribute)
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
		local tool = findTool(attribute)
		if humanoid and tool then
			if tool.Parent == character then
				humanoid:UnequipTools()
			else
				humanoid:EquipTool(tool)
			end
		end
	end
	for index, attribute in { "MoonSweeper", "MoonBuildHammer" } do
		local button = Instance.new("TextButton")
		button.Name = attribute
		button.Position = UDim2.fromOffset((index - 1) * 70, 0)
		button.Size = UDim2.fromOffset(66, 58)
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
	if not touch then
		UserInputService.InputBegan:Connect(function(input, processed)
			if not processed then
				if input.KeyCode == Enum.KeyCode.One then
					equip("MoonSweeper")
				elseif input.KeyCode == Enum.KeyCode.Two then
					equip("MoonBuildHammer")
				end
			end
		end)
	end
	local function watch(character)
		for _, connection in connections do
			connection:Disconnect()
		end
		connections = {
			character.ChildAdded:Connect(refresh),
			character.ChildRemoved:Connect(refresh),
		}
		refresh()
	end
	backpack.ChildAdded:Connect(refresh)
	backpack.ChildRemoved:Connect(refresh)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
	refresh()
end

return MobileHotbar
