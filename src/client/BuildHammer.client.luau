local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Layout = require(script.Parent.MobileActionLayout)
local Style = require(script.Parent.ButtonStyle)
local FactoryControls = require(script.Parent.FactoryControls)
local Art = require(script.Parent.MenuArt)

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local action = shared:WaitForChild("BuildAction")
local feedback = shared:WaitForChild("BuildFeedback")
local Rules = require(shared:WaitForChild("Rules"))
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local inventory = player:WaitForChild("MoonInventory")
local toolLevel = inventory:WaitForChild("ToolLevel")

local pads = {}
local selection, rotation = 1, 0
local hammer, nearest
local mouse = player:GetMouse()
local ghost = Instance.new("Part")
while shared:GetAttribute("MoonFactoryEnabled") == nil do shared:GetAttributeChangedSignal("MoonFactoryEnabled"):Wait() end
local touch = UserInputService.TouchEnabled
local factory = if shared:GetAttribute("MoonFactoryEnabled") then require(script.Parent.FactoryView).mount(player, shared, T, touch, mouse) else nil
local grid = false
if factory then
	ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
		if who ~= player or not prompt:GetAttribute("MoonFactoryTerminal") then return end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not hammer and humanoid and backpack then
			for _, tool in backpack:GetChildren() do
				if tool:IsA("Tool") and tool:GetAttribute("MoonBuildHammer") then
					humanoid:EquipTool(tool)
					break
				end
			end
		end
		grid = true
		factory.enable(grid)
	end)
end
ghost.Name = "Machine preview"
ghost.Material = Enum.Material.ForceField
ghost.Anchored = true
ghost.CanCollide = false
ghost.CanTouch = false
ghost.CanQuery = false
ghost.CastShadow = false
ghost.Transparency = 0.45
local socketPreview = Style.make("BillboardGui", ghost, {
	Size = UDim2.fromOffset(50, 50), StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0), MaxDistance = Rules.BuildReach,
})
local socketIcon = Art.image(socketPreview, nil, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))

local function send(verb, pad, turns)
	action:FireServer(verb, pad:GetAttribute("PadId"), Rules.BuildOrder[selection], turns)
end

local function place(pad)
	if hammer and pad and not pad:GetAttribute("OwnerUserId") then
		send("Place", pad, rotation)
	end
end

local function watchPad(pad)
	local prompt = pad:WaitForChild("BuildPrompt", 5)
	if not prompt or not pad:IsDescendantOf(workspace) or pads[pad] then
		return
	end
	prompt.Enabled = false
	prompt.ObjectText = T("Build socket")
	pads[pad] = { prompt = prompt, connection = prompt.Triggered:Connect(function()
		place(pad)
	end) }
end

local function watchStorage(model)
	local housing = model:WaitForChild("Housing", 5)
	local prompt = housing and housing:WaitForChild("MachineCollectPrompt", 5)
	local config = Rules.Buildables[model:GetAttribute("BuildKind")]
	if not prompt or not config then
		return
	end
	prompt.Enabled = model:GetAttribute("OwnerUserId") == player.UserId
	prompt.ActionText = T("Collect dust")
	local function update()
		prompt.ObjectText = T("%s  %d/%d", T(config.name), model:GetAttribute("Dust") or 0, config.capacity)
	end
	model:GetAttributeChangedSignal("Dust"):Connect(update)
	update()
end

CollectionService:GetInstanceAddedSignal("MoonBuildPad"):Connect(watchPad)
CollectionService:GetInstanceRemovedSignal("MoonBuildPad"):Connect(function(pad)
	local entry = pads[pad]
	if entry then
		entry.connection:Disconnect()
		pads[pad] = nil
	end
end)
CollectionService:GetInstanceAddedSignal("MoonBuildStorage"):Connect(watchStorage)
for _, pad in CollectionService:GetTagged("MoonBuildPad") do
	task.spawn(watchPad, pad)
end
for _, model in CollectionService:GetTagged("MoonBuildStorage") do
	task.spawn(watchStorage, model)
end

local function refresh()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local kind = Rules.BuildOrder[selection]
	local config = Rules.Buildables[kind]
	local placeText = T("Place %s · %d CR", T(config.name), config.price)
	local distance = Rules.BuildReach
	nearest = nil
	for pad, entry in pads do
		local owner = pad:GetAttribute("OwnerUserId")
		local zone = Rules.Zones[pad:GetAttribute("Zone")]
		local gap = root and (root.Position - pad.Position).Magnitude or math.huge
		local eligible = not grid and hammer ~= nil and zone ~= nil and Rules.canEnterZone(toolLevel.Value, zone)
		entry.prompt.Enabled = eligible and owner == nil
		if entry.prompt.Enabled then
			entry.prompt.ActionText = placeText
		end
		if eligible and (not owner or owner == player.UserId) and gap < distance then
			nearest, distance = pad, gap
		end
	end
	if nearest and not nearest:GetAttribute("OwnerUserId") then
		socketIcon.Image = Art.content(Art.factory[kind])
		ghost.Size = if kind == "Sweeper" then Vector3.new(4.6, 1.2, 3.2) else Vector3.new(3, 2, 3)
		ghost.Color = if kind == "Sweeper" then Color3.fromRGB(247, 176, 82) else Color3.fromRGB(107, 230, 221)
		ghost.CFrame = CFrame.new(nearest.Position + Vector3.new(0, ghost.Size.Y / 2, 0)) * CFrame.Angles(0, rotation * math.pi / 2, 0)
		ghost.Parent = workspace
	else
		ghost.Parent = nil
	end
	if factory then factory.refresh() end
