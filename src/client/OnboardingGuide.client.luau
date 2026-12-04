local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local marker = Instance.new("Part")
marker.Name = "Onboarding waypoint"
marker.Size = Vector3.new(0.6, 0.6, 0.6)
marker.Shape = Enum.PartType.Ball
marker.Material = Enum.Material.Neon
marker.Color = Color3.fromRGB(93, 250, 221)
marker.Anchored = true
marker.CanCollide = false
marker.CanTouch = false
marker.CanQuery = false
marker.CastShadow = false
local destination = Instance.new("Attachment")
destination.Parent = marker
local waypoint = Instance.new("BillboardGui")
waypoint.Size = UDim2.fromOffset(34, 34)
waypoint.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0)
waypoint.AlwaysOnTop = true
waypoint.Parent = marker
local arrow = Instance.new("TextLabel")
arrow.Size = UDim2.fromScale(1, 1)
arrow.BackgroundTransparency = 1
arrow.Text = "▼"
arrow.Font = Enum.Font.GothamBold
arrow.TextColor3 = marker.Color
arrow.TextStrokeTransparency = 0.35
arrow.TextScaled = true
arrow.Parent = waypoint

local origin
local function update()
	local step = player:GetAttribute("MoonOnboarding")
	local target = not player:GetAttribute("MoonStationMarkerActive") and step and shared:GetAttribute("Guide" .. step)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if origin then
		origin:Destroy()
		origin = nil
	end
	if not target or not root then
		marker.Parent = nil
		return
	end
	marker.Position = target
	marker.Parent = workspace
	origin = Instance.new("Attachment")
	origin.Position = Vector3.new(0, -2, 0)
	origin.Parent = root
	local beam = Instance.new("Beam")
	beam.Attachment0 = origin
	beam.Attachment1 = destination
	beam.Width0 = 0.08
	beam.Width1 = 0.32
	beam.Color = ColorSequence.new(marker.Color)
	beam.Transparency = NumberSequence.new(0.3)
	beam.LightEmission = 1
	beam.FaceCamera = true
	beam.Parent = origin
end

local function onCharacter(character)
	character:WaitForChild("HumanoidRootPart", 10)
	if player.Character == character then
		update()
	end
end

player:GetAttributeChangedSignal("MoonOnboarding"):Connect(update)
player:GetAttributeChangedSignal("MoonStationMarkerActive"):Connect(update)
for _, step in { "Sweep", "Sell", "Upgrade" } do
	shared:GetAttributeChangedSignal("Guide" .. step):Connect(update)
end
player.CharacterAdded:Connect(onCharacter)
player.CharacterRemoving:Connect(function()
	marker.Parent = nil
end)
if player.Character then
	task.spawn(onCharacter, player.Character)
end
