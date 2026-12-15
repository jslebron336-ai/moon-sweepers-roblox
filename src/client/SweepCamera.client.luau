local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ActionDock = require(script.Parent.ActionDock)
local ToolPreview = require(script.Parent.ToolPreview)

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local config = require(shared:WaitForChild("CameraConfig"))
local Rules = require(shared:WaitForChild("Rules"))
local Meta = require(shared:WaitForChild("LunarMeta"))
local UpgradeTree = require(shared:WaitForChild("UpgradeTree"))
local Fleet = require(shared:WaitForChild("Fleet"))
local SweepPattern = require(shared:WaitForChild("SweepPattern"))
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local preference = shared:WaitForChild("CameraPreference")
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "SweepCamera"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = playerGui

local toggle = if UserInputService.TouchEnabled
	then ActionDock.add(playerGui, 3, "camera", T("Third person"), Color3.fromRGB(255, 202, 123)) else nil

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
local edges = {}
for i = 1, 4 do
	local part = Instance.new("Part")
	part.Name = "Sweep width"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(57, 231, 255)
	edges[i] = part
end

local function showSweepWidth(root, tool, aim, spec)
	local position = root and root.Position
	local zone = Rules.Zones[player:GetAttribute("MoonZoneIndex") or 1]
	local halfTile = Rules.TileSize / 2
	local visible = spec and zone and Rules.canEnterZone(tool:GetAttribute("MoonToolLevel") or 1, zone)
		and math.abs(position.Y) <= 9
	if visible then
		local forward = root.CFrame.LookVector
		local dx, dz = SweepPattern.target(spec.pattern, spec.reach, forward.X, forward.Z,
			aim and aim.X - position.X, aim and aim.Y - position.Z, config.clampAim)
		local y = Rules.PlayableGroundY + 0.1
		local direction = Vector3.new(dx, 0, dz)
		direction = if direction.Magnitude > 0 then direction.Unit else Vector3.zAxis
		local width, depth, offset = SweepPattern.previewBox(spec.pattern, spec.reach, spec.spread, spec.tiles, Rules.TileSize)
		width *= Meta.factor(UpgradeTree.bonus("width", player:GetAttribute("MoonRunUpgrade_width")))
		local origin = Vector3.new(position.X, y, position.Z)
		local center = origin + (if offset then direction * offset else Vector3.new(dx, 0, dz))
		visible = math.abs(center.X - zone.centerX) <= zone.columns * halfTile
			and center.Z >= zone.firstRowZ - halfTile and center.Z <= zone.firstRowZ + zone.rows * Rules.TileSize - halfTile
		if visible then
			local box = CFrame.lookAt(center, center + direction)
			for i, edge in edges do
				local side = if i % 2 == 1 then -1 else 1
				if i <= 2 then
					edge.Size = Vector3.new(width, 0.06, 0.08)
					edge.CFrame = box * CFrame.new(0, 0, side * depth / 2)
				else
					edge.Size = Vector3.new(0.08, 0.06, depth)
					edge.CFrame = box * CFrame.new(side * width / 2, 0, 0)
				end
			end
		end
	end
	for _, edge in edges do
		edge.Parent = if visible then visuals else nil
	end
end

local mode
local changedLocally = false
local initialMin = player.CameraMinZoomDistance
local function isDriving()
	return player:GetAttribute("MoonFleetVehicle") ~= nil
end

local function setMode(value)
	mode = value
	local driving = isDriving()
	local first = config.isFirstPerson(mode, driving)
	player.CameraMinZoomDistance = if first then initialMin else math.clamp(if driving then Fleet.Balance.cameraDistance else 4, initialMin, player.CameraMaxZoomDistance)
	player.CameraMode = if first then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	local label = T(if first then "Third person" else "First person")
	if toggle then
		toggle.Visible = not driving
		toggle.Name = label
		toggle.BackgroundColor3 = if first then Color3.fromRGB(255, 202, 123) else Color3.fromRGB(112, 245, 223)
	end
