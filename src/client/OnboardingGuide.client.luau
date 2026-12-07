local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Navigation = require(script.Parent.Navigation)

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Guidance = require(shared:WaitForChild("ProgressionGuidance"))
local toolLevel = player:WaitForChild("MoonInventory"):WaitForChild("ToolLevel")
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
waypoint.Size = UDim2.fromOffset(124, 65)
waypoint.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
waypoint.AlwaysOnTop = true
waypoint.Parent = marker
local caption = Instance.new("TextLabel")
caption.Size = UDim2.fromOffset(124, 27)
caption.BackgroundColor3 = Color3.fromRGB(19, 34, 53)
caption.TextColor3 = Color3.fromRGB(233, 251, 255)
caption.Font = Enum.Font.SourceSansBold
caption.TextSize = 15
caption.Parent = waypoint
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 7)
round.Parent = caption
local arrow = Instance.new("TextLabel")
arrow.Size = UDim2.new(1, 0, 0, 25)
arrow.Position = UDim2.fromOffset(0, 28)
arrow.BackgroundTransparency = 1
arrow.Text = "▼"
arrow.Font = Enum.Font.GothamBold
arrow.TextColor3 = marker.Color
arrow.TextStrokeTransparency = 0.35
arrow.TextScaled = true
arrow.Parent = waypoint
TweenService:Create(arrow, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
	Position = UDim2.fromOffset(0, 37),
}):Play()

local origin, attachedRoot, attachedTarget, attachedLine
local function update()
	local full = player:GetAttribute("MoonCargoFull")
	local step, target, zoneGuide = Navigation.waypoint(player, Navigation.objective(player, toolLevel.Value), full)
	local line = Guidance.showLine(player:GetAttribute("MoonGuideMode"), toolLevel.Value, zoneGuide == true)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if target and root then
		caption.Text = T("%s · %d m", T(Navigation.labels[step]), Navigation.distance(root.Position, target))
	end
	if root == attachedRoot and target == attachedTarget and line == attachedLine then
		return
	end
	attachedRoot, attachedTarget, attachedLine = root, target, line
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
	if not line then return end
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

update()
while task.wait(0.2) do
	update()
end
