local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local sweep = shared:WaitForChild("Sweep")
local notify = shared:WaitForChild("Notify")
local totalTiles = shared:WaitForChild("TotalTiles")
local cleanedTiles = shared:WaitForChild("CleanedTiles")
local stats = player:WaitForChild("leaderstats", 30)
if not stats then
	warn("Moon Sweepers: HUD could not find leaderstats.")
	return
end
local inventory = player:WaitForChild("MoonInventory")
local dust = stats:WaitForChild("Dust", 30)
local credits = stats:WaitForChild("Credits", 30)
if not dust or not credits then
	warn("Moon Sweepers: HUD could not find Dust or Credits.")
	return
end
local toolLevel = inventory:WaitForChild("ToolLevel")
local packLevel = inventory:WaitForChild("PackLevel")

local ice = Color3.fromRGB(110, 243, 222)
local white = Color3.fromRGB(232, 242, 249)
local muted = Color3.fromRGB(171, 191, 214)
local amber = Color3.fromRGB(255, 200, 102)
local panel = Color3.fromRGB(18, 26, 43)
local well = Color3.fromRGB(43, 59, 80)
local touch = UserInputService.TouchEnabled

local function create(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function rounded(frame, radius)
	create("UICorner", frame, { CornerRadius = UDim.new(0, radius) })
end

local function textLabel(parent, x, y, height, text, size, color, font)
	return create("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.new(1, -2 * x, 0, height),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = font or Enum.Font.GothamMedium,
		TextSize = size,
		Text = text,
		TextColor3 = color,
	})
end

local function meter(parent, y, color)
	local track = create("Frame", parent, {
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.new(1, -28, 0, 5),
		BackgroundColor3 = well,
		BorderSizePixel = 0,
	})
	rounded(track, 4)
	local fill = create("Frame", track, {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	})
	rounded(fill, 4)
	return fill
end

local gui = create("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "Lunar Mission HUD",
	ResetOnSpawn = false,
})
local mission = create("Frame", gui, {
	Position = UDim2.fromOffset(16, 14),
	Size = UDim2.new(1, -32, 0, 176),
	BackgroundColor3 = panel,
	BackgroundTransparency = 0.08,
})
rounded(mission, 10)
create("UISizeConstraint", mission, { MaxSize = Vector2.new(290, 176) })
create("UIStroke", mission, { Color = well, Thickness = 1 })

textLabel(mission, 14, 8, 18, "LUNAR SURFACE DEPARTMENT  /  07", 11, ice)
textLabel(mission, 14, 25, 29, "MOON SWEEPERS", 21, white, Enum.Font.GothamBold)
local balance = textLabel(mission, 14, 55, 20, "", 13, white)
local bag = textLabel(mission, 14, 79, 16, "", 12, muted)
local bagFill = meter(mission, 100, amber)
local progress = textLabel(mission, 14, 111, 18, "", 12, muted)
local progressFill = meter(mission, 133, ice)
local shop = textLabel(mission, 14, 147, 19, "", 11, muted)

local instructions = create("TextLabel", gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = touch and UDim2.new(0.5, 0, 0, 199) or UDim2.new(0.5, 0, 1, -105),
	Size = UDim2.new(1, -32, 0, 40),
	BackgroundColor3 = panel,
	BackgroundTransparency = 0.12,
	TextColor3 = white,
	TextSize = 13,
	TextWrapped = true,
	Font = Enum.Font.GothamMedium,
})
rounded(instructions, 8)
create("UISizeConstraint", instructions, { MaxSize = Vector2.new(500, 40) })
create("UIPadding", instructions, {
	PaddingLeft = UDim.new(0, 12),
	PaddingRight = UDim.new(0, 12),
})

local action = create("TextButton", gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 246),
	Size = UDim2.fromOffset(146, 38),
	BackgroundColor3 = ice,
	TextColor3 = panel,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	Visible = touch,
})
rounded(action, 8)