end

local function choose(value)
	changedLocally = true
	setMode(value)
	if player:GetAttribute("MoonCameraPreference") then
		preference:FireServer(value)
	end
end

setMode(player:GetAttribute("MoonCameraPreference") or config.DefaultMode)
player:GetAttributeChangedSignal("MoonFleetVehicle"):Connect(function() setMode(mode) end)
player:GetAttributeChangedSignal("MoonCameraPreference"):Connect(function()
	if changedLocally then
		if player:GetAttribute("MoonCameraPreference") ~= mode then
			preference:FireServer(mode)
		end
	else
		setMode(player:GetAttribute("MoonCameraPreference") or config.DefaultMode)
	end
end)
local function toggleCamera()
	local nextMode = config.toggleMode(mode, isDriving())
	if nextMode then choose(nextMode) end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.V then
		toggleCamera()
	end
end)
task.spawn(require(script.Parent.MoonMap).mount, player, playerGui, shared, Rules, T)
if toggle then
	toggle.Activated:Connect(toggleCamera)
end
task.spawn(require(script.Parent.DesktopShortcuts).mount, player, playerGui, T, toggleCamera)
UserInputService.InputChanged:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseWheel and input.Position.Z < 0
		and config.isFirstPerson(mode, isDriving()) then
		choose("ThirdPerson")
	end
end)
UserInputService.TouchPinch:Connect(function(_, scale, _, state, processed)
	if not processed and state == Enum.UserInputState.Change and scale < 0.85
		and config.isFirstPerson(mode, isDriving()) then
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
	viewmodel = ToolPreview.model(tool, sourceParts)
	if not viewmodel then return end
	viewmodel:ScaleTo(0.48)
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(255, 207, 137)
	outline.OutlineTransparency = 0.4
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.Parent = viewmodel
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
	if camera and root and camera.CameraType == Enum.CameraType.Custom and config.isFirstPerson(mode, isDriving()) then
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
	local driving = isDriving()
	local firstPerson = config.isFirstPerson(mode, driving) and camera and root and tool
	local sweeping = firstPerson and tool:GetAttribute("MoonSweeper")
	crosshair.Visible = sweeping == true
	setTool(if firstPerson and (sweeping or tool:GetAttribute("MoonBuildHammer")) then tool else nil)
	local aim
	local base = tool and Rules.Tools[tool:GetAttribute("MoonToolLevel") or 0]
	local spec = base and Meta.tool(base, player:GetAttribute("MoonMetaEffect_reach"), player:GetAttribute("MoonMetaEffect_tiles"))
	if viewmodel then
		for source in sourceParts do
			source.LocalTransparencyModifier = 1
		end
		local now = os.clock()
		local swing = if player:GetAttribute("MoonLocalSweeping") then math.sin(now * 13) else 0
		local bob = math.sin(now * 3.8) * 0.026
		local viewport, depth = camera.ViewportSize, 1.35
		local inset = config.toolInset(viewport.X, viewport.Y, camera.FieldOfView, depth, UserInputService.TouchEnabled, swing)
		viewmodel:PivotTo(camera.CFrame * CFrame.new(inset, -0.56 + bob, -depth)
			* CFrame.Angles(math.rad(-27 + swing * 7), math.rad(-38 + swing * 10), math.rad(-12)))
	end
	if sweeping and spec then
		local pos, direction = camera.CFrame.Position, camera.CFrame.LookVector
		local reach = spec.reach
		local surfaceY = Rules.PlayableGroundY + 0.06
		local point = pos + direction * (if direction.Y < -0.03 then math.max(0, (surfaceY - pos.Y) / direction.Y) else reach)
		local x, z = config.clampAim(point.X - root.Position.X, point.Z - root.Position.Z, reach)
		if x and z then
			aim = Vector2.new(root.Position.X + x, root.Position.Z + z)
		end
	end
	showSweepWidth(root, tool, aim, not driving and root and spec)
	player:SetAttribute("MoonLocalSweepAim", aim)
end)
