local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Geometry = require(script.Parent.StationOcclusionGeometry)
local player = Players.LocalPlayer
local tag = "MoonStationOccluder"
local bays, faded = {}, {}
local fadeLevel = 0.72

local function restore(part)
	local previous = faded[part]
	if previous ~= nil then
		if math.abs(part.LocalTransparencyModifier - fadeLevel) < 0.0001 then
			part.LocalTransparencyModifier = previous
		end
		faded[part] = nil
	end
end

local function restoreAll()
	for part in faded do
		restore(part)
	end
end

local function track(part)
	local bay = part:FindFirstAncestorOfClass("Model")
	if not part:IsA("BasePart") or not bay then return end
	bays[bay] = bays[bay] or {}
	bays[bay][part] = true
end

local function untrack(part)
	restore(part)
	for bay, parts in bays do
		if parts[part] then
			parts[part] = nil
			if not next(parts) then bays[bay] = nil end
			break
		end
	end
end

CollectionService:GetInstanceAddedSignal(tag):Connect(track)
CollectionService:GetInstanceRemovedSignal(tag):Connect(untrack)
for _, part in CollectionService:GetTagged(tag) do
	track(part)
end

player:GetPropertyChangedSignal("CameraMode"):Connect(restoreAll)
local elapsed = 0.08
RunService:BindToRenderStep("MoonStationOcclusion", Enum.RenderPriority.Camera.Value + 1, function(dt)
	elapsed += dt
	if elapsed < 0.08 then return end
	elapsed = 0

	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not camera or camera.CameraType ~= Enum.CameraType.Custom or not root
		or player.CameraMode == Enum.CameraMode.LockFirstPerson then
		restoreAll()
		return
	end

	local eye = camera.CFrame.Position
	local focus = root.Position + Vector3.new(0, 1.4, 0)
	local reach = (eye - focus).Magnitude
	for bay, parts in bays do
		local deck = bay.PrimaryPart
		local ceiling = bay:GetAttribute("MoonStationCeiling")
		local frontEdge = bay:GetAttribute("MoonStationFrontEdge")
		local nearby = deck and ceiling and frontEdge and (focus - deck.Position).Magnitude < reach + deck.Size.Magnitude + ceiling
		local inside = nearby and Geometry.insideBay(deck.CFrame:PointToObjectSpace(root.Position), deck.Size,
			ceiling, frontEdge)
		for part in parts do
			local blocked = nearby and (inside or Geometry.crosses(part.CFrame:PointToObjectSpace(eye),
				part.CFrame:PointToObjectSpace(focus), part.Size / 2))
			if blocked then
				local previous = part.LocalTransparencyModifier
				if previous < fadeLevel and faded[part] == nil then
					faded[part] = previous
					part.LocalTransparencyModifier = fadeLevel
				end
			else
				restore(part)
			end
		end
	end
end)
