local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DroneConfig = require(game:GetService("ReplicatedStorage").MoonSweepers.DroneConfig)
local Rules = require(game:GetService("ReplicatedStorage").MoonSweepers.Rules)
local DroneModel = require(script.Parent.DroneModel)
local World = require(script.Parent.World)
local DroneService = {}

local STEP = 1 / 20

function DroneService.start(shared, prompt, getPilot, collect)
	local playerLocale = require(shared.PlayerLocale)
	local shop = Instance.new("RemoteEvent")
	shop.Name = "DroneShop"
	local folder = Instance.new("Folder")
	folder.Name = "Survey Drones"
	folder.Parent = workspace
	local deployed = {}

	local function canVisit(root)
		return World.nearTerminal(prompt, root.Position, prompt.MaxActivationDistance + 1)
	end

	prompt.Triggered:Connect(function(player)
		local root = getPilot(player)
		if root and canVisit(root) then
			shop:FireClient(player, "OPEN")
		end
	end)

	shop.OnServerEvent:Connect(function(player)
		local root, state = getPilot(player)
		local T = playerLocale(player)
		if not root or not canVisit(root) then
			shop:FireClient(player, "ERROR", T("RETURN TO THE DRONE BAY"))
			return
		end
		local balance, message = DroneConfig.purchase(state.credits.Value, deployed[player] ~= nil, T)
		if message then
			shop:FireClient(player, "ERROR", message)
			return
		end
		deployed[player] = {nextSweep = 0, hitUntil = 0}
		player:SetAttribute("DroneDeployed", true)
		state.credits.Value = balance
		state.robotPurchased("Drone", DroneConfig.Price)
		player:SetAttribute("DroneWorking", false)
		shop:FireClient(player, "DEPLOYED")
	end)

	local function hide(drone)
		if drone.visual then
			drone.visual.model:Destroy()
			drone.visual = nil
		end
		drone.hit = nil
	end

	local function recall(player)
		local drone = deployed[player]
		if drone then
			hide(drone)
			deployed[player] = nil
			player:SetAttribute("DroneDeployed", false)
			player:SetAttribute("DroneWorking", nil)
		end
	end
	Players.PlayerRemoving:Connect(recall)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < STEP then
			return
		end
		local alpha = 1 - math.exp(-10 * elapsed)
		elapsed = 0

		local now = os.clock()
		for player, drone in deployed do
			local root, state = getPilot(player)
			if not root then
				hide(drone)
				player:SetAttribute("DroneWorking", false)
				continue
			end

			local forward = root.CFrame.LookVector
			local offset = root.CFrame.RightVector * 4.2 + forward * 3.4
			local height = 0.95 + math.sin(now * 4) * 0.18
			local position = root.Position + offset + Vector3.new(0, height, 0)
			local desired = CFrame.lookAt(position, position + forward)
			if not drone.visual then
				drone.visual = DroneModel.create(desired, folder)
			end

			local previous = drone.visual.model:GetPivot()
			local pose = if (previous.Position - position).Magnitude > 24 then desired else previous:Lerp(desired, alpha)
			if now >= drone.nextSweep then
				drone.nextSweep = now + DroneConfig.SweepInterval
				local flat = Vector3.new(pose.X, 0, pose.Z)
				local hasRoom = state.dust.Value < Rules.Packs[state.packLevel.Value].capacity
				drone.hit = if hasRoom and math.abs(root.Position.Y) <= 9 then collect(state, flat, flat, DroneConfig, root) else nil
				player:SetAttribute("DroneWorking", drone.hit ~= nil)
				drone.hitUntil = now + 0.34
			end
			DroneModel.update(drone.visual, pose, if now < drone.hitUntil then drone.hit else nil)
		end
	end)
	shop.Parent = shared
	return recall
end

return DroneService
