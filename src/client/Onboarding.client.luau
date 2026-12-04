local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local L = require(script.Parent.OnboardingText)
local View = require(script.Parent.OnboardingView)
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Steps = require(shared:WaitForChild("OnboardingSteps"))
local Rules = require(shared:WaitForChild("Rules"))
local DroneConfig = require(shared:WaitForChild("DroneConfig"))
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Lunar Mission HUD", 30)
if not gui then
	return
end
while player:GetAttribute("OnboardingProgress") == nil do
	player:GetAttributeChangedSignal("OnboardingProgress"):Wait()
end
if not Steps.current(player:GetAttribute("OnboardingProgress")) then
	return
end
local stats = player:WaitForChild("leaderstats")
local inventory = player:WaitForChild("MoonInventory")
local dust = stats:WaitForChild("Dust")
local credits = stats:WaitForChild("Credits")
local pack = inventory:WaitForChild("PackLevel")
local tool = inventory:WaitForChild("ToolLevel")

local view = View.create(gui, L)
local stationIds = {Depot = "depot", Tools = "tools", Drones = "drone"}
local targetKey
local stationPresentation
local connections = {}
local function finish()
	for _, connection in connections do
		connection:Disconnect()
	end
	player:SetAttribute("ObjectiveTarget", nil)
	view.destroy()
end

local function render()
	local step = Steps.current(player:GetAttribute("OnboardingProgress"))
	if not step then
		finish()
		return
	end
	local full = dust.Value >= Rules.Packs[pack.Value].capacity
	local supply = if full then "Depot" else "Dust"
	local title, detail, params
	if step == 1 then
		title, targetKey = "collect", "Dust"
		detail = if UserInputService.PreferredInput == Enum.PreferredInput.Touch and gui:GetAttribute("MoveToSweep") ~= false
			then "collect.touch" else "collect.desktop"
	elseif step == 2 then
		title, detail, targetKey = "sell", if full then "sell.walk" else "sell.hint", supply
	elseif step == 3 then
		local cost = Rules.Tools[2].cost
		title, detail, targetKey = "upgrade", "upgrade.hint", if credits.Value >= cost then "Tools" else supply
		params = {amount = cost}
	elseif step == 4 then
		title = "robot"
		if DroneConfig.FreeTrialEnabled then
			detail, targetKey = "robot.free", if tool.Value < DroneConfig.FreeTrialToolLevel then "Tools" else nil
			params = {level = DroneConfig.FreeTrialToolLevel, minutes = ("%g"):format(DroneConfig.FreeTrialSeconds / 60)}
		else
			detail, targetKey = "robot.bay", "Drones"
		end
	else
		title, detail, targetKey = "zone", "zone.hint", "Tools"
		params = {level = Rules.Zones[2].requiredTool}
	end
	view.update(step, #Steps.Order, L.t("onboarding." .. title), L.t("onboarding." .. detail, params))
	player:SetAttribute("ObjectiveTarget", stationIds[targetKey])
end

for _, value in {dust, credits, pack, tool} do
	table.insert(connections, value.Changed:Connect(render))
end
table.insert(connections, player:GetAttributeChangedSignal("OnboardingProgress"):Connect(render))
table.insert(connections, gui:GetAttributeChangedSignal("MoveToSweep"):Connect(render))
table.insert(connections, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(render))
table.insert(connections, view.dismiss:Connect(finish))
table.insert(connections, RunService.RenderStepped:Connect(function()
	local stationId = stationIds[targetKey]
	local target = targetKey and shared:GetAttribute("Onboarding" .. targetKey)
	local stationMarkerActive = false
	if stationId then
		if not stationPresentation then
			local module = script.Parent:FindFirstChild("StationPresentation") or shared:FindFirstChild("StationPresentation")
			if module and module:IsA("ModuleScript") then
				stationPresentation = require(module)
			end
		end
		if stationPresentation and type(stationPresentation.waypointFor) == "function" then
			local stationPosition = stationPresentation.waypointFor(stationId)
			if typeof(stationPosition) == "Vector3" then
				target = stationPosition
				stationMarkerActive = player:GetAttribute("MoonStationMarkerActive") == true
			end
		end
	end
	view.point(target, stationMarkerActive)
end))
render()
