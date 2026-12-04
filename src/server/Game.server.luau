local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared.Rules)
local World = require(script.Parent.World)
local ProgressStore = require(script.Parent.ProgressStore)
local FriendBonus = require(script.Parent.FriendBonus)
local DroneService = require(script.Parent.DroneService)

local AUTOSAVE_INTERVAL = 60

local function create(className, name, parent, value)
	local instance = Instance.new(className)
	instance.Name = name
	if value ~= nil then
		instance.Value = value
	end
	instance.Parent = parent
	return instance
end

local sweep = create("RemoteEvent", "Sweep", shared)
local notify = create("RemoteEvent", "Notify", shared)
local zones, depot, toolShop, packShop, rebirthStation, spawn, droneShop = World.build(Rules.TileSize, Rules.Zones, Rules.RebirthBonus)
local cleanedTiles = create("IntValue", "CleanedTiles", shared, 0)
local totalTiles = 0
for _, zone in zones do
	totalTiles += #zone.tiles
end
create("IntValue", "TotalTiles", shared, totalTiles)
local players = {}
local loading = {}
local serverClosing = false

local vec = Vector3.new
local rgb = Color3.fromRGB
local plastic = Enum.Material.SmoothPlastic
local metal = Enum.Material.Metal
local neon = Enum.Material.Neon
local cylinder = Enum.PartType.Cylinder
local ball = Enum.PartType.Ball
local forwardCylinder = CFrame.Angles(0, math.pi / 2, 0)

local toolModels = {
	{
		handle = vec(0.18, 0.18, 1.5), color = rgb(114, 242, 226),
		head = {
			{ "Bristles", vec(0, -0.12, 0), vec(0.35, 0.3, 0.55), rgb(255, 200, 102), plastic },
		},
	},
	{
		handle = vec(0.28, 0.28, 3.5), color = rgb(229, 169, 80),
		head = {
			{ "Broom block", vec(0, 0, 0), vec(1.4, 0.25, 0.6), rgb(220, 115, 54), plastic },
			{ "Bristles", vec(0, -0.23, 0), vec(1.3, 0.32, 0.55), rgb(255, 213, 133), plastic },
		},
	},
	{
		handle = vec(0.32, 0.32, 3.4), color = rgb(86, 146, 195),
		head = {
			{ "Vacuum nozzle", vec(0, -0.18, -0.2), vec(1.75, 0.5, 0.95), rgb(66, 109, 159), metal },
			{ "Dust tank", vec(0, 0.23, 0.55), vec(1.25, 0.6, 0.6), rgb(117, 214, 255), metal, cylinder, forwardCylinder },
		},
	},
	{
		handle = vec(0.3, 0.3, 3.8), color = rgb(218, 105, 123),
		head = {
			{ "Magnet bridge", vec(0, 0, 0), vec(1.65, 0.38, 0.4), rgb(151, 50, 74), metal },
			{ "North pole", vec(-0.66, 0, -0.41), vec(0.36, 0.38, 0.72), rgb(255, 101, 139), neon },
			{ "South pole", vec(0.66, 0, -0.41), vec(0.36, 0.38, 0.72), rgb(90, 157, 255), neon },
		},
	},
	{
		handle = vec(0.28, 0.28, 4), color = rgb(145, 100, 215),
		head = {
			{ "Plasma housing", vec(0, 0, 0), vec(2.05, 0.35, 0.5), rgb(89, 54, 144), metal },
			{ "Plasma blade", vec(0, -0.23, -0.08), vec(2.2, 0.19, 0.41), rgb(203, 140, 255), neon },
		},
	},
	{
		handle = vec(0.4, 0.4, 4.15), color = rgb(111, 153, 96),
		head = {
			{ "Textured roller", vec(0, -0.15, -0.16), vec(2.05, 0.85, 0.85), rgb(94, 122, 82), Enum.Material.DiamondPlate, cylinder },
			{ "Roller band", vec(0, -0.15, -0.16), vec(0.21, 0.9, 0.9), rgb(183, 255, 123), neon, cylinder },
		},
	},
	{
		handle = vec(0.35, 0.35, 4.55), color = rgb(103, 205, 210),
		head = {
			{ "Ion cylinder", vec(0, 0, 0), vec(2.45, 0.46, 0.46), rgb(67, 135, 156), metal, cylinder },
			{ "Ion core", vec(0, 0.1, -0.2), vec(0.66, 0.66, 0.66), rgb(147, 255, 238), neon, ball },
			{ "Left emitter", vec(-1.03, 0, -0.35), vec(0.85, 0.3, 0.3), rgb(120, 255, 222), neon, cylinder, forwardCylinder },
			{ "Right emitter", vec(1.03, 0, -0.35), vec(0.85, 0.3, 0.3), rgb(120, 255, 222), neon, cylinder, forwardCylinder },
		},
	},
}

