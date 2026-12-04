local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HudOccluders = require(script.Parent.HudOccluders)
local Layout = require(script.Parent.MissionLayout)
local Navigation = require(script.Parent.Navigation)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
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
local fullWidth, fullHeight = Layout.waypointSize.X, Layout.waypointSize.Y
waypoint.Size = UDim2.fromOffset(fullWidth, fullHeight)
waypoint.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
waypoint.AlwaysOnTop = true
waypoint.Parent = marker
local caption = Instance.new("TextLabel")
caption.Size = UDim2.fromScale(1, 31 / fullHeight)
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
local arrowArea = Instance.new("Frame")
local fullArrowPosition, fullArrowSize = UDim2.fromScale(0.5, 32 / fullHeight), UDim2.fromScale(38 / fullWidth, 38 / fullHeight)
arrowArea.AnchorPoint = Vector2.new(0.5, 0)
arrowArea.Position, arrowArea.Size = fullArrowPosition, fullArrowSize
arrowArea.BackgroundTransparency = 1
arrowArea.Parent = waypoint
local arrow = Instance.new("ImageLabel")
arrow.Size = UDim2.fromScale(1, 30 / 38)
arrow.AnchorPoint = Vector2.new(0.5, 0)
arrow.Position = UDim2.fromScale(0.5, 0)
arrow.BackgroundTransparency = 1
arrow.Image = "rbxasset://textures/ui/MenuBar/arrow_up.png"
arrow.ImageColor3 = marker.Color
arrow.Rotation = 180
arrow.ScaleType = Enum.ScaleType.Fit
arrow.Parent = arrowArea
TweenService:Create(arrow, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
	Position = UDim2.fromScale(0.5, 8 / 38),
}):Play()

local origin, attachedRoot, attachedTarget
local obstacles = {}
RunService:BindToRenderStep("MoonWaypointHudAvoidance", Enum.RenderPriority.Camera.Value + 2, function()
	local camera = workspace.CurrentCamera
	local offset = Vector2.zero
	local width, height, showCaption = fullWidth, fullHeight, true
	if marker.Parent and camera then
		local projected, onScreen = camera:WorldToScreenPoint(marker.Position + waypoint.StudsOffsetWorldSpace)
		if onScreen and projected.Z > 0 then
			local safe = GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)
			HudOccluders.read(obstacles, playerGui)
			local x, y
			x, y, width, height, showCaption = Layout.waypointPlacement(projected.X, projected.Y,
				safe.Min.X, safe.Min.Y, safe.Max.X, safe.Max.Y, obstacles)
			offset = Vector2.new((x - projected.X) / width, (projected.Y - y) / height)
		end
	end
	local size = UDim2.fromOffset(width, height)
	if waypoint.Size ~= size then
		waypoint.Size = size
		local scale = width / fullWidth
		textSize.MinTextSize = math.max(6, math.round(9 * scale))
		textSize.MaxTextSize = math.round(21 * scale)
		inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 8 * scale), UDim.new(0, 8 * scale)
	end
	if caption.Visible ~= showCaption then
		caption.Visible = showCaption
		arrowArea.Position = if showCaption then fullArrowPosition else UDim2.fromScale(0.5, 0)
		arrowArea.Size = if showCaption then fullArrowSize else UDim2.fromScale(1, 1)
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
