local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HudOccluders = require(script.Parent.HudOccluders)
local Layout = require(script.Parent.MissionLayout)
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
local labelWidth, labelHeight = 166, 72
waypoint.Size = UDim2.fromOffset(labelWidth, labelHeight)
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
local arrow = Instance.new("ImageLabel")
arrow.Size = UDim2.fromOffset(38, 30)
arrow.AnchorPoint = Vector2.new(0.5, 0)
arrow.Position = UDim2.new(0.5, 0, 0, 32)
arrow.BackgroundTransparency = 1
arrow.Image = "rbxasset://textures/ui/MenuBar/arrow_up.png"
arrow.ImageColor3 = marker.Color
arrow.Rotation = 180
arrow.ScaleType = Enum.ScaleType.Fit
arrow.Parent = waypoint
TweenService:Create(arrow, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
	Position = UDim2.new(0.5, 0, 0, 40),
}):Play()

local origin, attachedRoot, attachedTarget
local obstacles = {}
RunService:BindToRenderStep("MoonWaypointHudAvoidance", Enum.RenderPriority.Camera.Value + 2, function()
	local camera = workspace.CurrentCamera
	local offset = Vector2.zero
	if marker.Parent and camera then
		local projected, onScreen = camera:WorldToScreenPoint(marker.Position + waypoint.StudsOffsetWorldSpace)
		if onScreen and projected.Z > 0 then
			local safe = GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)
			HudOccluders.read(obstacles)
			local x, y = Layout.waypointCenter(projected.X, projected.Y, labelWidth, labelHeight,
				safe.Min.X, safe.Min.Y, safe.Max.X, safe.Max.Y, obstacles)
			offset = Vector2.new((x - projected.X) / labelWidth, (projected.Y - y) / labelHeight)
		end
	end
	if waypoint.SizeOffset ~= offset then
		waypoint.SizeOffset = offset
	end
end)

local function update()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local step, target = Navigation.target(player, root and root.Position)
	if target and root then
		local label = if step == "Sell" then "Sell lunar dust" else Navigation.labels[step]
		caption.Text = T("%s · %d m", T(label), Navigation.distance(root.Position, target))
		local accent = if step == "Sell" then Color3.fromRGB(255, 209, 54) else marker.Color
		arrow.ImageColor3, stroke.Color = accent, accent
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
