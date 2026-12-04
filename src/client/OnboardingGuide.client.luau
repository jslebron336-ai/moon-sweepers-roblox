local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Rules = require(shared:WaitForChild("Rules"))
local Stations = require(shared:WaitForChild("StationPresentation"))
local dust = player:WaitForChild("leaderstats"):WaitForChild("Dust")
local packLevel = player:WaitForChild("MoonInventory"):WaitForChild("PackLevel")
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
waypoint.Size = UDim2.fromOffset(112, 56)
waypoint.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0)
waypoint.AlwaysOnTop = true
waypoint.MaxDistance = 192
waypoint.Parent = marker
local caption = Instance.new("TextLabel")
caption.Position = UDim2.fromOffset(3, 0)
caption.Size = UDim2.new(1, -6, 0, 30)
caption.BackgroundColor3 = Color3.fromRGB(38, 35, 32)
caption.TextColor3 = Color3.fromRGB(250, 245, 233)
caption.TextSize = 12
caption.Font = Enum.Font.GothamBold
caption.TextWrapped = true
caption.Parent = waypoint
local corners = Instance.new("UICorner")
corners.CornerRadius = UDim.new(0, 5)
corners.Parent = caption
local arrow = Instance.new("TextLabel")
arrow.Position = UDim2.fromOffset(0, 30)
arrow.Size = UDim2.new(1, 0, 0, 24)
arrow.BackgroundTransparency = 1
arrow.Text = "▼"
arrow.Font = Enum.Font.GothamBold
arrow.TextColor3 = Color3.fromRGB(255, 176, 100)
arrow.TextStrokeTransparency = 0.35
arrow.TextScaled = true
arrow.Parent = waypoint

local origin, root, stationName
local lastDistance, lastTarget
local function update()
	local full = dust.Value >= Rules.Packs[packLevel.Value].capacity
	local objective = player:GetAttribute("ObjectiveTarget")
	local id = Stations.objectiveId(objective, full, player:GetAttribute("MoonZoneIndex") or 1)
	local target, name = Stations.waypointFor(id, T)
	if name and id == "depot" then
		name = T("DUST INTAKE")
	end
	if not id and objective == nil and player:GetAttribute("MoonOnboarding") == "Sweep" then
		target = shared:GetAttribute("GuideSweep")
	end
	local character = player.Character
	local nextRoot = character and character:FindFirstChild("HumanoidRootPart")
	if nextRoot == root and target == lastTarget and name == stationName then
		return
	end
	root, lastTarget, stationName = nextRoot, target, name
	lastDistance = nil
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
	caption.Visible = name ~= nil
	arrow.Position = UDim2.fromOffset(0, if name then 30 else 16)
	arrow.TextColor3 = if name then Color3.fromRGB(255, 176, 100) else marker.Color
	if name then
		caption.Text = name .. "\n" .. T("%d studs", math.round((root.Position - target).Magnitude))
		return
	end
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

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	if not root or not marker.Parent or not stationName then
		return
	end
	elapsed += dt
	if elapsed < 0.15 then
		return
	end
	elapsed = 0
	local distance = math.round((root.Position - marker.Position).Magnitude)
	if distance ~= lastDistance then
		lastDistance = distance
		caption.Text = stationName .. "\n" .. T("%d studs", distance)
	end
end)

local function onCharacter(character)
	character:WaitForChild("HumanoidRootPart", 10)
	if player.Character == character then
		update()
	end
end

player:GetAttributeChangedSignal("MoonOnboarding"):Connect(update)
player:GetAttributeChangedSignal("ObjectiveTarget"):Connect(update)
player:GetAttributeChangedSignal("MoonZoneIndex"):Connect(update)
dust:GetPropertyChangedSignal("Value"):Connect(update)
packLevel:GetPropertyChangedSignal("Value"):Connect(update)
shared:GetAttributeChangedSignal("GuideSweep"):Connect(update)
for id in Stations.byId do
	shared:GetAttributeChangedSignal(Stations.waypointPrefix .. id):Connect(update)
end
player.CharacterAdded:Connect(onCharacter)
player.CharacterRemoving:Connect(function()
	marker.Parent = nil
	root = nil
end)
if player.Character then
	task.spawn(onCharacter, player.Character)
end
