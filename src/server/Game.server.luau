local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared.Rules)
local UpgradeTree = require(shared.UpgradeTree)
local Passes = require(shared.Passes)
local PassService = require(script.Parent.PassService)
local CameraConfig = require(shared.CameraConfig)
local SweepPattern = require(shared.SweepPattern)
local Onboarding = require(shared.Onboarding)
local Guidance = require(shared.ProgressionGuidance)
local Settings = require(shared.MissionSettings)
local OutpostLayout = require(shared.OutpostLayout)
local MapData = require(shared.MoonMapData)
local Meta = require(shared.LunarMeta)
local playerLocale = require(shared.PlayerLocale)
local World = require(script.Parent.World)
local ProgressStore = require(script.Parent.ProgressStore)
local SaveData = require(script.Parent.SaveData)
local FriendBonus = require(script.Parent.FriendBonus)
local DroneService = require(script.Parent.DroneService)
local MissionCalendar = require(script.Parent.MissionCalendar)
local DepotSale = require(script.Parent.DepotSale)
local BuildService = require(script.Parent.BuildService)
local MoonParty = require(script.Parent.MoonParty)
local Moon = require(shared.PersistentMoon)
local Grid = require(shared.TileGrid)
local MoonAnalytics = require(script.Parent.MoonAnalytics)
local LunarMetaStore = require(script.Parent.LunarMetaStore)
local FeatureFlags = require(script.Parent.FeatureFlags)
local FleetFunding = require(script.Parent.FleetFunding)
local Fleet = require(shared.Fleet)
local Factory = require(shared.Factory)

local AUTOSAVE_INTERVAL = 60
local analytics = MoonAnalytics.start(AnalyticsService, not RunService:IsStudio(), game.PlaceVersion)
local gameplay = Enum.AnalyticsEconomyTransactionType.Gameplay
local shop = Enum.AnalyticsEconomyTransactionType.Shop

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
local cameraPreference = create("RemoteEvent", "CameraPreference", shared)
local guidanceAction = create("RemoteEvent", "GuidanceAction", shared)
local skipOnboarding = create("RemoteEvent", "SkipOnboarding", shared)
local upgradeShop = create("RemoteEvent", "UpgradeShop", shared)
local freshMoon = create("RemoteEvent", "FreshMoon", shared)
local metaEnabled = FeatureFlags.enabled(workspace:GetAttribute("MoonMetaEnabled"))
local metaStore = if metaEnabled then LunarMetaStore.open(Meta) else nil
local metaAction = if metaEnabled then create("RemoteEvent", "LunarMetaAction", shared) else nil
shared:SetAttribute("MoonMetaEnabled", metaEnabled)
local fleetEnabled = FeatureFlags.enabled(workspace:GetAttribute("MoonFleetEnabled"))
shared:SetAttribute("MoonFleetEnabled", fleetEnabled)
local factoryEnabled = FeatureFlags.enabled(workspace:GetAttribute("MoonFactoryEnabled"))
shared:SetAttribute("MoonFactoryEnabled", factoryEnabled)
local missions = MissionCalendar.start(shared)
local zones, depot, toolShop, packShop, rebirthStation, spawn, droneShop, metaStation =
	World.build(Rules.TileSize, Rules.Zones, Rules.RebirthBonus, metaEnabled, fleetEnabled, factoryEnabled)
