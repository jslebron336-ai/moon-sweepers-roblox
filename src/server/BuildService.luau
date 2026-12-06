local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local shared = game:GetService("ReplicatedStorage").MoonSweepers
local playerLocale = require(shared.PlayerLocale)
local Onboarding = require(shared.Onboarding)

local BuildService = {}
local rgb = Color3.fromRGB
local vec = Vector3.new

local function part(parent, name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.CanTouch = false
	p.Anchored = true
	p.Parent = parent
	return p
end

local function remote(parent, name)
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = parent
	return event
end

function BuildService.giveHammer(state, character)
	local backpack = state.player:FindFirstChildOfClass("Backpack")
	if not backpack or state.closing or state.player.Character ~= character then
		return
	end
	if state.hammer then
		state.hammer:Destroy()
	end
	local hammer = Instance.new("Tool")
	local T = playerLocale(state.player)
	hammer.Name = T("Build Hammer")
	hammer.ToolTip = T(if shared:GetAttribute("MoonFactoryEnabled") then "Approach a socket or press G for the factory grid" else "Approach a socket to place a machine")
	hammer.CanBeDropped = false
	hammer:SetAttribute("MoonBuildHammer", true)
	local handle = part(hammer, "Handle", vec(0.25, 1.8, 0.25), rgb(180, 115, 76), Enum.Material.Metal)
	handle.Anchored = false
	handle.Massless = true
	local head = part(hammer, "Hammer head", vec(1.05, 0.43, 0.48), rgb(158, 169, 172), Enum.Material.Metal)
	head.CFrame = handle.CFrame * CFrame.new(0, 0.83, 0)
	head.Anchored = false
	head.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = head
	weld.Parent = head
	state.hammer = hammer
	hammer.Parent = backpack
end

function BuildService.start(shared, rules, zones, getPilot, takeDust, collectCargo)
	local action = remote(shared, "BuildAction")
	local feedback = remote(shared, "BuildFeedback")
	local folder = Instance.new("Folder")
	folder.Name = "Build Sockets"
	folder.Parent = workspace

	local occupied, pads, owners = {}, {}, {}
	for id, definition in rules.BuildPads do
		local x, z = rules.buildPosition(definition.zone, definition.column, definition.row)
		local marker = part(folder, "Build socket", vec(5.5, 0.14, 5.5), rgb(118, 154, 165), Enum.Material.DiamondPlate)
		marker.Position = vec(x, rules.PlayableGroundY + 0.14, z)
		marker:SetAttribute("PadId", id)
		marker:SetAttribute("Zone", definition.zone)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BuildPrompt"
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 8
		prompt.Parent = marker
		CollectionService:AddTag(marker, "MoonBuildPad")
		pads[id] = { part = marker, definition = definition }
	end

	local function within(root, state, pad, reach)
		local zone = zones[pad.definition.zone]
		local p = root.Position
		return (p - pad.part.Position).Magnitude <= reach
			and p.X >= zone.minX and p.X <= zone.maxX and p.Z >= zone.minZ and p.Z <= zone.maxZ
			and rules.canEnterZone(state.toolLevel.Value, zone.definition)
	end

	local function setDust(machine, dust)
		machine.dust = dust
		machine.model:SetAttribute("Dust", dust)
	end

	local function spawnMachine(id, owner, build)
		local pad = pads[id]
		local model = Instance.new("Model")
		local sweeper = build.kind == "Sweeper"
		model.Name = rules.Buildables[build.kind].name
		model:SetAttribute("PadId", id)
		model:SetAttribute("OwnerUserId", owner.player.UserId)
		model:SetAttribute("BuildKind", build.kind)
		local base = part(model, "Housing", vec(4.6, 0.8, 4.2), rgb(231, 231, 235), Enum.Material.Metal)
		model.PrimaryPart = base
		local top = part(model, sweeper and "Brush shroud" or "Capsule receiver",
			sweeper and vec(2.5, 1.2, 2.3) or vec(3, 2, 3), rgb(225, 101, 39), Enum.Material.Metal)
		top.CFrame = base.CFrame * CFrame.new(0, sweeper and 0.95 or 1.25, -0.3)
		local trim = part(model, "Status strip", vec(2.3, 0.12, 0.08),
			sweeper and rgb(247, 176, 82) or rgb(107, 230, 221), Enum.Material.Neon)
		trim.CFrame = base.CFrame * CFrame.new(0, 0.9, -1.85)
		for i = -3, 3 do
			local stripe = part(model, "Hazard stripe", vec(0.16, 0.43, 0.025), rgb(49, 47, 50), Enum.Material.Metal)
			stripe.CFrame = top.CFrame * CFrame.new(i * 0.29, 0, -top.Size.Z / 2 - 0.015) * CFrame.Angles(0, 0, math.rad(-35))
			stripe.CanQuery = false
		end
		model:PivotTo(CFrame.new(pad.part.Position + vec(0, 0.46, 0)) * CFrame.Angles(0, build.rotation * math.pi / 2, 0))
		model.Parent = folder

		local machine = { owner = owner, build = build, model = model, dust = 0, strip = trim }
		occupied[id] = machine
		pad.part:SetAttribute("OwnerUserId", owner.player.UserId)
		pad.part:SetAttribute("BuildKind", build.kind)
		pad.part:SetAttribute("Rotation", build.rotation)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "MachineCollectPrompt"
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 9
		prompt.Parent = base
		CollectionService:AddTag(model, "MoonBuildStorage")
		prompt.Triggered:Connect(function(player)
			local root, state = getPilot(player)
			if root and state == owner and occupied[id] == machine and within(root, state, pad, 10) then
				local remaining, message = collectCargo(state, zones[build.zone], machine.dust, build.kind)
				local collected = remaining < machine.dust
				setDust(machine, remaining)
				feedback:FireClient(player, collected, message)
			end
		end)
		setDust(machine, 0)
	end

	local function removeMachine(id)
		occupied[id].model:Destroy()
		occupied[id] = nil
		pads[id].part:SetAttribute("OwnerUserId", nil)
		pads[id].part:SetAttribute("BuildKind", nil)
		pads[id].part:SetAttribute("Rotation", nil)
	end

	local function restore(state)
		for _, build in state.builds do
			local id = rules.buildKey(build.zone, build.column, build.row)
			if pads[id] and not occupied[id] and rules.canEnterZone(state.toolLevel.Value, zones[build.zone].definition) then
				spawnMachine(id, state, build)
			end
		end
	end

	local function clear(state)
		for id, machine in occupied do
			if machine.owner == state then
				removeMachine(id)
			end
		end
	end

	local function capsule(source, target)
		local from = source.model.PrimaryPart.Position + vec(0, 1.5, 0)
		local to = target.model.PrimaryPart.Position + vec(0, 1.5, 0)
		local shell = part(folder, "Dust capsule", vec(0.76, 0.76, 0.76), rgb(255, 189, 99), Enum.Material.Neon)
		shell.Shape = Enum.PartType.Ball
		shell.CanQuery = false
		shell.CastShadow = false
		shell.Position = from
		local tail, head = Instance.new("Attachment"), Instance.new("Attachment")
		tail.Position, head.Position = vec(0, -0.28, 0), vec(0, 0.28, 0)
		tail.Parent, head.Parent = shell, shell
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = tail, head
		trail.FaceCamera = true
		trail.Lifetime = 0.3
		trail.Color = ColorSequence.new(rgb(255, 235, 177), rgb(240, 113, 42))
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.Parent = shell
		local peak = from:Lerp(to, 0.5) + vec(0, 3 + (to - from).Magnitude * 0.1, 0)
		local rise = TweenService:Create(shell, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = peak })
		rise.Completed:Once(function(playback)
			if playback == Enum.PlaybackState.Completed and shell.Parent then
				TweenService:Create(shell, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = to }):Play()
			end
		end)
		rise:Play()
		Debris:AddItem(shell, 0.83)
	end

	local function tickSweeper(machine)
		local build = machine.build
		local zone = zones[build.zone]
		local config = rules.Buildables.Sweeper
		local source = machine.model.PrimaryPart.Position
		local amount = takeDust(machine.owner, zone, source, config.capacity - machine.dust, config.reach)
		setDust(machine, machine.dust + amount)
		machine.strip.Color = if machine.dust >= config.capacity then rgb(255, 126, 52)
			elseif amount > 0 then rgb(107, 230, 221) else rgb(247, 176, 82)
		if machine.dust == 0 or (machine.dust < config.capacity and amount > 0) then
			return
		end
		local nearest, distance = nil, rules.CapsuleReach
		for _, catcher in occupied do
			if catcher.owner == machine.owner and catcher.build.kind == "Catcher" and catcher.build.zone == build.zone
				and catcher.dust < rules.Buildables.Catcher.capacity then
				local gap = (catcher.model.PrimaryPart.Position - source).Magnitude
				if gap <= distance then
					nearest, distance = catcher, gap
				end
			end
		end
		if nearest then
			local remaining, stored, sent = rules.transferDust(machine.dust, nearest.dust, rules.Buildables.Catcher.capacity)
			if sent > 0 then
				setDust(machine, remaining)
				setDust(nearest, stored)
				capsule(machine, nearest)
			end
		end
	end

	action.OnServerEvent:Connect(function(player, verb, id, kind, rotation)
		local root, state = getPilot(player)
		if not root or not state.hammer or state.hammer.Parent ~= player.Character
			or type(id) ~= "string" or #id > 16 then
			return
		end
		local now = os.clock()
		if now - (state.lastBuildAction or -math.huge) < 0.2 then
			return
		end
		state.lastBuildAction = now
		local T = playerLocale(player)
		local pad = pads[id]
		if not pad or not within(root, state, pad, rules.BuildReach) then
			feedback:FireClient(player, false, T("Move closer to an unlocked socket."))
			return
		end
		local machine = occupied[id]
		if verb == "Place" then
			local build = table.clone(pad.definition)
			build.kind, build.rotation = kind, rotation
			local count = 0
			for _, saved in state.builds do
				if saved.zone ~= 0 then count += 1 end
			end
			local price, reason = rules.buildCost(build, state.toolLevel.Value, state.credits.Value, count, machine ~= nil, T)
			if not price then
				feedback:FireClient(player, false, reason)
				return
			end
			for _, saved in state.builds do
				if rules.buildKey(saved.zone, saved.column, saved.row) == id then
					feedback:FireClient(player, false, T("A saved machine is waiting for this socket."))
					return
				end
			end
			spawnMachine(id, state, build)
			table.insert(state.builds, build)
			if kind == "Sweeper" then
				state.markOnboarding(Onboarding.BuiltSweeper)
			end
			state.credits.Value -= price
			state.robotPurchased(kind, price)
			feedback:FireClient(player, true, T("%s built  /  −%d CR", T(rules.Buildables[kind].name), price))
		elseif machine and machine.owner == state then
			if verb == "Rotate" and type(rotation) == "number" and rotation >= 0 and rotation <= 3 and rotation % 1 == 0 then
				machine.build.rotation = rotation
				machine.model:PivotTo(CFrame.new(machine.model.PrimaryPart.Position) * CFrame.Angles(0, rotation * math.pi / 2, 0))
				pad.part:SetAttribute("Rotation", rotation)
				feedback:FireClient(player, true, T("Machine rotated."))
			elseif verb == "Remove" then
				local index = table.find(state.builds, machine.build)
				if index then
					table.remove(state.builds, index)
				end
				removeMachine(id)
				feedback:FireClient(player, true, T("Machine removed."))
			end
		end
	end)

	task.spawn(function()
		while folder.Parent do
			task.wait(1.5)
			for state in owners do
				if not state.closing and not state.traveling then
					restore(state)
				end
			end
			for _, machine in occupied do
				if machine.build.kind == "Sweeper" and not machine.owner.closing and not machine.owner.traveling
					and rules.canEnterZone(machine.owner.toolLevel.Value, zones[machine.build.zone].definition) then
					tickSweeper(machine)
				end
			end
		end
	end)

	return {
		attach = function(state)
			owners[state] = true
			restore(state)
		end,
		detach = function(state)
			owners[state] = nil
			clear(state)
		end,
		reset = function(state)
			table.clear(state.builds)
			clear(state)
		end,
	}
end

return BuildService
