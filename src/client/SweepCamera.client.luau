local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ActionDock = require(script.Parent.ActionDock)

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local config = require(shared:WaitForChild("CameraConfig"))
local Rules = require(shared:WaitForChild("Rules"))
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local preference = shared:WaitForChild("CameraPreference")
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "SweepCamera"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = playerGui

local toggle, caption = ActionDock.add(playerGui, 3, "camera", T("Third person"), Color3.fromRGB(255, 202, 123))

local crosshair = Instance.new("TextLabel")
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Position = UDim2.fromScale(0.5, 0.5)
crosshair.Size = UDim2.fromOffset(22, 22)
crosshair.Text = "+"
crosshair.TextSize = 21
crosshair.TextColor3 = Color3.new(1, 1, 1)
crosshair.TextStrokeTransparency = 0.35
crosshair.BackgroundTransparency = 1
crosshair.Parent = gui

local visuals = Instance.new("Folder")
visuals.Name = "Local sweep camera"
visuals.Parent = workspace
local ring = Instance.new("Model")
local radius, segments = 1.55, 14
for i = 1, segments do
	local angle = i * math.pi * 2 / segments
	local part = Instance.new("Part")
	part.Size = Vector3.new(2 * radius * math.sin(math.pi / segments), 0.045, 0.045)
	part.CFrame = CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius) * CFrame.Angles(0, -angle + math.pi / 2, 0)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(102, 241, 218)
	part.Parent = ring
end
ring.WorldPivot = CFrame.identity

local mode
local changedLocally = false
local initialMin = player.CameraMinZoomDistance
local function setMode(value)
	mode = value
	local first = mode == "FirstPerson"
	player.CameraMinZoomDistance = if first then initialMin else math.clamp(4, initialMin, player.CameraMaxZoomDistance)
	player.CameraMode = if first then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	local label = T(if first then "Third person" else "First person")
	caption.Text = if UserInputService.TouchEnabled then label else T("%s [V]", label)
end

local function choose(value)
	changedLocally = true
	setMode(value)
	if player:GetAttribute("MoonCameraPreference") then
		preference:FireServer(value)
	end
end

setMode(player:GetAttribute("MoonCameraPreference") or config.DefaultMode)
player:GetAttributeChangedSignal("MoonCameraPreference"):Connect(function()
	if changedLocally then
		if player:GetAttribute("MoonCameraPreference") ~= mode then
			preference:FireServer(mode)
		end
	else
		setMode(player:GetAttribute("MoonCameraPreference") or config.DefaultMode)
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.V then
		choose(if mode == "FirstPerson" then "ThirdPerson" else "FirstPerson")
	end
end)
toggle.Activated:Connect(function()
	choose(if mode == "FirstPerson" then "ThirdPerson" else "FirstPerson")
end)
UserInputService.InputChanged:Connect(function(input, processed)
	if not processed and mode == "FirstPerson" and input.UserInputType == Enum.UserInputType.MouseWheel and input.Position.Z < 0 then
		choose("ThirdPerson")
	end
end)
UserInputService.TouchPinch:Connect(function(_, scale, _, state, processed)
	if not processed and mode == "FirstPerson" and state == Enum.UserInputState.Change and scale < 0.85 then
		choose("ThirdPerson")
	end
end)

local connectedTool, viewmodel
local sourceParts = {}
local function setTool(tool)
	if connectedTool == tool then
		return
	end
	if viewmodel then
		viewmodel:Destroy()
		viewmodel = nil
	end
	for source, transparency in sourceParts do
		source.LocalTransparencyModifier = transparency
	end
	table.clear(sourceParts)
	connectedTool = tool
	local handle = tool and tool:FindFirstChild("Handle")
	if not handle then
		return
	end
	viewmodel = Instance.new("Model")
	for _, source in tool:GetChildren() do
		if source:IsA("BasePart") then
			sourceParts[source] = source.LocalTransparencyModifier
			local part = source:Clone()
			part:ClearAllChildren()
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.CastShadow = false
			part.LocalTransparencyModifier = 0
			part.CFrame = handle.CFrame:ToObjectSpace(source.CFrame)
			part.Parent = viewmodel
		end
	end
	viewmodel.WorldPivot = CFrame.identity
	viewmodel:ScaleTo(if tool:GetAttribute("MoonBuildHammer") then 0.34 else 0.47)
	local edge = Instance.new("Highlight")
	edge.Adornee = viewmodel
	edge.DepthMode = Enum.HighlightDepthMode.Occluded
	edge.FillTransparency = 1
	edge.OutlineColor = Color3.fromRGB(255, 199, 106)
	edge.OutlineTransparency = 0.34
	edge.Parent = viewmodel
	viewmodel.Parent = visuals