local function render()
	local capacity = Rules.Packs[packLevel.Value].capacity
	local sweeper = Rules.Tools[toolLevel.Value]
	local toolNext = Rules.Tools[toolLevel.Value + 1]
	local packNext = Rules.Packs[packLevel.Value + 1]
	balance.Text = string.format("%s   /   %d CR", sweeper.name:upper(), credits.Value)
	bag.Text = string.format("DUST CARGO  %d / %d%s", dust.Value, capacity, dust.Value == capacity and "   •   FULL" or "")
	bagFill.Size = UDim2.fromScale(math.clamp(dust.Value / capacity, 0, 1), 1)
	local ratio = cleanedTiles.Value / math.max(1, totalTiles.Value)
	progress.Text = string.format("SECTOR CLEAN  %d%%   ·   %d / %d", math.floor(ratio * 100), cleanedTiles.Value, totalTiles.Value)
	progressFill.Size = UDim2.fromScale(ratio, 1)
	shop.Text = string.format("NEXT  /  TOOL %s   ·   PACK %s",
		toolNext and toolNext.cost .. " CR" or "MAX",
		packNext and packNext.cost .. " CR" or "MAX")
end

for _, value in { dust, credits, packLevel, toolLevel, cleanedTiles, totalTiles } do
	value.Changed:Connect(render)
end
render()

local equipped
local activeTool
local sequence = 0
local noticeId = 0
local bindings = {}
local characterConnections = {}

local function showHint()
	if noticeId == 0 then
		if dust.Value >= Rules.Packs[packLevel.Value].capacity then
			instructions.Text = "Cargo full. Return to the teal DEPOT and sell your dust."
		elseif touch then
			instructions.Text = "Walk onto the dust field, equip your tool, then hold SWEEP."
		else
			instructions.Text = "Walk onto the dust field, equip your tool, then hold left click or the gamepad trigger."
		end
		instructions.TextColor3 = white
	end
	action.Text = equipped and "HOLD TO SWEEP" or "EQUIP SWEEPER"
end

local function stop(tool)
	if activeTool == tool then
		activeTool = nil
		sequence += 1
	end
end

local function start(tool)
	if tool ~= equipped or tool == activeTool then
		return
	end
	activeTool = tool
	sequence += 1
	local attempt = sequence
	task.spawn(function()
		while activeTool == tool and sequence == attempt do
			sweep:FireServer()
			task.wait(Rules.SweepInterval + 0.03)
		end
	end)
end

local function bind(tool)
	if not tool:IsA("Tool") or not tool:GetAttribute("MoonSweeper") or bindings[tool] then
		return
	end
	bindings[tool] = {
		tool.Activated:Connect(function()
			start(tool)
		end),
		tool.Deactivated:Connect(function()
			stop(tool)
		end),
		tool.Destroying:Connect(function()
			stop(tool)
			for _, connection in bindings[tool] do
				connection:Disconnect()
			end
			bindings[tool] = nil
		end),
	}
end

local function watchCharacter(character)
	for _, connection in characterConnections do
		connection:Disconnect()
	end
	table.clear(characterConnections)
	stop(activeTool)
	equipped = nil
	local function added(child)
		bind(child)
		if bindings[child] then
			equipped = child
			showHint()
		end
	end
	table.insert(characterConnections, character.ChildAdded:Connect(added))
	table.insert(characterConnections, character.ChildRemoved:Connect(function(child)
		if child == equipped then
			stop(equipped)
			equipped = nil
			showHint()
		end
	end))
	for _, child in character:GetChildren() do
		added(child)
	end
	showHint()
end

player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	watchCharacter(player.Character)
end

local actionInput
action.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	if equipped then
		actionInput = input
		start(equipped)
	else
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local backpack = player:FindFirstChildOfClass("Backpack")
		if humanoid and backpack then
			for _, item in backpack:GetChildren() do
				if item:IsA("Tool") and item:GetAttribute("MoonSweeper") then
					humanoid:EquipTool(item)
					break
				end
			end
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == actionInput then
		actionInput = nil
		stop(activeTool)
	end
end)

local nextNotice = 0
notify.OnClientEvent:Connect(function(message)
	nextNotice += 1
	local current = nextNotice
	noticeId = current
	instructions.Text = message
	instructions.TextColor3 = ice
	task.delay(3, function()
		if noticeId == current then
			noticeId = 0
			showHint()
		end
	end)
end)

dust.Changed:Connect(showHint)
packLevel.Changed:Connect(showHint)
showHint()
