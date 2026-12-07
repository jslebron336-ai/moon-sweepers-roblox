local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local DepotSale = require(script.Parent.DepotSale)
local Funding = require(script.Parent.FleetFunding)

local Service = {}
local Passes = require(game:GetService("ReplicatedStorage").MoonSweepers.Passes)
local vec, rgb = Vector3.new, Color3.fromRGB
local navy, silver, cyan, gold = rgb(22, 36, 56), rgb(167, 194, 211), rgb(74, 244, 224), rgb(255, 179, 86)

local function block(parent, name, size, frame, color, material)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, frame
	part.Color, part.Material = color, material or Enum.Material.Metal
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.Parent = parent
	return part
end

local function vehicle(parent, home, rover)
	local model = Instance.new("Model")
	model.Name = "Chassis"
	local accent = if rover then gold else cyan
	local function piece(name, size, x, y, z, color, material)
		return block(model, name, size, home * CFrame.new(x, y, z), color, material)
	end
	local width = if rover then 7 else 4.8
	model.PrimaryPart = piece("Lunar alloy frame", vec(width, 0.8, if rover then 7 else 4.8), 0, 0.8, 0, navy)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local wheel = piece("Low pressure tyre", vec(0.9, 1.7, 1.7), x * width / 2, 0.8, z * (if rover then 2.4 else 1.55), navy)
			wheel.Shape = Enum.PartType.Cylinder
			local hub = piece("Hub", vec(0.96, 0.9, 0.9), x * width / 2, 0.8, z * (if rover then 2.4 else 1.55), silver)
			hub.Shape = Enum.PartType.Cylinder
		end
	end
	piece("Sealed dust hopper", vec(width - 1.2, 1.6, 2.1), 0, 1.8, if rover then 2.1 else 0.2, accent)
	piece("Hopper straps", vec(width - 0.9, 0.24, 1.4), 0, 2.6, if rover then 2.1 else 0.2, silver)
	local brushZ = if rover then -4 else -2.7
	local brush = piece("Roller brush", vec(width + 1.9, 1, 1), 0, 0.55, brushZ, silver)
	brush.Shape = Enum.PartType.Cylinder
	piece("Intake light", vec(width + 1.9, 0.22, 0.2), 0, 1.15, brushZ, accent, Enum.Material.Neon)
	if rover then
		piece("Pilot seat", vec(2.1, 0.45, 1.7), 0, 1.45, 0.3, navy)
		piece("Pilot seat back", vec(2.1, 1.5, 0.35), 0, 2.15, 0.95, navy)
		piece("Navigation console", vec(3.5, 0.55, 0.6), 0, 2.3, -1.8, silver)
		piece("Navigation display", vec(2, 0.11, 0.5), 0, 2.62, -1.8, cyan, Enum.Material.Neon)
	else
		for _, x in { -1, 1 } do piece("Push bar arm", vec(0.24, 1.7, 0.24), x * 1.5, 1.9, 2.35, silver) end
		piece("Push grip", vec(3.3, 0.3, 0.3), 0, 2.7, 2.35, navy)
	end
	model.Parent = parent
	return model
end

local function prompt(parent, name, action, T, hold, range)
	local item = Instance.new("ProximityPrompt")
	item.ObjectText, item.ActionText = name, action
	item:SetAttribute("MoonChineseText", T(name))
	item:SetAttribute("MoonChineseAction", T(action))
	item.KeyboardKeyCode = Enum.KeyCode.F
	item.GamepadKeyCode = Enum.KeyCode.ButtonY
	item.HoldDuration, item.MaxActivationDistance, item.RequiresLineOfSight = hold, range, false
	CollectionService:AddTag(item, "MoonLocalized")
	item.Parent = parent
	return item
end