local safeGround = CFrame.new(0, Rules.PlayableGroundY + 4, OutpostLayout.entryZ + 12)
shared:SetAttribute("GuideSweep", zones[1].tiles[math.ceil(Rules.Zones[1].columns / 2)].position + Vector3.new(0, 0.8, 0))
shared:SetAttribute("GuideSell", Vector3.new(0, depot.Parent.Position.Y, OutpostLayout.depotApproachZ))
shared:SetAttribute("GuideUpgrade", toolShop.Parent.Position)
shared:SetAttribute("GuideBackpack", packShop.Parent.Position)
shared:SetAttribute("UpgradeTerminal", toolShop.Parent.CFrame)
shared:SetAttribute("BackpackTerminal", packShop.Parent.CFrame)
shared:SetAttribute("GuideDrone", droneShop.Parent.Position)
shared:SetAttribute("GuideGlacier", zones[2].entry.Parent.Position)
shared:SetAttribute("GuideRebirth", rebirthStation.Parent.Position)
if metaStation then shared:SetAttribute("GuideArchive", metaStation.Parent.Position) end
local cleanedTiles = create("IntValue", "CleanedTiles", shared, 0)
local zoneProgress = create("Folder", "ZoneProgress", shared)
local totalTiles = 0
for index, zone in zones do
	totalTiles += #zone.tiles
	zone.index = index
	zone.progress = create("IntValue", tostring(index), nil, 0)
	zone.progress:SetAttribute("Total", #zone.tiles)
	zone.progress:SetAttribute("MapCells", MapData.encode(zone.tiles))
	local mapDepot = if zone.exit then zone.exit.Parent.Position else depot.Parent.Position
	local padding = Rules.TileSize / 2
	zone.progress:SetAttribute("MapMin", Vector2.new(math.min(zone.minX, mapDepot.X - padding), math.min(zone.minZ, mapDepot.Z - padding)))
	zone.progress:SetAttribute("MapMax", Vector2.new(math.max(zone.maxX, mapDepot.X + padding), math.max(zone.maxZ, mapDepot.Z + padding)))
	zone.progress:SetAttribute("MapDepot", mapDepot)
	if zone.entry then zone.progress:SetAttribute("EntryGate", zone.entry.Parent.Position) end
	zone.progress.Parent = zoneProgress
end
create("IntValue", "TotalTiles", shared, totalTiles)
local players = {}
local loading = {}
local moonOwner
local applyMoon
shared:SetAttribute("PersistentMoon", MoonParty.reserved)
shared:SetAttribute("MoonReady", not MoonParty.reserved)
local serverClosing = false
local buildService
local factoryService
local cancelFleetFunding
local autoSellCargo

local function passFactor(state, key)
	return if state.player:GetAttribute("MoonPass_" .. key) then Passes.multiplier(key) else 1
end

local function earnCredits(state, amount)
	local income = amount * passFactor(state, "cash")
	state.credits.Value += income
	return income
end

local function effect(state, stat)
	return if state.meta and state.meta.record then Meta.effect(state.meta.record, stat) else 0
end

local function syncMeta(state)
	local session, player = state.meta, state.player
	local profile = session.record
	if not profile then return end
	local earned = Meta.shardsFor(profile.tiles, session.earned - session.saved)
	player:SetAttribute("MoonShards", profile.shards + earned)
	for _, item in Meta.Balance.upgrades do
		player:SetAttribute("MoonMetaLevel_" .. item.stat, profile.levels[item.stat] or 0)
		player:SetAttribute("MoonMetaEffect_" .. item.stat, Meta.effect(profile, item.stat))
	end
	player:SetAttribute("MoonClassesUnlocked", profile.unlocked)
	player:SetAttribute("MoonClassEquipped", profile.equipped)
end

local function runBonus(state, id)
	return UpgradeTree.bonus(id, state.runUpgrades[id])
end

local function applyWalkSpeed(state)
	local humanoid = state.humanoid
	if humanoid then
		local bonus = state.baseSpeed * (UpgradeTree.walkSpeedFactor(state.runUpgrades.speed, effect(state, "speed"), passFactor(state, "legs")) - 1)
		humanoid.WalkSpeed += bonus - state.walkSpeedBonus
		state.walkSpeedBonus = bonus
	end
end

local function capacity(state)
	if state.player:GetAttribute("MoonInfiniteCanister") then return math.huge end
	return Meta.capacity(Rules.Packs[state.packLevel.Value].capacity, effect(state, "capacity"))
end

local function setGuideTile(state, tile)
	state.guideTile = tile
	state.player:SetAttribute("MoonTileTarget", if tile then tile.position + Vector3.new(0, Rules.PlayableGroundY, 0) else nil)
	state.player:SetAttribute("MoonTilePercent", if tile then Rules.tilePercent(tile.remaining, tile.original) else nil)
end

local function retargetGuideTile(state, zone)
	setGuideTile(state, Onboarding.dirtyTile(zone.tiles, if state.guideTile then state.guideTile.position
		else shared:GetAttribute("GuideSweep")))
end

local vec = Vector3.new
local rgb = Color3.fromRGB
local plastic = Enum.Material.SmoothPlastic
local metal = Enum.Material.Metal
local neon = Enum.Material.Neon
local cylinder = Enum.PartType.Cylinder
local ball = Enum.PartType.Ball
local forwardCylinder = CFrame.Angles(0, math.pi / 2, 0)
local rubber = Enum.Material.Rubber
local graphite = rgb(47, 48, 51)
local steel = rgb(138, 145, 151)

local toolModels = {
	{
		handle = vec(0.21, 0.21, 1.7), color = rgb(255, 242, 221),
		bristles = { 3, 4, 0.33, 0.54, 0.21, -0.17, 0, rgb(129, 219, 248) },
		head = {
			{ "Brush back", vec(0, 0, -0.05), vec(0.42, 0.16, 0.68), rgb(255, 252, 240), plastic },
			{ "Brush inset", vec(0, 0.09, -0.05), vec(0.24, 0.04, 0.43), rgb(255, 143, 49), neon },
		},
	},
	{
		handle = vec(0.28, 0.28, 3.5), color = rgb(229, 169, 80),
		bristles = { 7, 3, 1.27, 0.48, 0.26, -0.24, 0, rgb(181, 156, 114) },
		head = {
			{ "Broom block", vec(0, 0, 0), vec(1.4, 0.25, 0.6), rgb(220, 115, 54), plastic },
			{ "Brush ferrule", vec(0, 0.15, 0.01), vec(0.47, 0.24, 0.47), steel, metal },
		},
	},
	{
		handle = vec(0.32, 0.32, 3.4), color = rgb(86, 146, 195),
		bristles = { 8, 1, 1.6, 0.18, 0.13, -0.44, -0.63, graphite },
		head = {
			{ "Vacuum nozzle", vec(0, -0.18, -0.2), vec(1.75, 0.5, 0.95), rgb(66, 109, 159), metal },
			{ "Dust tank", vec(0, 0.23, 0.55), vec(1.25, 0.6, 0.6), rgb(117, 214, 255), metal, cylinder, forwardCylinder },
			{ "Tank band", vec(0, 0.23, 0.38), vec(0.14, 0.66, 0.66), steel, metal, cylinder, forwardCylinder },
			{ "Intake lip", vec(0, -0.34, -0.65), vec(1.74, 0.14, 0.1), graphite, rubber },
		},
	},
	{
		handle = vec(0.3, 0.3, 3.8), color = rgb(218, 105, 123),
		head = {
			{ "Magnet bridge", vec(0, 0, 0), vec(1.65, 0.38, 0.4), rgb(151, 50, 74), metal },
			{ "North pole", vec(-0.66, 0, -0.41), vec(0.36, 0.38, 0.72), rgb(190, 85, 111), metal },
			{ "South pole", vec(0.66, 0, -0.41), vec(0.36, 0.38, 0.72), rgb(86, 130, 176), metal },
			{ "North shoe", vec(-0.66, -0.08, -0.77), vec(0.39, 0.25, 0.14), steel, metal },
			{ "South shoe", vec(0.66, -0.08, -0.77), vec(0.39, 0.25, 0.14), steel, metal },
			{ "Rake collar", vec(0, 0.07, 0.16), vec(0.53, 0.42, 0.3), graphite, metal },
		},
	},
	{
		handle = vec(0.28, 0.28, 4), color = rgb(145, 100, 215),
		bristles = { 10, 1, 1.97, 0.16, 0.13, -0.34, -0.23, rgb(108, 88, 130) },
		head = {
			{ "Plasma housing", vec(0, 0, 0), vec(2.05, 0.35, 0.5), rgb(89, 54, 144), metal },
			{ "Plasma rail", vec(0, -0.22, -0.08), vec(2.07, 0.13, 0.32), graphite, metal },
			{ "Plasma edge", vec(0, -0.25, -0.25), vec(1.94, 0.06, 0.05), rgb(203, 140, 255), neon },
		},
	},
	{
		handle = vec(0.4, 0.4, 4.15), color = rgb(111, 153, 96),
		head = {
			{ "Textured roller", vec(0, -0.15, -0.16), vec(2.05, 0.85, 0.85), rgb(94, 122, 82), Enum.Material.DiamondPlate, cylinder },
			{ "Roller band", vec(0, -0.15, -0.16), vec(0.21, 0.9, 0.9), rgb(183, 255, 123), neon, cylinder },
			{ "Axle cap", vec(-1.06, -0.15, -0.16), vec(0.19, 0.55, 0.55), steel, metal, cylinder },
			{ "Axle cap", vec(1.06, -0.15, -0.16), vec(0.19, 0.55, 0.55), steel, metal, cylinder },
			{ "Roller guard", vec(0, 0.29, -0.16), vec(1.94, 0.12, 0.56), graphite, metal },
		},
	},
	{
		handle = vec(0.35, 0.35, 4.55), color = rgb(103, 205, 210),
		head = {
			{ "Ion cylinder", vec(0, 0, 0), vec(2.45, 0.46, 0.46), rgb(67, 135, 156), metal, cylinder },
			{ "Ion core", vec(0, 0.1, -0.2), vec(0.66, 0.66, 0.66), rgb(147, 255, 238), neon, ball },
			{ "Left emitter", vec(-1.03, 0, -0.35), vec(0.85, 0.34, 0.34), graphite, metal, cylinder, forwardCylinder },
			{ "Right emitter", vec(1.03, 0, -0.35), vec(0.85, 0.34, 0.34), graphite, metal, cylinder, forwardCylinder },
			{ "Left emitter tip", vec(-1.03, 0, -0.76), vec(0.12, 0.23, 0.23), rgb(120, 255, 222), neon, cylinder, forwardCylinder },
			{ "Right emitter tip", vec(1.03, 0, -0.76), vec(0.12, 0.23, 0.23), rgb(120, 255, 222), neon, cylinder, forwardCylinder },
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
	local config = Rules.Tools[level]
	local T = playerLocale(player)
	sweeper.Name = T(config.name)
	local pattern = config.pattern
	sweeper.ToolTip = T(if pattern == "Fan" then "Sweep a fan in front of you"
		elseif pattern == "Pull" then "Equipped vacuum pulls in nearby dust automatically"
		elseif pattern == "Strip" then "Move faster and sweep a wide strip ahead"
		else "Equip and hold to sweep the lunar field")
	sweeper.CanBeDropped = false
	sweeper:SetAttribute("MoonSweeper", true)
	sweeper:SetAttribute("MoonToolLevel", level)
	local modelScale = if level == 1 then 1.5 else 1.18
	local handle = toolPart(sweeper, "Handle", CFrame.new(), model.handle * modelScale, model.color, level <= 2 and plastic or metal)
	local headOrigin = CFrame.new(0, 0, -model.handle.Z / 2)
	local function detailPart(name, frame, size, color, material, shape)
		local detail = toolPart(sweeper, name, CFrame.new(frame.Position * modelScale) * frame.Rotation, size * modelScale, color, material)
		detail.Shape = shape or Enum.PartType.Block
		local weld = create("WeldConstraint", "Tool weld", detail)
		weld.Part0 = handle
		weld.Part1 = detail
	end
	local handleWidth = model.handle.X
	detailPart("Rubber grip", CFrame.new(0, 0, model.handle.Z * 0.22) * forwardCylinder,
		vec(model.handle.Z * 0.37, handleWidth * 1.55, handleWidth * 1.55), if level == 1 then rgb(242, 111, 36) else graphite, rubber, cylinder)
	for _, detail in model.head do
		local name, offset, size, color, material, shape, rotation = table.unpack(detail)
		detailPart(name, headOrigin * CFrame.new(offset) * (rotation or CFrame.identity), size, color, material, shape)
	end
	if model.bristles then
		local columns, rows, width, depth, length, y, z, color = table.unpack(model.bristles)
		local tuftWidth, tuftDepth = width / columns, depth / rows
		for column = 1, columns do
			for row = 1, rows do
				local offset = CFrame.new((column - (columns + 1) / 2) * tuftWidth, y, z + (row - (rows + 1) / 2) * tuftDepth)
				detailPart("Bristle tuft", headOrigin * offset, vec(tuftWidth * 0.72, length, tuftDepth * 0.72), color, plastic)
			end
		end
	end
	state.sweeper = sweeper
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local bonus = config.speedBonus
	if humanoid and bonus then
		local applied = false
		local function updateSpeed(equipped)
			if applied ~= equipped then
				applied = equipped
				humanoid.WalkSpeed += if equipped then bonus else -bonus
			end
		end
		sweeper:GetPropertyChangedSignal("Parent"):Connect(function()
			updateSpeed(sweeper.Parent == character)
		end)
		sweeper.Destroying:Connect(function()
			updateSpeed(false)
		end)
	end
	sweeper.Parent = backpack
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
	local slot, hostId = MoonParty.arrive(player)
	if not slot then
		loading[player] = nil
		player:Kick(playerLocale(player)("This party is unavailable. Rejoin from the game page."))
		return
	end
	if hostId == player.UserId and moonOwner and players[moonOwner.player] then
		loading[player] = nil
		player:Kick(playerLocale(player)("Your moon is still saving. Please rejoin."))
		return
	end
	local session = ProgressStore.load(player.UserId, slot)
	if hostId == player.UserId and not session then
		loading[player] = nil
		player:Kick(playerLocale(player)("Your moon could not load. Please rejoin."))
		return
	end
	local meta = metaStore and metaStore.load(player)
	if meta and not meta.record then
		warn("Moon Sweepers: Lunar Meta could not load; retaining tile awards for retry.")
	end
	local stillJoining = loading[player]
	loading[player] = nil
	if not stillJoining or serverClosing or player.Parent ~= Players then
		return
	end

	local profile = session and session.saved
	local builds = {}
	if profile then
		for _, build in profile.builds do
			table.insert(builds, SaveData.copyBuild(build))
		end
	end
	local stats = create("Folder", "leaderstats", player)
	local inventory = create("Folder", "MoonInventory", player)
	local state = {
		player = player,
		credits = create("IntValue", "Credits", stats, profile and profile.credits or 0),
		dust = create("IntValue", "Dust", stats, 0),
		rebirths = create("IntValue", "Rebirths", stats, profile and profile.rebirths or 0),
		cargoValue = 0,
		builds = builds,
		factorySalvage = Factory.copySalvage(profile and profile.factorySalvage),
		cameraMode = profile and profile.cameraMode,
		guidance = Guidance.preferences(profile and profile.guidance),
		runUpgrades = UpgradeTree.levels(profile and profile.runUpgrades),
		onboardingSkipped = profile and profile.onboardingSkipped == true,
		onboardingMilestones = profile and profile.onboardingMilestones or 0,
		toolLevel = create("IntValue", "ToolLevel", inventory, profile and profile.toolLevel or 1),
		packLevel = create("IntValue", "PackLevel", inventory, profile and profile.packLevel or 1),
		lastSweep = -math.huge,
		session = session,
		moonEpoch = profile and profile.moonEpoch,
		moonSlot = if hostId == player.UserId then slot else nil,
		meta = meta,
	}
	players[player] = state
	for id, level in state.runUpgrades do player:SetAttribute("MoonRunUpgrade_" .. id, level) end
	player:GetAttributeChangedSignal("MoonPass_legs"):Connect(function() applyWalkSpeed(state) end)
	player:GetAttributeChangedSignal("MoonPass_autoSell"):Connect(function()
		if autoSellCargo then autoSellCargo(state) end
	end)
	PassService.attach(player, state.moonSlot, state.moonEpoch or 0, function()
		notify:FireClient(player, playerLocale(player)("Your one-moon credit applied. Storage is now unlimited."), "moonCredit")
	end)
	if hostId == player.UserId then
		moonOwner = state
		shared:SetAttribute("MoonHost", hostId)
		applyMoon(profile.moon)
		shared:SetAttribute("MoonReady", true)
	end
	if meta then syncMeta(state) end
	if profile and (profile.revision == "" or bit32.btest(state.onboardingMilestones, MoonAnalytics.stepBit(1))) then
		local observe = analytics.onboarding(player, state.onboardingMilestones)
		state.funnel = function(step)
			local milestones = observe(step)
			state.onboardingMilestones = bit32.bor(state.onboardingMilestones, milestones)
		end
	end
	state.robotPurchased = function(kind, price)
		analytics.economy(state, "Sink", price, shop, kind)
		analytics.event(player, if kind == "Drone" then "drone_deployed" else "machine_built_" .. kind, 1)
		if state.funnel and kind ~= "Catcher" then
			state.funnel(5)
		end
	end
	player:SetAttribute("MoonSlot", slot)
	player:SetAttribute("MoonCameraPreference", state.cameraMode or CameraConfig.DefaultMode)
	player:SetAttribute("MoonGuideMode", state.guidance.guide or "Auto")
	player:SetAttribute("MoonMusicVolume", state.guidance.music)
	player:SetAttribute("MoonSFXVolume", state.guidance.sfx)
	player:SetAttribute("MoonArchiveIntroSeen", state.guidance.archiveSeen)
	player:SetAttribute("MoonRebirthIntroSeen", state.guidance.rebirthSeen)
	buildService.attach(state)
	if factoryService then factoryService.attach(state) end
	local function updateOnboarding()
		local builtSweeper = false
		for _, build in state.builds do
			if build.kind == "Sweeper" then
				builtSweeper = true
				break
			end
		end
		local milestones = state.onboardingMilestones
		player:SetAttribute("MoonFreePackUpgrade", Rules.freePackUpgrade(state.toolLevel.Value, state.packLevel.Value,
			state.rebirths.Value, state.onboardingSkipped))
		local step = if state.onboardingSkipped then "Done" else
			Onboarding.step(state.toolLevel.Value, state.rebirths.Value, state.credits.Value, state.dust.Value,
				Rules.Tools[2].cost, state.packLevel.Value, builtSweeper or bit32.btest(milestones, Onboarding.BuiltSweeper),
				bit32.btest(milestones, Onboarding.DeployedDrone), bit32.btest(milestones, Onboarding.ReachedGlacier),
				bit32.btest(milestones, Onboarding.CleanedTile),
				bit32.btest(milestones, Onboarding.SoldDust) or bit32.btest(milestones, MoonAnalytics.stepBit(3)))
		if step == "Tile" and player:GetAttribute("MoonOnboarding") ~= "Tile" then
			retargetGuideTile(state, zones[1])
		elseif step ~= "Tile" and state.guideTile then
			setGuideTile(state, nil)
		end
		player:SetAttribute("MoonOnboarding", step)
	end
	state.updateOnboarding = updateOnboarding
	state.markOnboarding = function(milestone)
		state.onboardingMilestones = bit32.bor(state.onboardingMilestones, milestone)
		updateOnboarding()
	end
	for _, value in { state.toolLevel, state.packLevel, state.rebirths, state.credits, state.dust } do
		value.Changed:Connect(updateOnboarding)
	end
	player:GetAttributeChangedSignal("DroneDeployed"):Connect(function()
		if player:GetAttribute("DroneDeployed") == true then
			state.markOnboarding(Onboarding.DeployedDrone)
		end
	end)
	updateOnboarding()
	local function onCharacter(character)
		player:SetAttribute("MoonReturnAirlock", nil)
		local humanoid = character:WaitForChild("Humanoid")
		if player.Character ~= character or state.closing then return end
		state.humanoid, state.baseSpeed, state.walkSpeedBonus = humanoid, humanoid.WalkSpeed, 0
		applyWalkSpeed(state)
		giveSweeper(player, state, character)
		BuildService.giveHammer(state, character)
		if state.funnel then
			state.funnel(1)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

local function saveProgress(state)
	state.saving = true
	local function saveSnapshot()
		local moon
		if state == moonOwner then
			moon = table.create(#zones)
			for index, zone in zones do moon[index] = Moon.encode(zone.tiles) end
		else
			moon = state.session.saved.moon
		end
		return ProgressStore.save(state.session, FleetFunding.savedCredits(state), state.toolLevel.Value, state.packLevel.Value,
			state.rebirths.Value, state.builds, state.cameraMode, state.onboardingSkipped == true, state.onboardingMilestones,
			state.factorySalvage, state.guidance, moon, state.moonEpoch, state.runUpgrades)
	end
	local result = saveSnapshot()
	if result == "behind" then
		result = saveSnapshot()
	end
	if result == "conflict" then
		state.session = nil
		if state == moonOwner then
			shared:SetAttribute("MoonReady", false)
			PassService.nextMoon(state.player, nil)
		end
	elseif result == "saved" and state == moonOwner then
		PassService.nextMoon(state.player, state.moonSlot, state.moonEpoch or 0)
	end
	state.saving = false
	return result
end

MoonParty.start(function(player)
	local state = players[player]
	if not state or state.closing or not state.session then
		return nil
	end
	if player:GetAttribute("MoonFleetVehicle") then
		return nil, "Park your vehicle before traveling."
	end
	if state.dust.Value > 0 then
		return nil, "Sell your cargo at the depot before traveling."
	end
	state.traveling = true
	while state.saving and not state.closing do
		task.wait()
	end
	while state.meta and state.meta.busy and not state.closing do task.wait() end
	local function resume()
		state.traveling = nil
	end
	if not state.closing and state.session then
		local ok, result = pcall(saveProgress, state)
		if ok and result == "saved" and not state.closing then
			if not state.meta or state.meta.earned == state.meta.saved or metaStore.flush(state.meta) then
				if not state.closing then return resume end
			end
		end
		state.saving = false
	end
	resume()
	return nil
end)

local function closePlayer(player)
	loading[player] = nil
	local state = players[player]
	if not state or state.closing then
		return
	end
	state.closing = true
	PassService.detach(player)
	if state == moonOwner then shared:SetAttribute("MoonReady", false) end
	if cancelFleetFunding then cancelFleetFunding(state) end
	buildService.detach(state)
	if factoryService then factoryService.detach(state) end
	local metaDone = state.meta == nil
	if not metaDone then
		task.spawn(function()
			while state.meta.busy do task.wait() end
			if not metaStore.close(state.meta) then
				warn("Moon Sweepers: Lunar Meta could not save on exit.")
			end
			metaDone = true
		end)
	end
	while state.saving do
		task.wait()
	end
	if state.session then
		saveProgress(state)
	end
	while not metaDone do task.wait() end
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

task.spawn(function()
	while not serverClosing do
		task.wait(AUTOSAVE_INTERVAL)
		if serverClosing then
			break
		end
		for _, state in players do
			if state.session and not state.closing and not state.traveling and not state.saving then
				task.spawn(saveProgress, state)
			end
			if state.meta and not state.closing and not state.traveling and not state.meta.busy then
				task.spawn(function()
					if metaStore.flush(state.meta) and not state.closing then
						syncMeta(state)
						applyWalkSpeed(state)
					end
				end)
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

local function publishMap(zone)
	if zone.mapPending then return end
	zone.mapPending = true
	task.delay(0.2, function()
		zone.mapPending = false
		zone.progress:SetAttribute("MapCells", MapData.encode(zone.tiles))
	end)
end

applyMoon = function(snapshot)
	local total = 0
	for index, zone in zones do
		local row = snapshot and snapshot[index]
		local clean = 0
		for i, tile in zone.tiles do
			local complete = row and string.byte(row, i) == 49
			tile.remaining = if complete then 0 else tile.original
			if complete then clean += 1 end
		end
		zone.cleaned, zone.progress.Value = clean, clean
		table.clear(zone.contributors)
		total += clean
		publishMap(zone)
	end
	cleanedTiles.Value = total
	for player, state in players do
		if player:GetAttribute("MoonOnboarding") == "Tile" then retargetGuideTile(state, zones[1]) end
	end
end

local function canCleanMoon()
	return not serverClosing and shared:GetAttribute("MoonReady")
		and (not MoonParty.reserved or (moonOwner and not moonOwner.closing and not moonOwner.traveling))
end

freshMoon.OnServerEvent:Connect(function(player)
	local state = players[player]
	if not state or state.closing or state.traveling or not canCleanMoon() or cleanedTiles.Value ~= totalTiles
		or (MoonParty.reserved and (state ~= moonOwner or state.saving)) then
		return
	end
	if state == moonOwner then
		if not PassService.canReset(player) then return end
		state.moonEpoch = (state.moonEpoch or 0) + 1
		PassService.nextMoon(player, nil)
	end
	applyMoon(nil)
	if state == moonOwner then saveProgress(state) end
end)

local function notifyLocked(player, zone)
	local definition = zone.definition
	local T = playerLocale(player)
	notify:FireClient(player, T("%s LOCKED  /  TOOL LEVEL %d REQUIRED", T(definition.name:upper()), definition.requiredTool))
end

local function moveThroughAirlock(player, root, destination)
	player.Character:PivotTo(destination)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function updateFieldProgress(zone, cleaned)
	if cleaned > 0 then
		zone.cleaned += cleaned
		zone.progress.Value = zone.cleaned
		cleanedTiles.Value += cleaned
		if zone.cleaned == #zone.tiles then
			local reward = Rules.zoneCompletionReward(zone.definition)
			for player, state in players do
				if not state.closing and not state.traveling and zone.contributors[player.UserId] then
					local income = earnCredits(state, reward)
					analytics.economy(state, "Source", income, gameplay, "ZoneCompletion")
					analytics.event(player, "zone_cleaned", zone.index)
					local T = playerLocale(player)
					notify:FireClient(player, T("%s cleaned  /  +%d CR", T(zone.definition.name:upper()), income), "zone")
				end
			end
			table.clear(zone.contributors)
		end
		if cleanedTiles.Value == totalTiles then
			local reward
			if moonOwner then
				local state = moonOwner
				reward = earnCredits(state, Moon.completionReward)
				analytics.economy(state, "Source", reward, gameplay, "MoonCompletion")
				task.defer(function()
					if not state.closing and not state.traveling and not state.saving and state.session then
						saveProgress(state)
					end
				end)
			end
			for player in players do
				local T = playerLocale(player)
				local message = if moonOwner and moonOwner.player == player then T("Moon complete! +%d CR", reward)
					else T("Moon complete!")
				notify:FireClient(player, message, "moon")
			end
		end
	end
end

local function clearTileDust(zone, tile, amount)
	tile.remaining = Rules.finishTile(tile.remaining - amount, tile.original)
	for _, state in players do
		if state.guideTile == tile then
			if tile.remaining == 0 then
				retargetGuideTile(state, zone)
			else
				setGuideTile(state, tile)
			end
		end
	end
	return tile.remaining == 0
end

local function awardTiles(state, count)
	if count == 0 then
		return
	end
	local player = state.player
	local shards
	if state.meta then
		local session = state.meta
		if session.record then
			shards = Meta.shardsFor(session.record.tiles + session.earned - session.saved, count)
		end
		session.earned += count
		syncMeta(state)
	end
	local bonus = earnCredits(state, (Rules.EarlyLoop.tileBonus + effect(state, "tileBonus") + runBonus(state, "tileBonus")) * count)
	analytics.economy(state, "Source", bonus, gameplay, "TileCompletion")
	if player:GetAttribute("MoonOnboarding") == "Tile" then
		state.markOnboarding(Onboarding.CleanedTile)
	end
	notify:FireClient(player, "", "tile", bonus, nil, nil, nil, shards)
end

local function collectNearby(state, zone, flat, target, sweeper, width)
	local startingDust = state.dust.Value
	local dust = startingDust
	local capacity = capacity(state)
	if not canCleanMoon() or dust >= capacity or zone.cleaned == #zone.tiles then
		return
	end

	local candidates = {}
	local aim = target - flat
	local facing = if aim.Magnitude > 0 then aim.Unit else Vector3.zAxis
	for tile in Grid.nearby(zone.tiles, zone.definition, Rules.TileSize, flat.X, flat.Z, sweeper.reach * (width or 1)) do
		if tile.remaining > 0 then
			local offset = tile.position - flat
			local score = SweepPattern.score(sweeper.pattern, sweeper.reach, sweeper.spread,
				offset.X, offset.Z, facing.X, facing.Z, aim.X, aim.Z, width)
			if score then
				table.insert(candidates, { tile = tile, distance = score })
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
		firstHit = firstHit or tile.position
		if clearTileDust(zone, tile, collected) then
			cleaned += 1
		elseif zone == zones[1] and state.player:GetAttribute("MoonOnboarding") == "Tile" then
			setGuideTile(state, tile)
		end
	end
	state.dust.Value = dust
	if dust > startingDust then
		publishMap(zone)
		zone.contributors[state.player.UserId] = true
		missions.recordDust(state.player, dust - startingDust)
		if state.funnel then
			state.funnel(2)
		end
		if autoSellCargo then autoSellCargo(state) end
	end
	awardTiles(state, cleaned)
	updateFieldProgress(zone, cleaned)
	return firstHit
end

local function getPilot(player)
	local state = players[player]
	if not serverClosing and state and not state.closing and not state.traveling then
		return livingRoot(player), state
	end
	return nil, nil
end

buildService = BuildService.start(shared, Rules, zones, getPilot, function(state, zone, origin, space, reach)
	if not canCleanMoon() or space <= 0 or zone.cleaned == #zone.tiles then
		return 0
	end
	local nearest, distance = nil, reach * Meta.factor(effect(state, "machine"))
	local flat = Vector3.new(origin.X, 0.06, origin.Z)
	for tile in Grid.nearby(zone.tiles, zone.definition, Rules.TileSize, flat.X, flat.Z, distance) do
		if tile.remaining > 0 then
			local gap = (tile.position - flat).Magnitude
			if gap <= distance then
				nearest, distance = tile, gap
			end
		end
	end
	if not nearest then
		return 0
	end
	local amount = math.min(space, nearest.remaining)
	local completed = clearTileDust(zone, nearest, amount)
	publishMap(zone)
	zone.contributors[state.player.UserId] = true
	awardTiles(state, if completed then 1 else 0)
	updateFieldProgress(zone, if completed then 1 else 0)
	missions.recordDust(state.player, amount)
	sweep:FireClient(state.player, nearest.position)
	return amount
end, function(state, zone, stored, kind)
	local T = playerLocale(state.player)
	local capacity = capacity(state)
	local left, cargo, amount = Rules.transferDust(stored, state.dust.Value, capacity)
	if amount <= 0 then
		return stored, T(if stored > 0 then "Your backpack is full." else "No dust has arrived yet.")
	end
	state.dust.Value = cargo
	state.cargoValue += Rules.sale(amount, zone.definition.dustValue)
	if autoSellCargo then autoSellCargo(state) end
	return left, T(if kind == "Sweeper" then "Collected %d dust from the sweeper." else "Collected %d dust from the catcher.", amount)
end)

if factoryEnabled then
	factoryService = require(script.Parent.FactoryService).start(shared, Factory, Rules, getPilot,
		require(shared.Strings).forLocale("zh-cn"), function(state, value)
			value = earnCredits(state, value)
			analytics.economy(state, "Source", value, gameplay, "FactoryExport")
		end, function(state, kind, price)
			analytics.economy(state, "Sink", price, shop, "Factory" .. kind)
		end)
end

cameraPreference.OnServerEvent:Connect(function(player, mode)
	local state = players[player]
	if state and not state.closing and not state.traveling and CameraConfig.validMode(mode) and state.cameraMode ~= mode then
		state.cameraMode = mode
		player:SetAttribute("MoonCameraPreference", mode)
	end
end)

guidanceAction.OnServerEvent:Connect(function(player, action, value)
	local state = players[player]
	if not state or state.closing or state.traveling then return end
	if action == "Guide" and Guidance.validMode(value) then
		state.guidance.guide = if value == "Auto" then nil else value
		player:SetAttribute("MoonGuideMode", value)
	elseif action == "Music" and Settings.validVolume(value) then
		state.guidance.music = value
		player:SetAttribute("MoonMusicVolume", value)
	elseif action == "SFX" and Settings.validVolume(value) then
		state.guidance.sfx = value
		player:SetAttribute("MoonSFXVolume", value)
	elseif action == "SafeGround" then
		local now = workspace:GetServerTimeNow()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if Settings.cooldownRemaining(state.safeGroundAt, now) > 0 or not root or not humanoid
			or humanoid.Health <= 0 or humanoid.SeatPart or player:GetAttribute("MoonFleetVehicle") then return end
		state.safeGroundAt = now + Settings.safeGroundCooldown
		player:SetAttribute("MoonSafeGroundAt", state.safeGroundAt)
		moveThroughAirlock(player, root, safeGround)
		player:SetAttribute("MoonReturnAirlock", nil)
	elseif action == "Archive" and state.archiveIntroOpened then
		state.guidance.archiveSeen = true
		state.archiveIntroOpened = nil
		player:SetAttribute("MoonArchiveIntroSeen", true)
	elseif action == "Rebirth" and state.toolLevel.Value == #Rules.Tools then
		state.guidance.rebirthSeen = true
		player:SetAttribute("MoonRebirthIntroSeen", true)
	end
end)

skipOnboarding.OnServerEvent:Connect(function(player)
	local state = players[player]
	if state and not state.closing and not state.traveling and not state.onboardingSkipped then
		state.onboardingSkipped = true
		analytics.event(player, "onboarding_skipped", 1)
		state.updateOnboarding()
	end
end)

local function performSweep(player, aim, passive)
	local root, state = getPilot(player)
	if not root or player:GetAttribute("MoonFleetVehicle") or not state.sweeper or state.sweeper.Parent ~= player.Character then
		return
	end
	local level = state.toolLevel.Value
	local config = Meta.tool(Rules.Tools[level], effect(state, "reach"), effect(state, "tiles") + runBonus(state, "power"))
	if passive and config.pattern ~= "Pull" then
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
	if not Rules.canEnterZone(level, zone.definition) then
		moveThroughAirlock(player, root, zone.returnPoint)
		notifyLocked(player, zone)
		return
	end
	local flat = Vector3.new(position.X, 0, position.Z)
	local facing = root.CFrame.LookVector
	local x, z = SweepPattern.target(config.pattern, config.reach, facing.X, facing.Z,
		if typeof(aim) == "Vector2" then aim.X - flat.X else nil,
		if typeof(aim) == "Vector2" then aim.Y - flat.Z else nil, CameraConfig.clampAim)
	local target = flat + Vector3.new(x, 0, z)
	local hit = collectNearby(state, zone, flat, target, config, Meta.factor(runBonus(state, "width")))
	if hit then
		sweep:FireClient(player, hit, level)
	end
end

sweep.OnServerEvent:Connect(function(player, aim)
	performSweep(player, aim, false)
end)
task.spawn(function()
	while not serverClosing do
		task.wait(Rules.SweepInterval)
		for player, state in players do
			if Rules.Tools[state.toolLevel.Value].pattern == "Pull" then
				performSweep(player, nil, true)
			end
		end
	end
end)

local recallDrone = DroneService.start(shared, droneShop, getPilot, capacity, function(state, flat, target, sweeper, root)
	local zone = World.findZone(zones, root.Position)
	if zone and Rules.canEnterZone(state.toolLevel.Value, zone.definition) then
		if World.findZone(zones, flat) ~= zone then
			flat = Vector3.new(root.Position.X, 0, root.Position.Z)
			target = flat
		end
		local hit = collectNearby(state, zone, flat, target, Meta.tool(sweeper, effect(state, "drone")))
		if hit then
			sweep:FireClient(state.player, hit)
			return Vector3.new(hit.X, Rules.PlayableGroundY + 0.28, hit.Z)
		end
	end
end)

local function onStation(prompt, action)
	prompt.Triggered:Connect(function(player)
		local state = players[player]
		local root = livingRoot(player)
		if not serverClosing and state and not state.closing and not state.traveling and root
			and not player:GetAttribute("MoonFleetVehicle")
			and World.nearTerminal(prompt, root.Position, prompt.MaxActivationDistance + 1) then
			action(player, state, root)
		end
	end)
end

if metaStation then
	onStation(metaStation, function(player, state)
		if not state.guidance.archiveSeen then
			state.archiveIntroOpened = true
			player:SetAttribute("MoonArchiveIntroOpened", true)
		end
		metaAction:FireClient(player, "open")
	end)
	metaAction.OnServerEvent:Connect(function(player, action, stat, target)
		if (action ~= "upgrade" and action ~= "unlock" and action ~= "equip") or type(stat) ~= "string"
			or type(target) ~= "number" or target % 1 ~= 0 then return end
		local root, state = getPilot(player)
		if not root or not state.meta or state.meta.busy or os.clock() < (state.nextMetaAction or 0)
			or not World.nearTerminal(metaStation, root.Position, metaStation.MaxActivationDistance + 1) then return end
		local session = state.meta
		if not session.record then
			metaAction:FireClient(player, "error")
			return
		end
		local cost = Meta.actionCost(session.record, action, stat, target)
		if not cost or cost > session.record.shards + Meta.shardsFor(session.record.tiles, session.earned - session.saved) then
			return
		end
		state.nextMetaAction = os.clock() + Meta.Balance.requestInterval
		if metaStore.flush(state.meta, action, stat, target) then
			syncMeta(state)
			applyWalkSpeed(state)
		else
			metaAction:FireClient(player, "error")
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
			if player:GetAttribute("MoonUnlockedZone") == zone.index then
				player:SetAttribute("MoonUnlockedZone", nil)
				player:SetAttribute("MoonZoneGuideUntil", nil)
			end
			player:SetAttribute("MoonReturnAirlock", zone.exit.Parent.Position)
			if zone == zones[2] then
				state.markOnboarding(Onboarding.ReachedGlacier)
			end
		end)
		onStation(zone.exit, function(player, _, root)
			moveThroughAirlock(player, root, zone.returnPoint)
			player:SetAttribute("MoonReturnAirlock", nil)
		end)
	end
end

local function shipmentPayout(state, cargoValue, friendCount, carry)
	local dailyBonus = missions.saleBonus(state.player)
	local income = Rules.salePayout(cargoValue, state.rebirths.Value, friendCount, dailyBonus, effect(state, "payout") + runBonus(state, "payout"), carry)
	return income, Rules.friendBonusPercent(friendCount), dailyBonus
end

local function settleSale(player, state, friendCount, automatic)
	local T = playerLocale(player)
	if automatic and not state.autoSaleCarry then state.autoSaleCarry = {} end
	local income, friendBonus, dailyBonus = shipmentPayout(state, state.cargoValue, friendCount, if automatic then state.autoSaleCarry else nil)
	state.cargoValue = 0
	state.dust.Value = 0
	income = earnCredits(state, income)
	state.markOnboarding(Onboarding.SoldDust)
	analytics.economy(state, "Source", income, gameplay, if automatic then "SweepAutoSale" else "DepotSale")
	if state.funnel then
		state.funnel(3)
	end
	local message = T("SHIPMENT SENT  /  +%d CR", income)
	if friendBonus > 0 then
		message ..= T("  /  FRIEND BONUS +%d%%", friendBonus)
	end
	if dailyBonus > 0 then
		message ..= T("  /  DAILY BONUS +%d%%", dailyBonus)
	end
	notify:FireClient(player, message, if automatic then "autoSale" else "sale", income, depot.Parent.Position, friendBonus, dailyBonus)
end

autoSellCargo = function(state)
	if not state.player:GetAttribute("MoonPass_autoSell") or state.dust.Value <= 0 or state.checkingSale then return end
	task.defer(function()
		DepotSale.try(state, function()
			return players[state.player] == state and not state.closing and not state.traveling and state.dust.Value > 0
		end, function()
			return FriendBonus.count(state.player)
		end, function(friendCount)
			settleSale(state.player, state, friendCount, true)
		end)
	end)
end

if fleetEnabled then
	cancelFleetFunding = require(script.Parent.FleetService).start(shared, Fleet, require(shared.Strings).forLocale("zh-cn"), zones[1],
		Rules, getPilot, function(state, frame, spec, space)
			local zone = zones[1]
			if not canCleanMoon() or zone.cleaned == #zone.tiles then return 0 end
			local amount, completed = 0, 0
			local radius = math.sqrt(spec.width ^ 2 + spec.depth ^ 2) / 2
			for tile in Grid.nearby(zone.tiles, zone.definition, Rules.TileSize, frame.X, frame.Z, radius) do
				if tile.remaining > 0 then
					local offset = frame:PointToObjectSpace(tile.position)
					if Fleet.containsTile(spec.width, spec.depth, offset.X, -offset.Z) then
						local collected = math.min(space - amount, tile.remaining)
						if clearTileDust(zone, tile, collected) then completed += 1 end
						amount += collected
						if amount == space then break end
					end
				end
			end
			if amount > 0 then
				publishMap(zone)
				zone.contributors[state.player.UserId] = true
				missions.recordDust(state.player, amount)
				awardTiles(state, completed)
				updateFieldProgress(zone, completed)
			end
			return amount
		end, function(state, amount, friendCount)
			local income, friendBonus, dailyBonus = shipmentPayout(state, Rules.sale(amount, zones[1].definition.dustValue), friendCount)
			income = earnCredits(state, income)
			analytics.economy(state, "Source", income, gameplay, "FleetUnload")
			notify:FireClient(state.player, playerLocale(state.player)("FLEET UNLOADED  /  +%d CR", income),
				"sale", income, depot.Parent.Position, friendBonus, dailyBonus)
		end, function(state, amount)
			analytics.economy(state, "Sink", amount, shop, "FleetContribution")
		end, FriendBonus.count)
end

local function trySell(player, state, radius, automatic)
	return DepotSale.try(state, function()
		local root, current = getPilot(player)
		return current == state and root ~= nil and state.dust.Value > 0 and (not automatic or not state.autoSold)
			and (if automatic then World.nearAutomaticDepot(depot, root.Position, radius)
				else World.nearTerminal(depot, root.Position, radius))
	end, function()
		return FriendBonus.count(player)
	end, function(friendCount)
		if automatic then
			state.autoSold = true
		end
		settleSale(player, state, friendCount)
	end)
end

onStation(depot, function(player, state)
	if state.dust.Value == 0 then
		notify:FireClient(player, playerLocale(player)("DEPOT  /  NO DUST TO SELL"))
		return
	end
	trySell(player, state, depot.MaxActivationDistance + 1)
end)

task.spawn(function()
	while not serverClosing do
		task.wait(0.25)
		for player, state in players do
			local root = getPilot(player)
			if root then
				local zone = World.findZone(zones, root.Position)
				local index = if zone then zone.index else 1
				if player:GetAttribute("MoonZoneIndex") ~= index then
					player:SetAttribute("MoonZoneIndex", index)
				end
				if not World.nearAutomaticDepot(depot, root.Position, Rules.DepotAutoSellRadius) then
					state.autoSold = false
				elseif state.dust.Value > 0 and not state.checkingSale and not state.autoSold then
					task.spawn(trySell, player, state, Rules.DepotAutoSellRadius, true)
				end
			else
				state.autoSold = false
			end
		end
	end
end)

local function upgrade(player, state, level, upgrades, label)
	local T = playerLocale(player)
	local previousLevel = level.Value
	local toolUpgrade = level == state.toolLevel
	local free = not toolUpgrade and Rules.freePackUpgrade(state.toolLevel.Value, previousLevel,
		state.rebirths.Value, state.onboardingSkipped)
	local newLevel, credits, reason
	if free then
		newLevel, credits = Rules.EarlyLoop.freePackLevel, state.credits.Value
	else
		newLevel, credits, reason = Rules.purchase(previousLevel, state.credits.Value, upgrades, T)
	end
	if reason then
		notify:FireClient(player, T(label) .. "  /  " .. reason)
		return false
	end
	level.Value = newLevel
	state.credits.Value = credits
	if not free then
		analytics.economy(state, "Sink", upgrades[newLevel].cost, shop, (if toolUpgrade then "Tool" else "Pack") .. newLevel)
	end
	local unlockedZone
	if toolUpgrade then
		if state.funnel and newLevel == 2 then
			state.funnel(4)
		end
		for _, zone in zones do
			if Guidance.justUnlocked(previousLevel, newLevel, zone.definition.requiredTool) then
				unlockedZone = zone
				analytics.event(player, "zone_unlocked", zone.index)
				if state.funnel and zone.index == 2 then
					state.funnel(6)
				end
			end
		end
	end
	if unlockedZone then
		player:SetAttribute("MoonZoneGuideUntil", workspace:GetServerTimeNow() + Guidance.ZoneDuration)
		player:SetAttribute("MoonUnlockedZone", unlockedZone.index)
		local direction = if unlockedZone.definition.gateX < 0 then "West airlock" else "East airlock"
		notify:FireClient(player, T("%s → %s", T(unlockedZone.definition.name), T(direction)), "zoneUnlocked")
	else
		notify:FireClient(player, T("%s  /  LEVEL %d INSTALLED", T(label), newLevel), "upgrade")
	end
	return true
end

local function upgradeTool(player, state)
	if upgrade(player, state, state.toolLevel, Rules.Tools, "SWEEPER") then
		giveSweeper(player, state, player.Character)
	end
end

local function upgradePack(player, state)
	upgrade(player, state, state.packLevel, Rules.Packs, "BACKPACK")
end

onStation(toolShop, upgradeTool)
onStation(packShop, upgradePack)
upgradeShop.OnServerEvent:Connect(function(player, kind, currentLevel)
	local isTool = kind == "tools"
	local specialty = if type(kind) == "string" then UpgradeTree.byId[kind] else nil
	if not isTool and kind ~= "storage" and not specialty then
		return
	end
	local root, state = getPilot(player)
	local prompt = if isTool or specialty then toolShop else packShop
	if not root or not World.nearTerminal(prompt, root.Position, prompt.MaxActivationDistance + 1) then
		return
	end
	if specialty then
		local level, credits, cost = UpgradeTree.purchase(kind, state.runUpgrades[kind], currentLevel, state.credits.Value)
		if not level then return end
		state.runUpgrades[kind], state.credits.Value = level, credits
		player:SetAttribute("MoonRunUpgrade_" .. kind, level)
		if kind == "speed" then applyWalkSpeed(state) end
		analytics.economy(state, "Sink", cost, shop, "RunUpgrade_" .. kind)
		local T = playerLocale(player)
		notify:FireClient(player, T("%s  /  LEVEL %d INSTALLED", T(specialty.name), level), "upgrade")
		return
	end
	local level = if isTool then state.toolLevel else state.packLevel
	if level.Value ~= currentLevel then
		return
	end
	local purchase = if isTool then upgradeTool else upgradePack
	purchase(player, state)
end)

onStation(rebirthStation, function(player, state)
	local T = playerLocale(player)
	local reset = Rules.rebirth(state.toolLevel.Value, state.rebirths.Value)
	if not reset then
		notify:FireClient(player, T("REBIRTH LOCKED  /  UPGRADE YOUR TOOL TO MAX"))
		return
	end
	if not state.guidance.rebirthSeen then return end

	if cancelFleetFunding then cancelFleetFunding(state) end
	player:SetAttribute("MoonUnlockedZone", nil)
	player:SetAttribute("MoonZoneGuideUntil", nil)
	local discardedCredits = state.credits.Value - reset.credits
	state.credits.Value = reset.credits
	analytics.economy(state, "Sink", discardedCredits, gameplay, "Rebirth")
	analytics.event(player, "rebirth_completed", reset.rebirths)
	state.dust.Value = reset.dust
	state.cargoValue = reset.cargoValue
	state.autoSaleCarry = nil
	state.toolLevel.Value = reset.toolLevel
	state.packLevel.Value = reset.packLevel
	state.runUpgrades = UpgradeTree.levels()
	for id, level in state.runUpgrades do player:SetAttribute("MoonRunUpgrade_" .. id, level) end
	applyWalkSpeed(state)
	state.rebirths.Value = reset.rebirths
	buildService.reset(state)
	if factoryService then factoryService.reset(state) end
	recallDrone(player)
	giveSweeper(player, state, player.Character)
	local bonus = (Rules.rebirthMultiplier(reset.rebirths) - 1) * 100
	notify:FireClient(player, T("REBIRTH %d COMPLETE  /  +%d%% BASE SALES", reset.rebirths, bonus))
end)

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(closePlayer)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end
