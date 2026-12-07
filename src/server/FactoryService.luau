local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local FactoryService = {}
local vec, rgb = Vector3.new, Color3.fromRGB
local frame = CFrame.new
local dark, metal, light = rgb(25, 39, 58), rgb(120, 153, 178), rgb(105, 247, 210)
local materialColors = { Dust = rgb(247, 177, 88), Sand = rgb(255, 223, 152), Blocks = rgb(172, 174, 255) }

local function part(parent, name, size, pose, color, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, pose, color
	p.Material = material or Enum.Material.Metal
	p.Anchored, p.CanCollide, p.CanTouch = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function chassis(model, build, spec, at, cell)
	local width = cell - 0.7
	local base = part(model, "Housing", vec(width, 0.48, width), frame(at), dark)
	model.PrimaryPart = base
	local function piece(name, size, x, y, z, color, material)
		return part(model, name, size, frame(at + vec(x, y, z)), color, material)
	end
	local strip = piece("Status strip", vec(width - 0.4, 0.12, 0.18), 0, 0.65, -width / 2, light, Enum.Material.Neon)
	if spec.supply then
		local panels = if build.kind == "Solar1" then 1 elseif build.kind == "Solar2" then 2 else 3
		piece("Solar mount", vec(0.6, 1.15, 0.7), 0, 0.75, 0, metal)
		for i = 1, panels do
			local panel = piece("Photovoltaic bank", vec(width / panels - 0.13, 0.18, 3.4),
				(i - (panels + 1) / 2) * width / panels, 1.65, 0, rgb(65, 111, 195), Enum.Material.Glass)
			panel.CFrame *= CFrame.Angles(math.rad(-18), 0, 0)
		end
	elseif spec.recipe then
		local crush = build.kind == "Crusher"
		piece(if crush then "Impact chamber" else "Compression chamber", vec(4.1, 2.1, 3.2), 0, 1.3, 0,
			if crush then rgb(199, 128, 57) else rgb(129, 112, 205))
		for _, side in { -1, 1 } do
			piece("Reinforced strut", vec(0.33, 2.5, 3.3), 1.9 * side, 1.25, 0, metal)
		end
		piece("Output jaw", vec(2.2, 0.54, 1.2), 0, 0.58, 2, dark)
		piece("Feed intake", vec(2.6, 0.48, 1.4), 0, 0.57, -2, metal)
	else
		for i = -2, 2 do
			piece("Belt roller", vec(width - 0.4, 0.18, 0.28), 0, 0.35, i, metal)
		end
	end
	for _, direction in (build.kind == "Splitter" and { -1, 0, 1 } or spec.supply and {} or { 0 }) do
		local pose = frame(at) * CFrame.Angles(0, direction * math.pi / 2, 0)
		for _, side in { -1, 1 } do
			part(model, "Output chevron", vec(0.16, 0.09, 0.8), pose * frame(side * 0.24, 0.49, 2.1)
				* CFrame.Angles(0, side * math.pi / 4, 0), light, Enum.Material.Neon)
		end
	end
	model:PivotTo(frame(at) * CFrame.Angles(0, build.rotation * math.pi / 2, 0))
	return strip
end

function FactoryService.start(shared, Factory, rules, getPilot, T, sell, purchased)
	local B = Factory.Balance
	local yard = Instance.new("Folder")
	yard.Name = "Lunar Factory"
	local buildings = Instance.new("Folder")
	buildings.Name, buildings.Parent = "Buildings", yard
	local action = Instance.new("RemoteEvent")
	action.Name, action.Parent = "FactoryAction", shared
	local feedback = Instance.new("RemoteEvent")
	feedback.Name, feedback.Parent = "FactoryFeedback", shared

	local layout = require(shared.OutpostLayout)
	local origin = vec(layout.factoryX, rules.PlayableGroundY + 0.35, layout.factoryZ)
	yard:SetAttribute("GridOrigin", origin)
	local deck = part(yard, "Fabrication yard", vec(B.columns * B.cell, 0.5, B.rows * B.cell),
		frame(origin + vec(0, -0.32, -(B.rows + 1) * B.cell / 2)), dark, Enum.Material.DiamondPlate)
	deck.CanCollide = true
	local receiver = part(yard, "Belt In", vec(B.cell - 0.7, 1.4, B.cell - 0.7), frame(origin + vec(0, 0.55, 0)), light)
	receiver:SetAttribute("Delivered", 0)
	receiver.CanCollide = true
	local intake = part(yard, "Shared intake lane", vec(deck.Size.X, deck.Size.Y, B.cell),
		frame(vec(origin.X, deck.Position.Y, origin.Z)), dark, Enum.Material.DiamondPlate)
	intake.CanCollide = true
	for col = 1, B.columns do
		for row = 1, B.rows do
			local x, z = Factory.delta(col, row)
			part(yard, "Grid tile", vec(B.cell - 0.12, 0.07, B.cell - 0.12), frame(origin + vec(x, -0.04, z)),
				if (col + row) % 2 == 0 then metal:Lerp(dark, 0.65) else metal:Lerp(dark, 0.5))
		end
	end
	yard.Parent = workspace
	local nodes, owners = {}, {}

	local function playerReady(state)
		return not state.closing and not state.traveling
	end

	local function update(node)
		local spec = B.buildings[node.build.kind]
		for _, material in B.materials do
			node.model:SetAttribute("Input" .. material, node.input[material] or 0)
		end
		node.model:SetAttribute("Output", if node.output then Factory.quantity(node.output) else 0)
		node.model:SetAttribute("Power", node.power or 0)
		node.model:SetAttribute("Sent", node.sent or 0)
		node.model:SetAttribute("Made", node.made or 0)
		node.strip.Color = if spec.demand and (node.power or 0) < spec.demand then materialColors.Dust
			elseif (node.sent or 0) > 0 or (node.made or 0) > 0 or spec.supply then light else metal
	end

	local function spawnNode(state, build, stock)
		local key = Factory.key(build.column, build.row)
		local spec = B.buildings[build.kind]
		local model = Instance.new("Model")
		model.Name = spec.name
		model:SetAttribute("Kind", build.kind)
		model:SetAttribute("Owner", state.player.UserId)
		model:SetAttribute("Column", build.column)
		model:SetAttribute("Row", build.row)
		model:SetAttribute("Rotation", build.rotation)
		local x, z = Factory.delta(build.column, build.row)
		local strip = chassis(model, build, spec, origin + vec(x, 0.28, z), B.cell)
		local cargo = build.cargo or { input = {}, output = {} }
		build.cargo = cargo
		local node = { owner = state, build = build, model = model, input = cargo.input,
			output = if spec.recipe then cargo.output else nil, strip = strip }
		if stock then Factory.restoreCargo(stock, node) end
		nodes[key] = node
		update(node)
		if spec.capacity then
			local load = Instance.new("ProximityPrompt")
			load.Name = "FactoryLoad"
			load.ObjectText, load.ActionText = spec.name, "Load Outpost dust"
			load:SetAttribute("MoonChineseText", T(spec.name))
			load:SetAttribute("MoonChineseAction", T("Load Outpost dust"))
			CollectionService:AddTag(load, "MoonLocalized")
			load.KeyboardKeyCode = Enum.KeyCode.F
			load.GamepadKeyCode = Enum.KeyCode.ButtonY
			load.RequiresLineOfSight, load.MaxActivationDistance = false, B.loadReach
			load.Parent = model.PrimaryPart
			load.Triggered:Connect(function(player)
				local root, current = getPilot(player)
				if current ~= state or not root or nodes[key] ~= node or player:GetAttribute("MoonFleetVehicle")
					or (root.Position - model.PrimaryPart.Position).Magnitude > B.loadReach then return end
				local carried = state.dust.Value
				local unitValue = rules.Zones[1].dustValue
				if carried > 0 and state.cargoValue ~= rules.sale(carried, unitValue) then
					feedback:FireClient(player, "Factory accepts Outpost dust only.")
					return
				end
				local amount = math.min(carried, Factory.room(node, "Dust"))
				if amount <= 0 then
					feedback:FireClient(player, if carried == 0 then "No Outpost dust in your backpack." else "Input buffer full.")
					return
				end
				state.cargoValue -= rules.sale(amount, unitValue)
				state.dust.Value -= amount
				node.input.Dust = (node.input.Dust or 0) + amount
				update(node)
				feedback:FireClient(player, "Loaded %d dust.", amount)
			end)
		end
		model.Parent = buildings
	end

	local function clear(state)
		for key, node in nodes do
			if node.owner == state then
				node.model:Destroy()
				nodes[key] = nil
			end
		end
	end

	local function restore(state)
		for _, build in state.builds do
			if build.zone == 0 and not nodes[Factory.key(build.column, build.row)] then spawnNode(state, build) end
		end
	end

	action.OnServerEvent:Connect(function(player, verb, kind, col, row, rotation, target)
		local root, state = getPilot(player)
		if not root or not state.hammer or state.hammer.Parent ~= player.Character or player:GetAttribute("MoonFleetVehicle") then return end
		local build = { zone = 0, kind = kind, column = col, row = row, rotation = rotation }
		if not Factory.validBuild(build) then return end
		local x, z = Factory.delta(col, row)
		if (root.Position - (origin + vec(x, 0, z))).Magnitude > B.reach then return end
		local now = os.clock()
		if now - (state.lastFactoryAction or -math.huge) < B.actionDelay then return end
		state.lastFactoryAction = now
		local key, spec = Factory.key(col, row), B.buildings[kind]
		local node = nodes[key]
		if verb == "Place" then
			if node then return end
			local count = 0
			for _, saved in state.builds do
				if saved.zone == 0 then
					if saved.column == col and saved.row == row then return end
					count += 1
				end
			end
			if count >= B.limit then feedback:FireClient(player, "Factory building limit reached.") return end
			if state.credits.Value < spec.price then feedback:FireClient(player, "You need %d CR.", spec.price) return end
			table.insert(state.builds, build)
			spawnNode(state, build, state.factorySalvage)
			state.credits.Value -= spec.price
			purchased(state, kind, spec.price)
		elseif Factory.canEdit(node, state, target) then
			if verb == "Rotate" then
				node.build.rotation = (node.build.rotation + 1) % 4
				node.model:PivotTo(frame(node.model.PrimaryPart.Position) * CFrame.Angles(0, node.build.rotation * math.pi / 2, 0))
				node.model:SetAttribute("Rotation", node.build.rotation)
			elseif verb == "Remove" then
				local index = table.find(state.builds, node.build)
				if not index then return end
				local salvaged = Factory.salvage(state.factorySalvage, node)
				table.remove(state.builds, index)
				node.model:Destroy()
				nodes[key] = nil
				feedback:FireClient(player, if salvaged then "Cargo saved for your next machine of this type." else "Machine removed.")
			end
		end
	end)

	local phase, delivered = 0, 0
	task.spawn(function()
		while yard.Parent do
			task.wait(B.tick)
			for state in owners do if playerReady(state) then restore(state) end end
			local active = {}
			for key, node in nodes do if playerReady(node.owner) then active[key] = node end end
			local exports = {}
			for _, transfer in Factory.step(active, phase) do
				local from = transfer.from
				local to = if transfer.to then transfer.to.model.PrimaryPart else receiver
				local lift = vec(0, 0.78, 0)
				local start, finish = from.model.PrimaryPart.Position + lift, to.Position + lift
				local cargo = part(yard, "In transit", vec(0.38, 0.38, 0.38), frame(start),
					materialColors[transfer.material], Enum.Material.Neon)
				cargo.CanQuery, cargo.CastShadow = false, false
				local function animate(position, duration)
					local tween = TweenService:Create(cargo, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Position = position })
					tween:Play()
					return tween
				end
				if transfer.portColumn and transfer.portColumn ~= B.portColumn then
					local corner = vec(start.X, finish.Y, finish.Z)
					local approach = (corner - start).Magnitude
					local approachTime = B.tick * approach / (approach + (finish - corner).Magnitude)
					animate(corner, approachTime).Completed:Once(function()
						if cargo.Parent then animate(finish, B.tick - approachTime) end
					end)
				else
					animate(finish, B.tick)
				end
				Debris:AddItem(cargo, B.tick)
				if transfer.portColumn then
					local value = B.values[transfer.material] or rules.Zones[1].dustValue
					exports[from.owner] = (exports[from.owner] or 0) + value
					delivered += 1
				end
			end
			phase = (phase + 1) % math.max(1, B.columns * B.rows)
			receiver:SetAttribute("Delivered", delivered)
			for state, value in exports do sell(state, value) end
			for _, node in active do update(node) end
		end
	end)

	return {
		attach = function(state) owners[state] = true restore(state) end,
		detach = function(state) owners[state] = nil clear(state) end,
		reset = function(state)
			table.clear(state.factorySalvage)
			clear(state)
		end,
	}
end

return FactoryService
