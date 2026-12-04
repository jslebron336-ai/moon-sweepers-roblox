local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared.Rules)
local World = require(script.Parent.World)
local ProgressStore = require(script.Parent.ProgressStore)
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
local tiles, depot, toolShop, packShop, spawn, droneShop = World.build(Rules.TileSize)
local cleanedTiles = create("IntValue", "CleanedTiles", shared, 0)
create("IntValue", "TotalTiles", shared, #tiles)
local players = {}
local loading = {}
local serverClosing = false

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
	sweeper.Name = Rules.Tools[level].name
	sweeper.ToolTip = "Equip and hold to sweep the lunar field"
	sweeper.CanBeDropped = false
	sweeper:SetAttribute("MoonSweeper", true)
	local size = level == 1 and Vector3.new(0.18, 0.18, 1.5) or Vector3.new(0.28, 0.28, 3.5)
	local handle = toolPart(sweeper, "Handle", CFrame.new(), size, Color3.fromRGB(114, 242, 226), Enum.Material.SmoothPlastic)
	local head = toolPart(sweeper, "Brush head", CFrame.new(0, -0.12, -size.Z / 2),
		Vector3.new(({0.35, 1.2, 1.8})[level], 0.3, 0.55), Color3.fromRGB(255, 200, 102), Enum.Material.SmoothPlastic)
	local weld = create("WeldConstraint", "Brush weld", head)
	weld.Part0 = handle
	weld.Part1 = head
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
	local result = ProgressStore.save(state.session, state.credits.Value, state.toolLevel.Value, state.packLevel.Value)
	if result == "behind" then
		result = ProgressStore.save(state.session, state.credits.Value, state.toolLevel.Value, state.packLevel.Value)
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

local function restartField()
	for _, tile in tiles do
		tile.remaining = tile.original
		World.paint(tile)
	end
	cleanedTiles.Value = 0
	broadcast("FRESH DUST DETECTED  /  FIELD REOPENED")
end

local function collectNearby(state, flat, target, sweeper)
	local dust = state.dust.Value
	local capacity = Rules.Packs[state.packLevel.Value].capacity
	if dust >= capacity or cleanedTiles.Value == #tiles then
		return
	end

	local candidates = {}
	for _, tile in tiles do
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
		tile.remaining -= collected
		firstHit = firstHit or tile.part.Position
		World.paint(tile)
		if tile.remaining == 0 then
			cleaned += 1
		end
	end
	state.dust.Value = dust
	if cleaned > 0 then
		cleanedTiles.Value += cleaned
		if cleanedTiles.Value == #tiles then
			broadcast("SECTOR CLEAN  /  NEW DUST IN 12 SECONDS")
			task.delay(12, restartField)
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
	local flat = Vector3.new(position.X, 0, position.Z)
	local facing = root.CFrame.LookVector
	local target = flat + Vector3.new(facing.X, 0, facing.Z) * 4
	collectNearby(state, flat, target, Rules.Tools[state.toolLevel.Value])
end)

DroneService.start(shared, droneShop, getPilot, collectNearby)

local function onStation(prompt, action)
	prompt.Triggered:Connect(function(player)
		local state = players[player]
		local root = livingRoot(player)
		if not serverClosing and state and not state.closing and root
			and (root.Position - prompt.Parent.Position).Magnitude <= prompt.MaxActivationDistance + 1 then
			action(player, state)
		end
	end)
end

onStation(depot, function(player, state)
	if state.dust.Value == 0 then
		notify:FireClient(player, "DEPOT  /  NO DUST TO SELL")
		return
	end
	local income = Rules.sale(state.dust.Value)
	state.dust.Value = 0
	state.credits.Value += income
	notify:FireClient(player, string.format("SHIPMENT SENT  /  +%d CR", income))
end)

local function upgrade(player, state, level, upgrades, label)
	local newLevel, credits, reason = Rules.purchase(level.Value, state.credits.Value, upgrades)
	if reason then
		notify:FireClient(player, label .. "  /  " .. reason)
		return false
	end
	level.Value = newLevel
	state.credits.Value = credits
	notify:FireClient(player, string.format("%s  /  LEVEL %d INSTALLED", label, newLevel))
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