end

local controls = {
	{ "Switch", Enum.KeyCode.Q, function()
		if grid then factory.switch() return end
		selection = selection % #Rules.BuildOrder + 1
	end },
	{ "Rotate", Enum.KeyCode.R, function()
		if grid then factory.rotate() return end
		if nearest and nearest:GetAttribute("OwnerUserId") == player.UserId then
			send("Rotate", nearest, ((nearest:GetAttribute("Rotation") or 0) + 1) % 4)
		else
			rotation = (rotation + 1) % 4
		end
	end },
	{ "Remove", Enum.KeyCode.X, function()
		if grid then factory.remove() return end
		if nearest and nearest:GetAttribute("OwnerUserId") == player.UserId then
			send("Remove", nearest, 0)
		end
	end },
}

if factory then
	table.insert(controls, { "Grid", Enum.KeyCode.G, function()
		grid = not grid
		factory.enable(grid)
	end })
	table.insert(controls, { "Place", nil, function()
		if grid then factory.place() else place(nearest) end
	end })
end

local touchGui
if touch then
	local make = Style.make
	touchGui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "Lunar Build Controls", ResetOnSpawn = false, Enabled = false, DisplayOrder = 3,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local row = make("Frame", touchGui, { AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 })
	local function fit()
		local size = touchGui.AbsoluteSize
		local center, width = Layout.hammerRow(size.X)
		row.Position = UDim2.new(0, center, 1, -Layout.buildBottom(size.X, size.Y))
		row.Size = UDim2.fromOffset(width, Layout.hammerHeight)
	end
	touchGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	for index, control in controls do
		local title, _, run = table.unpack(control, 1, 3)
		local button = make("TextButton", row, {
			Position = UDim2.fromScale((index - 1) / #controls, 0), Size = UDim2.new(1 / #controls, -4, 1, 0),
			Text = "", BackgroundColor3 = Color3.fromRGB(255, 201, 115),
		})
		local face = Style.face(button, UDim.new(0, 8), false, true)
		local caption = make("TextLabel", face, {
			Size = UDim2.new(1, -4, 1, -5), Position = UDim2.fromOffset(2, 0),
			Text = T(title), TextColor3 = Style.ink, TextScaled = true,
			Font = Enum.Font.SourceSansBold, BackgroundTransparency = 1,
		})
		make("UITextSizeConstraint", caption, { MaxTextSize = 16 })
		button.Activated:Connect(function()
			run()
			refresh()
		end)
	end
end

local activation
local function equip(tool)
	if hammer == tool then
		return
	end
	hammer = tool
	if not tool and factory then
		grid = false
		factory.enable(false)
	end
	if touchGui then
		touchGui.Enabled = tool ~= nil
	end
	if activation then
		activation:Disconnect()
		activation = nil
	end
	for _, control in controls do
		local title, key, run = table.unpack(control, 1, 3)
		local id = "MoonBuild" .. title
		local gamepadKey = factory and FactoryControls.gamepad[title]
		if tool and (key or gamepadKey) then
			local keys = {}
			if key then table.insert(keys, key) end
			if gamepadKey then table.insert(keys, Enum.KeyCode[gamepadKey]) end
			ContextActionService:BindAction(id, function(_, input)
				if input == Enum.UserInputState.Begin then
					run()
					refresh()
				end
				return Enum.ContextActionResult.Sink
			end, false, table.unpack(keys))
		else
			ContextActionService:UnbindAction(id)
		end
	end
	if tool then
		activation = tool.Activated:Connect(function()
			if factory and FactoryControls.isGamepad(UserInputService:GetLastInputType().Name) then return end
			if grid then
				if not touch then factory.place() end
				return
			end
			local target = mouse.Target
			if target and pads[target] then
				place(target)
			end
		end)
	end
	refresh()
end

local function watchCharacter(character)
	local function added(child)
		if child:IsA("Tool") and child:GetAttribute("MoonBuildHammer") then
			equip(child)
		end
	end
	character.ChildAdded:Connect(added)
	character.ChildRemoved:Connect(function(child)
		if child == hammer then
			equip(nil)
		end
	end)
	for _, child in character:GetChildren() do
		added(child)
	end
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	watchCharacter(player.Character)
end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed >= 0.1 then
		elapsed = 0
		refresh()
	end
end)

local function showFeedback(message)
	StarterGui:SetCore("SendNotification", { Title = T("Build Hammer"), Text = message, Duration = 3 })
end
feedback.OnClientEvent:Connect(function(_, message) showFeedback(message) end)
if factory then
	shared:WaitForChild("FactoryFeedback").OnClientEvent:Connect(function(message, ...)
		showFeedback(T(message, ...))
	end)
end
