local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("Rules"))
local HudLocale = require(script.Parent.HudLocale)
local HudOccluders = require(script.Parent.HudOccluders)
local HudTextFit = require(script.Parent.HudTextFit)
local ToolPortrait = require(script.Parent.ToolPortrait)
local MobileHotbar = {}
local active = Color3.fromRGB(255, 206, 91)
local idle = Color3.fromRGB(54, 75, 103)

function MobileHotbar.mount(player, viewport, touch, toolLevel)
	local T = HudLocale.translate
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	local container = Instance.new("Frame")
	container.Name = if touch then "Mobile Hotbar" else "Desktop Hotbar"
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
			entry.portrait(tool)
			if tool then
				local name = if entry.attribute == "MoonSweeper" then Rules.Tools[toolLevel.Value].name else "Build Hammer"
				HudTextFit.apply(entry.caption, T(name), 60, 18, 12)
				entry.border.Color = if tool.Parent == player.Character then active else idle
			end
		end
	end
	local function toggle(attribute)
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
		button.AutoLocalize = false
		button:SetAttribute("Localized", true)
		button.Text = ""
		button.Visible = false
		button.Parent = container
		HudOccluders.add(button)
		local corner = Instance.new("UICorner", button)
		corner.CornerRadius = UDim.new(0, 10)
		local border = Instance.new("UIStroke", button)
		border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		border.Thickness = 2
		local portrait = ToolPortrait.mount(button, UDim2.fromOffset(16, 2), UDim2.fromOffset(37, 37))
		local function label(x, y, width, height, value, size)
			local caption = Instance.new("TextLabel")
			caption.Position, caption.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
			caption.BackgroundTransparency = 1
			caption.AutoLocalize = false
			caption:SetAttribute("Localized", true)
			caption.Text, caption.TextSize = value, size
			caption.Font = Enum.Font.SourceSansBold
			caption.TextColor3 = Color3.new(1, 1, 1)
			caption.Parent = button
			return caption
		end
		label(3, 2, 12, 14, tostring(index), 12).TextColor3 = active
		local caption = label(3, 38, 60, 18, "", 12)
		table.insert(buttons, { button = button, border = border, attribute = attribute, caption = caption, portrait = portrait })
		button.Activated:Connect(function()
			toggle(attribute)
		end)
	end
	if not touch then
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed or UserInputService:GetFocusedTextBox() then
				return
			end
			local index = if input.KeyCode == Enum.KeyCode.One then 1 elseif input.KeyCode == Enum.KeyCode.Two then 2 else nil
			if index then
				toggle(buttons[index].attribute)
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
	toolLevel.Changed:Connect(refresh)
	HudLocale.changed:Connect(refresh)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
	refresh()
end

return MobileHotbar
