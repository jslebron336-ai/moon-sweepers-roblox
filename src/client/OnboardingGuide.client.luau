local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Navigation = require(script.Parent.Navigation)

local player = Players.LocalPlayer
local T = require(script.Parent.HudLocale).translate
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
waypoint.Size = UDim2.fromOffset(166, 72)
waypoint.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
waypoint.AlwaysOnTop = true
waypoint.Parent = marker
local caption = Instance.new("TextLabel")
caption.Size = UDim2.fromOffset(166, 31)
caption.AutoLocalize = false
caption:SetAttribute("Localized", true)
caption.BackgroundColor3 = Color3.fromRGB(19, 34, 53)
caption.TextColor3 = Color3.fromRGB(233, 251, 255)
caption.Font = Enum.Font.SourceSansBold
caption.TextScaled = true
caption.Parent = waypoint
local textSize = Instance.new("UITextSizeConstraint", caption)
textSize.MinTextSize, textSize.MaxTextSize = 9, 21
local inset = Instance.new("UIPadding", caption)
inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
local stroke = Instance.new("UIStroke", caption)
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Thickness = 1.5
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 7)
round.Parent = caption
local arrow = Instance.new("TextLabel")
arrow.Size = UDim2.new(1, 0, 0, 30)
arrow.Position = UDim2.fromOffset(0, 32)
arrow.BackgroundTransparency = 1
arrow.Text = "▼"
arrow.Font = Enum.Font.GothamBold
arrow.TextColor3 = marker.Color
arrow.TextStrokeTransparency = 0.35
arrow.TextScaled = true
arrow.Parent = waypoint
TweenService:Create(arrow, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
	Position = UDim2.fromOffset(0, 40),
}):Play()

local origin, attachedRoot, attachedTarget
local function update()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local step, target = Navigation.target(player, root and root.Position)
	if target and root then
		local label = if step == "Sell" then "Sell lunar dust" else Navigation.labels[step]
		caption.Text = T("%s · %d m", T(label), Navigation.distance(root.Position, target))
		local accent = if step == "Sell" then Color3.fromRGB(255, 209, 54) else marker.Color
		arrow.TextColor3, stroke.Color = accent, accent
	end
	if root == attachedRoot and target == attachedTarget then
		return
	end
	attachedRoot, attachedTarget = root, target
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

update()
while task.wait(0.2) do
	update()
end