end

local worldCast = RaycastParams.new()
worldCast.RespectCanCollide = true
worldCast.IgnoreWater = true
local obstructionQuery = OverlapParams.new()
obstructionQuery.FilterType = Enum.RaycastFilterType.Include
local function updateObstructions()
	obstructionQuery.FilterDescendantsInstances = CollectionService:GetTagged("MoonCameraObstruction")
end
CollectionService:GetInstanceAddedSignal("MoonCameraObstruction"):Connect(updateObstructions)
CollectionService:GetInstanceRemovedSignal("MoonCameraObstruction"):Connect(updateObstructions)
updateObstructions()
local faded = {}
local castCharacter
local function protectCamera(camera, character, root)
	local nearby = {}
	if mode == "FirstPerson" and camera and root and camera.CameraType == Enum.CameraType.Custom then
		if character ~= castCharacter then
			castCharacter = character
			worldCast.FilterDescendantsInstances = { character }
		end
		local frame = camera.CFrame
		local viewport = camera.ViewportSize
		local nearDepth = math.abs(camera.NearPlaneZ)
		local halfHeight = nearDepth * math.tan(math.rad(camera.FieldOfView * 0.5))
		local aspect = viewport.X / math.max(1, viewport.Y)
		local radius = math.clamp(halfHeight * math.sqrt(1 + aspect * aspect) + 0.05, 0.16, 0.65)
		local nearCenter = frame.Position + frame.LookVector * nearDepth
		local offset = nearCenter - root.Position
		local hit = if offset.Magnitude > 0.001 then workspace:Spherecast(root.Position, radius, offset, worldCast) else nil
		if hit then
			local safeCenter = root.Position + offset.Unit * math.max(0, hit.Distance - 0.02)
			camera.CFrame += safeCenter - nearCenter
			nearCenter = safeCenter
		end
		for _, part in workspace:GetPartBoundsInRadius(nearCenter, radius + nearDepth, obstructionQuery) do
			nearby[part] = true
			if faded[part] == nil then
				faded[part] = part.LocalTransparencyModifier
				part.LocalTransparencyModifier = 1
			end
		end
	end
	for part, previous in faded do
		if not nearby[part] then
			part.LocalTransparencyModifier = previous
			faded[part] = nil
		end
	end
end

RunService:BindToRenderStep("MoonSweepCamera", Enum.RenderPriority.Camera.Value + 1, function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local tool = character and character:FindFirstChildOfClass("Tool")
	local camera = workspace.CurrentCamera
	protectCamera(camera, character, root)
	local sweeping = mode == "FirstPerson" and camera and root and tool and tool:GetAttribute("MoonSweeper")
	local holdingHammer = mode == "FirstPerson" and camera and root and tool and tool:GetAttribute("MoonBuildHammer")
	crosshair.Visible = sweeping == true
	setTool(if sweeping or holdingHammer then tool else nil)
	if sweeping or holdingHammer then
		for source in sourceParts do
			source.LocalTransparencyModifier = 1
		end
		if viewmodel then
			local pose = if holdingHammer then CFrame.new(0.59, -0.50, -1.14) * CFrame.Angles(math.rad(14), math.rad(-17), math.rad(-18))
				else CFrame.new(0.47, -0.39, -1.14) * CFrame.Angles(math.rad(-12), math.rad(-17), math.rad(10))
			viewmodel:PivotTo(camera.CFrame * pose)
		end
	end
	local aim
	if sweeping then
		local pos, direction = camera.CFrame.Position, camera.CFrame.LookVector
		local reach = tool:GetAttribute("MoonSweepReach") or 9
		local surfaceY = Rules.PlayableGroundY + 0.06
		local point = pos + direction * (if direction.Y < -0.03 then math.max(0, (surfaceY - pos.Y) / direction.Y) else reach)
		local x, z = config.clampAim(point.X - root.Position.X, point.Z - root.Position.Z, reach)
		if x and z then
			aim = Vector2.new(root.Position.X + x, root.Position.Z + z)
			ring:PivotTo(CFrame.new(aim.X, surfaceY + 0.06, aim.Y))
			ring.Parent = visuals
		end
	end
	if not aim then
		ring.Parent = nil
	end
	player:SetAttribute("MoonLocalSweepAim", aim)
end)