function Service.start(shared, Fleet, T, zone, rules, getPilot, sweep, sell, spent, countFriends)
	local config = Fleet.Balance
	local folder = Instance.new("Folder")
	folder.Name = "Lunar Fleet"
	folder.Parent = workspace
	local input = Instance.new("RemoteEvent")
	input.Name = "FleetDrive"
	input.Parent = shared
	local drivers = {}
	local personal = {}
	local layout = require(shared.OutpostLayout)
	local unloadPosition = vec(layout.fleetX, rules.PlayableGroundY + 0.07, layout.fleetZ)
	local unloadPad = block(folder, "Fleet unloading pad", vec(11, 0.12, 8), CFrame.new(unloadPosition), cyan, Enum.Material.DiamondPlate)
	local unloadPrompt = prompt(unloadPad, "Fleet Depot", "Unload hopper", T, 0, config.unloadRadius)
	local function near(root, position, radius)
		return (root.Position - position).Magnitude <= radius
	end

	local function mount(bay, driver, rover)
		local driverRoot = getPilot(driver)
		if bay.driver or drivers[driver] or not driverRoot or driverRoot.Anchored
			or not near(driverRoot, bay.frame.Position, config.promptRange) then return end
		local humanoid = driverRoot.Parent:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end
		humanoid:UnequipTools()
		driverRoot.Anchored = true
		bay.riderOffset = if rover then CFrame.new(0, 3, 0.3) else CFrame.new(0, 3.5, 3.5)
		driverRoot.CFrame = bay.frame * bay.riderOffset
		humanoid.Sit = rover
		bay.driver, bay.root, bay.inputAt = driver, driverRoot, 0
		bay.ride = {}
		drivers[driver] = bay
		bay.mount.Enabled = false
		bay.item:SetAttribute("Driver", driver.DisplayName)
		driver:SetAttribute("MoonFleetPersonal", bay.item:GetAttribute("OwnerId") ~= nil)
		driver:SetAttribute("MoonFleetVehicle", bay.spec.id)
	end

	local function release(bay)
		local player, root = bay.driver, bay.root
		if not player then return end
		drivers[player] = nil
		bay.driver, bay.root, bay.throttle, bay.steer = nil, nil, 0, 0
		bay.ride = nil
		bay.item:SetAttribute("Driver", nil)
		player:SetAttribute("MoonFleetVehicle", nil)
		player:SetAttribute("MoonFleetPersonal", nil)
		bay.mount.Enabled = true
		if root.Parent then
			local side = if bay.frame.Position.X > zone.maxX - 7 then -1 else 1
			root.CFrame = CFrame.new(bay.frame.Position + vec(side * 5, 4, 0))
			root.Anchored = false
			local humanoid = root.Parent:FindFirstChildOfClass("Humanoid")
			if humanoid then humanoid.Sit = false end
		end
	end

	for index, spec in config.vehicles do
		local home = CFrame.new(unloadPosition + vec(-24 + (index - 1) * 12, 0, 0)) * CFrame.Angles(0, math.pi, 0)
		local item = Instance.new("Folder")
		item.Name = spec.id
		item:SetAttribute("Funded", 0)
		item:SetAttribute("Hopper", 0)
		item:SetAttribute("BayPosition", home.Position)
		item:SetAttribute("Position", home.Position)
		item.Parent = folder
		local contributors = Instance.new("Folder")
		contributors.Name = "Contributors"
		contributors.Parent = item
		local pad = block(item, "Parking bay", vec(10, 0.12, 10), home * CFrame.new(0, -0.06, 0), navy, Enum.Material.DiamondPlate)
		for _, side in { -1, 1 } do
			block(item, "Parking stripe", vec(0.18, 0.12, 9), home * CFrame.new(side * 4.8, 0.02, 0), if index == 1 then cyan else gold, Enum.Material.Neon)
		end
		local pay = prompt(pad, spec.name, "Hold to contribute", T, config.hold, config.promptRange)
		local bay = { spec = spec, item = item, contributors = contributors, reservations = {},
			funded = 0, hopper = 0, frame = home, throttle = 0, steer = 0 }
		local held = {}
		pay.PromptButtonHoldBegan:Connect(function(player)
			local root = getPilot(player)
			if pay.Enabled and not drivers[player] and root and near(root, pad.Position, config.promptRange) then held[player] = os.clock() end
		end)
		pay.PromptButtonHoldEnded:Connect(function(player)
			local started = held[player]
			task.delay(config.tick, function()
				if held[player] == started then held[player] = nil end
			end)
		end)
		game:GetService("Players").PlayerRemoving:Connect(function(player) held[player] = nil end)
		pay.Triggered:Connect(function(player)
			local start = held[player]
			held[player] = nil
			local root, state = getPilot(player)
			if not pay.Enabled or not start or os.clock() - start < config.hold - config.tick
				or drivers[player] or not root or not near(root, pad.Position, config.promptRange) then return end
			local amount = Fleet.contribution(state.credits.Value, bay.funded, spec.price)
			if amount <= 0 or not Funding.reserve(bay, state, amount, spec.price) then return end
			local key = tostring(player.UserId)
			local entry = contributors:FindFirstChild(key)
			if not entry then
				entry = Instance.new("IntValue")
				entry.Name = key
				entry:SetAttribute("ContributorName", player.DisplayName)
				entry.Parent = contributors
			end
			entry.Value += amount
			item:SetAttribute("Funded", bay.funded)
			if bay.funded < spec.price then return end
			pay.Enabled = false
			table.clear(held)
			bay.model = vehicle(item, home, index > 1)
			bay.mount = prompt(bay.model.PrimaryPart, spec.name, "Drive", T, 0, config.promptRange)
			bay.mount.Triggered:Connect(function(driver)
				mount(bay, driver, index > 1)
			end)
			Funding.commit(bay, spent)
		end)
	end

	local request = Instance.new("RemoteEvent")
	request.Name = "RequestPersonalPathfinder"
	request.Parent = shared
	request.OnServerEvent:Connect(function(player)
		local root = getPilot(player)
		if not root or root.Anchored or drivers[player] or not player:GetAttribute("MoonPass_headStart")
			or not near(root, unloadPosition, config.unloadRadius) then return end
		local bay = personal[player]
		if not bay then
			local item = Instance.new("Folder")
			item.Name = "PersonalPathfinder_" .. player.UserId
			item:SetAttribute("OwnerId", player.UserId)
			item.Parent = folder
			local frame = CFrame.new(unloadPosition) * CFrame.Angles(0, math.pi, 0)
			bay = { spec = config.vehicles[1], item = item, frame = frame, hopper = 0, throttle = 0, steer = 0 }
			bay.model = vehicle(item, frame, false)
			bay.mount = prompt(bay.model.PrimaryPart, bay.spec.name, "Drive", T, 0, config.promptRange)
			bay.mount.Triggered:Connect(function(driver)
				if driver == player then mount(bay, driver, false) end
			end)
			personal[player] = bay
		elseif not near(root, bay.frame.Position, config.promptRange) then
			bay.frame = CFrame.new(unloadPosition) * CFrame.Angles(0, math.pi, 0)
			bay.model:PivotTo(bay.frame * CFrame.new(0, 0.8, 0))
		end
		mount(bay, player, false)
	end)

	unloadPrompt.Triggered:Connect(function(player)
		local bay = drivers[player]
		if not bay then return end
		local ride = bay.ride
		local state
		DepotSale.try(ride, function()
			local root, current = getPilot(player)
			state = current
			return bay.ride == ride and root ~= nil and root == bay.root and bay.hopper > 0
				and near(root, unloadPosition, config.unloadRadius)
				and (bay.frame.Position - unloadPosition).Magnitude <= config.unloadRadius
		end, function()
			return countFriends(player)
		end, function(friendCount)
			local amount = bay.hopper
			bay.hopper = 0
			bay.item:SetAttribute("Hopper", 0)
			sell(state, amount, friendCount)
		end)
	end)

	input.OnServerEvent:Connect(function(player, throttle, steer)
		local bay = drivers[player]
		if not bay then return end
		if throttle == "exit" then release(bay) return end
		local forward, turn = Fleet.inputs(throttle, steer)
		if forward ~= nil then bay.throttle, bay.steer, bay.inputAt = forward, turn, os.clock() end
	end)

	local elapsed = 0
	local halfField = (zone.definition.columns + 1) * rules.TileSize / 2
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < config.tick then return end
		dt, elapsed = math.min(elapsed, config.tick * 2), 0
		for player, bay in drivers do
			local root, state = getPilot(player)
			if root ~= bay.root then
				release(bay)
				continue
			end
			if os.clock() - bay.inputAt > config.inputTimeout then bay.throttle, bay.steer = 0, 0 end
			if bay.throttle == 0 and bay.steer == 0 then continue end
			local frame = bay.frame * CFrame.Angles(0, -math.rad(config.turnSpeed) * bay.steer * dt, 0)
			local speed = bay.spec.speed * (if player:GetAttribute("MoonPass_vehicles") then Passes.multiplier("vehicles") else 1)
			local step = bay.throttle * speed * dt * (if bay.throttle < 0 then config.reverseFactor else 1)
			local position = frame.Position + frame.LookVector * step
			position = vec(math.clamp(position.X, zone.definition.centerX - halfField, zone.definition.centerX + halfField), frame.Y,
				math.clamp(position.Z, unloadPosition.Z, zone.maxZ - 4))
			local distance = (frame.Position - position).Magnitude
			frame += position - frame.Position
			bay.frame = frame
			bay.model:PivotTo(frame * CFrame.new(0, 0.8, 0))
			root.CFrame = frame * bay.riderOffset
			bay.item:SetAttribute("Position", position)
			if distance > 0 and bay.hopper < bay.spec.hopper then
				bay.hopper += sweep(state, frame, bay.spec, bay.spec.hopper - bay.hopper)
				bay.item:SetAttribute("Hopper", bay.hopper)
			end
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		if drivers[player] then release(drivers[player]) end
		if personal[player] then
			personal[player].item:Destroy()
			personal[player] = nil
		end
	end)
	return function(state)
		Funding.cancel(state, function(bay)
			local entry = bay.contributors:FindFirstChild(tostring(state.player.UserId))
			if entry then entry:Destroy() end
			bay.item:SetAttribute("Funded", bay.funded)
		end)
	end
end

return Service
