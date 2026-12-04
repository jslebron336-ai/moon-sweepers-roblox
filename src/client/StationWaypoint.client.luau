local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local stationText = script.Parent:FindFirstChild("StationText")
local localization = shared:FindFirstChild("Localization")
local L = localization and require(localization)
local Strings = require(shared:WaitForChild("Strings"))
local T = if stationText then require(stationText) else function(source, ...)
	local override = RunService:IsStudio() and workspace:GetAttribute("MoonStudioLocale")
	local locale = if type(override) == "string" then override else LocalizationService.RobloxLocaleId
	if L then
		local template = L.t(source, nil, locale)
		return if select("#", ...) == 0 then template else string.format(template, ...)
	end
	return Strings.forLocale(locale)(source, ...)
end
local Rules = require(shared:WaitForChild("Rules"))
local Stations = require(shared:WaitForChild("StationPresentation"))
local dust = player:WaitForChild("leaderstats"):WaitForChild("Dust")
local packLevel = player:WaitForChild("MoonInventory"):WaitForChild("PackLevel")

local marker = Instance.new("Part")
marker.Name = "Station waypoint"
marker.Size = Vector3.new(0.2, 0.2, 0.2)
marker.Transparency = 1
marker.Anchored = true
marker.CanCollide = false
marker.CanTouch = false
marker.CanQuery = false
marker.CastShadow = false
marker.Parent = workspace

local waypoint = Instance.new("BillboardGui")
waypoint.Size = UDim2.fromOffset(112, 56)
waypoint.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0)
waypoint.AlwaysOnTop = true
waypoint.MaxDistance = 192
waypoint.Enabled = false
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

local lastPosition
local function update()
	local full = dust.Value >= Rules.Packs[packLevel.Value].capacity
	local id = Stations.objectiveId(player:GetAttribute("ObjectiveTarget"), full, player:GetAttribute("MoonZoneIndex") or 1)
	local target, name = Stations.waypointFor(id, T)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local visible = target ~= nil and root ~= nil
	if visible ~= waypoint.Enabled then
		waypoint.Enabled = visible
		player:SetAttribute("MoonStationMarkerActive", visible)
	end
	if not visible then
		return
	end
	if target ~= lastPosition then
		marker.Position = target
		lastPosition = target
	end
	if id == "depot" then
		name = T("DUST INTAKE")
	end
	local distance = math.round((root.Position - target).Magnitude)
	local text = name .. "\n" .. T("%d studs", distance)
	if caption.Text ~= text then
		caption.Text = text
	end
end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed >= 0.15 then
		elapsed = 0
		update()
	end
end)
update()