assert(#toolModels == #Rules.Tools, "Each tool tier needs a model")

local function toolPart(tool, name, position, size, color, material)
	local part = create("Part", name, tool)
	part.Size = size
	part.CFrame = position
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanTouch = false
	part.Massless = true
	return part
end

local function giveSweeper(player, state, character)
	local backpack = player:WaitForChild("Backpack")
	if players[player] ~= state or state.closing or player.Character ~= character then
		return
	end

	local previous = state.sweeper
	local wasEquipped = previous and previous.Parent == character
	if previous then
		previous:Destroy()
	end

	local sweeper = Instance.new("Tool")
	local level = state.toolLevel.Value
	local model = toolModels[level]
	sweeper.Name = Rules.Tools[level].name
	sweeper.ToolTip = "Equip and hold to sweep the lunar field"
	sweeper.CanBeDropped = false
	sweeper:SetAttribute("MoonSweeper", true)
	local handle = toolPart(sweeper, "Handle", CFrame.new(), model.handle, model.color, plastic)
	local headOrigin = CFrame.new(0, 0, -model.handle.Z / 2)
	for _, detail in model.head do
		local name, offset, size, color, material, shape, rotation = table.unpack(detail)
		local head = toolPart(sweeper, name, headOrigin * CFrame.new(offset) * (rotation or CFrame.identity), size, color, material)
		head.Shape = shape or Enum.PartType.Block
		local weld = create("WeldConstraint", "Tool weld", head)
		weld.Part0 = handle
		weld.Part1 = head
	end
	state.sweeper = sweeper
	sweeper.Parent = backpack
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if wasEquipped and humanoid then
		humanoid:EquipTool(sweeper)
	end
end

local function addPlayer(player)
	if serverClosing or players[player] or loading[player] then
		return
	end

	player.RespawnLocation = spawn
	loading[player] = true
	local session = ProgressStore.load(player.UserId)
	local stillJoining = loading[player]
	loading[player] = nil
	if not stillJoining or serverClosing or player.Parent ~= Players then
		return
	end

	local profile = session and session.saved
	local stats = create("Folder", "leaderstats", player)
	local inventory = create("Folder", "MoonInventory", player)
	local state = {
		credits = create("IntValue", "Credits", stats, profile and profile.credits or 0),
		dust = create("IntValue", "Dust", stats, 0),
		rebirths = create("IntValue", "Rebirths", stats, profile and profile.rebirths or 0),
		cargoValue = 0,
		toolLevel = create("IntValue", "ToolLevel", inventory, profile and profile.toolLevel or 1),
		packLevel = create("IntValue", "PackLevel", inventory, profile and profile.packLevel or 1),
		lastSweep = -math.huge,
		session = session,
	}
	players[player] = state
	player.CharacterAdded:Connect(function(character)
		giveSweeper(player, state, character)
	end)
	if player.Character then
		giveSweeper(player, state, player.Character)
	end
end

local function saveProgress(state)
	state.saving = true
	local function saveSnapshot()
		return ProgressStore.save(state.session, state.credits.Value, state.toolLevel.Value, state.packLevel.Value, state.rebirths.Value)
	end
	local result = saveSnapshot()
	if result == "behind" then
		result = saveSnapshot()
	end
	if result == "conflict" then
		state.session = nil
	end
	state.saving = false
end

local function closePlayer(player)
	loading[player] = nil
	local state = players[player]
	if not state or state.closing then
		return
	end
	state.closing = true
	while state.saving do
		task.wait()
	end
	if state.session then
		saveProgress(state)
	end
	players[player] = nil
end

local function livingRoot(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root then
		return root
	end
	return nil
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(closePlayer)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end

task.spawn(function()
	while not serverClosing do
		task.wait(AUTOSAVE_INTERVAL)
		if serverClosing then
			break
		end
		for _, state in players do
			if state.session and not state.closing and not state.saving then
				task.spawn(saveProgress, state)
			end
		end
	end
end)

game:BindToClose(function()
	serverClosing = true
	local deadline = os.clock() + 25
	for player in players do
		task.defer(closePlayer, player)
	end
	while next(players) and os.clock() < deadline do
		task.wait()
	end
	if next(players) then
		warn("Moon Sweepers: shutdown timed out while saving progression.")
	end
end)

local function broadcast(message)
	notify:FireAllClients(message)
end

local function restartField(zone)
	for _, tile in zone.tiles do
		tile.remaining = tile.original
		World.paint(tile)
	end
	cleanedTiles.Value -= zone.cleaned
	zone.cleaned = 0
	broadcast(zone.definition.name:upper() .. "  /  FRESH DUST DETECTED")
end

local function notifyLocked(player, zone)
	local definition = zone.definition
	notify:FireClient(player, string.format("%s LOCKED  /  TOOL LEVEL %d REQUIRED", definition.name:upper(), definition.requiredTool))
end

local function moveThroughAirlock(player, root, destination)
	player.Character:PivotTo(destination)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function collectNearby(state, zone, flat, target, sweeper)
	local dust = state.dust.Value
	local capacity = Rules.Packs[state.packLevel.Value].capacity
	if dust >= capacity or zone.cleaned == #zone.tiles then
		return
	end

	local candidates = {}
	for _, tile in zone.tiles do
		if tile.remaining > 0 then
			local p = tile.part.Position
			local center = Vector3.new(p.X, 0, p.Z)
			if (center - flat).Magnitude <= sweeper.reach then
				table.insert(candidates, { tile = tile, distance = (center - target).Magnitude })
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.distance < b.distance
	end)

	local cleaned = 0
	local firstHit
	for i = 1, math.min(sweeper.tiles, #candidates) do
		local tile = candidates[i].tile
		local collected = Rules.collect(dust, capacity, tile.remaining)
		if collected == 0 then
			break
		end
		dust += collected
		state.cargoValue += Rules.sale(collected, zone.definition.dustValue)
		tile.remaining -= collected
		firstHit = firstHit or tile.part.Position
		World.paint(tile)
		if tile.remaining == 0 then
			cleaned += 1
		end
	end
	state.dust.Value = dust
	if cleaned > 0 then
		zone.cleaned += cleaned
		cleanedTiles.Value += cleaned
		if zone.cleaned == #zone.tiles then
			broadcast(zone.definition.name:upper() .. " CLEAN  /  NEW DUST IN 12 SECONDS")
			task.delay(12, restartField, zone)
		end
	end
	return firstHit
end

local function getPilot(player)
	local state = players[player]
	if not serverClosing and state and not state.closing then
		return livingRoot(player), state
	end
	return nil, nil
end

sweep.OnServerEvent:Connect(function(player)
	local root, state = getPilot(player)
	if not root or not state.sweeper or state.sweeper.Parent ~= player.Character then
		return
	end

	local now = os.clock()
	if now - state.lastSweep < Rules.SweepInterval then
		return
	end
	state.lastSweep = now

	local position = root.Position
	if math.abs(position.Y) > 9 then
		return
	end
	local zone = World.findZone(zones, position)
	if not zone then
		return
	end
	local level = state.toolLevel.Value
	if not Rules.canEnterZone(level, zone.definition) then
		moveThroughAirlock(player, root, zone.returnPoint)
		notifyLocked(player, zone)
		return
	end
	local flat = Vector3.new(position.X, 0, position.Z)
	local facing = root.CFrame.LookVector
	local target = flat + Vector3.new(facing.X, 0, facing.Z) * 4
	local hit = collectNearby(state, zone, flat, target, Rules.Tools[level])
	if hit then
		sweep:FireClient(player, hit)
	end
end)

local recallDrone = DroneService.start(shared, droneShop, getPilot, function(state, flat, target, sweeper, root)
	local zone = World.findZone(zones, root.Position)
	if zone and Rules.canEnterZone(state.toolLevel.Value, zone.definition) and World.findZone(zones, flat) == zone then
		return collectNearby(state, zone, flat, target, sweeper)
	end
end)

local function nearPrompt(root, prompt)
	return (root.Position - prompt.Parent.Position).Magnitude <= prompt.MaxActivationDistance + 1
end

local function onStation(prompt, action)
	prompt.Triggered:Connect(function(player)
		local state = players[player]
		local root = livingRoot(player)
		if not serverClosing and state and not state.closing and root and nearPrompt(root, prompt) then
			action(player, state, root)
		end
	end)
end

for _, zone in zones do
	if zone.entry then
		onStation(zone.entry, function(player, state, root)
			if not Rules.canEnterZone(state.toolLevel.Value, zone.definition) then
				notifyLocked(player, zone)
				return
			end
			moveThroughAirlock(player, root, zone.arrival)
		end)
		onStation(zone.exit, function(player, _, root)
			moveThroughAirlock(player, root, zone.returnPoint)
		end)
	end
end

onStation(depot, function(player, state)
	if state.checkingSale then
		return
	end
	if state.dust.Value == 0 then
		notify:FireClient(player, "DEPOT  /  NO DUST TO SELL")
		return
	end
	state.checkingSale = true
	local friendCount = FriendBonus.count(player)
	state.checkingSale = false
	local root, currentState = getPilot(player)
	if currentState ~= state or not root or not nearPrompt(root, depot) or state.dust.Value == 0 then
		return
	end
	local friendBonus = Rules.friendBonusPercent(friendCount)
	local income = Rules.salePayout(state.cargoValue, state.rebirths.Value, friendCount)
	state.cargoValue = 0
	state.dust.Value = 0
	state.credits.Value += income
	local message = string.format("SHIPMENT SENT  /  +%d CR", income)
	if friendBonus > 0 then
		message ..= string.format("  /  FRIEND BONUS +%d%%", friendBonus)
	end
	notify:FireClient(player, message, "sale", income, depot.Parent.Position, friendBonus)
end)

local function upgrade(player, state, level, upgrades, label)
	local newLevel, credits, reason = Rules.purchase(level.Value, state.credits.Value, upgrades)
	if reason then
		notify:FireClient(player, label .. "  /  " .. reason)
		return false
	end
	level.Value = newLevel
	state.credits.Value = credits
	notify:FireClient(player, string.format("%s  /  LEVEL %d INSTALLED", label, newLevel), "upgrade")
	return true
end

onStation(toolShop, function(player, state)
	if upgrade(player, state, state.toolLevel, Rules.Tools, "SWEEPER") then
		giveSweeper(player, state, player.Character)
	end
end)

onStation(packShop, function(player, state)
	upgrade(player, state, state.packLevel, Rules.Packs, "BACKPACK")
end)

onStation(rebirthStation, function(player, state)
	local reset = Rules.rebirth(state.toolLevel.Value, state.rebirths.Value)
	if not reset then
		notify:FireClient(player, "REBIRTH LOCKED  /  UPGRADE YOUR TOOL TO MAX")
		return
	end

	state.credits.Value = reset.credits
	state.dust.Value = reset.dust
	state.cargoValue = reset.cargoValue
	state.toolLevel.Value = reset.toolLevel
	state.packLevel.Value = reset.packLevel
	state.rebirths.Value = reset.rebirths
	recallDrone(player)
	giveSweeper(player, state, player.Character)
	local bonus = (Rules.rebirthMultiplier(reset.rebirths) - 1) * 100
	notify:FireClient(player, string.format("REBIRTH %d COMPLETE  /  +%d%% BASE SALES", reset.rebirths, bonus))
end)
