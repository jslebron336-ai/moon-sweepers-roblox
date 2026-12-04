local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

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
ghost.Name = "Machine preview"
ghost.Material = Enum.Material.ForceField
ghost.Anchored = true
ghost.CanCollide = false
ghost.CanTouch = false
ghost.CanQuery = false
ghost.CastShadow = false
ghost.Transparency = 0.45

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

local function watchCatcher(model)
	local housing = model:WaitForChild("Housing", 5)
	local prompt = housing and housing:WaitForChild("CatcherPrompt", 5)
	if not prompt then
		return
	end
	prompt.Enabled = model:GetAttribute("OwnerUserId") == player.UserId
	prompt.ActionText = T("Collect dust")
	local function update()
		prompt.ObjectText = T("%s  %d/%d", T("Capsule Catcher"), model:GetAttribute("Dust") or 0, Rules.Buildables.Catcher.capacity)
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
CollectionService:GetInstanceAddedSignal("MoonBuildCatcher"):Connect(watchCatcher)
for _, pad in CollectionService:GetTagged("MoonBuildPad") do
	task.spawn(watchPad, pad)
end
for _, model in CollectionService:GetTagged("MoonBuildCatcher") do
	task.spawn(watchCatcher, model)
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
		local eligible = hammer ~= nil and zone ~= nil and Rules.canEnterZone(toolLevel.Value, zone)
		entry.prompt.Enabled = eligible and owner == nil
		if entry.prompt.Enabled then
			entry.prompt.ActionText = placeText
		end
		if eligible and (not owner or owner == player.UserId) and gap < distance then
			nearest, distance = pad, gap
		end
	end
	if nearest and not nearest:GetAttribute("OwnerUserId") then
		ghost.Size = if kind == "Sweeper" then Vector3.new(4.6, 1.2, 3.2) else Vector3.new(3, 2, 3)
		ghost.Color = if kind == "Sweeper" then Color3.fromRGB(247, 176, 82) else Color3.fromRGB(107, 230, 221)
		ghost.CFrame = CFrame.new(nearest.Position + Vector3.new(0, ghost.Size.Y / 2, 0)) * CFrame.Angles(0, rotation * math.pi / 2, 0)
		ghost.Parent = workspace
	else
		ghost.Parent = nil
	end
end

local controls = {
	{ "Switch", Enum.KeyCode.Q, 0, function()
		selection = selection % #Rules.BuildOrder + 1
	end },
	{ "Rotate", Enum.KeyCode.R, 58, function()
		if nearest and nearest:GetAttribute("OwnerUserId") == player.UserId then
			send("Rotate", nearest, ((nearest:GetAttribute("Rotation") or 0) + 1) % 4)
		else
			rotation = (rotation + 1) % 4
		end
	end },
	{ "Remove", Enum.KeyCode.X, 116, function()
		if nearest and nearest:GetAttribute("OwnerUserId") == player.UserId then
			send("Remove", nearest, 0)
		end
	end },
}

local activation
local function equip(tool)
	if hammer == tool then
		return
	end
	hammer = tool
	if activation then
		activation:Disconnect()
		activation = nil
	end
	for _, control in controls do
		local title, key, offset, run = table.unpack(control)
		local id = "MoonBuild" .. title
		if tool then
			ContextActionService:BindAction(id, function(_, input)
				if input == Enum.UserInputState.Begin then
					run()
					refresh()
				end
				return Enum.ContextActionResult.Sink
			end, true, key)
			ContextActionService:SetTitle(id, T(title))
			ContextActionService:SetPosition(id, UDim2.new(1, -60 - offset, 1, -164))
		else
			ContextActionService:UnbindAction(id)
		end
	end
	if tool then
		activation = tool.Activated:Connect(function()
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

feedback.OnClientEvent:Connect(function(_, message)
	StarterGui:SetCore("SendNotification", { Title = T("Build Hammer"), Text = message, Duration = 3 })
end)
