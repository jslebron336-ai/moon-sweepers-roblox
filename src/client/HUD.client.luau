local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local View = require(script.Parent.MissionView)
local Feedback = require(script.Parent.MissionFeedback)
local Navigation = require(script.Parent.Navigation)
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Rules = require(shared:WaitForChild("Rules"))
local Heading = require(shared:WaitForChild("HudNavigation"))
local Meta = require(shared:WaitForChild("LunarMeta"))
local Onboarding = require(shared:WaitForChild("Onboarding"))
local sweep = shared:WaitForChild("Sweep")
local skipOnboarding = shared:WaitForChild("SkipOnboarding")
local notify = shared:WaitForChild("Notify")
local cleanedTiles = shared:WaitForChild("CleanedTiles")
local totalTiles = shared:WaitForChild("TotalTiles")
local stats = player:WaitForChild("leaderstats", 30)
if not stats then
	warn("Moon Sweepers: HUD could not find leaderstats.")
	return
end
local inventory = player:WaitForChild("MoonInventory")
local dust = stats:WaitForChild("Dust", 30)
local credits = stats:WaitForChild("Credits", 30)
if not dust or not credits then
	warn("Moon Sweepers: HUD could not find Dust or Credits.")
	return
end
local toolLevel = inventory:WaitForChild("ToolLevel")
local packLevel = inventory:WaitForChild("PackLevel")

local function packCapacity()
	if player:GetAttribute("MoonInfiniteCanister") then return math.huge end
	return Meta.capacity(Rules.Packs[packLevel.Value].capacity, player:GetAttribute("MoonMetaEffect_capacity"))
end

local touch = UserInputService.TouchEnabled
local playerGui = player:WaitForChild("PlayerGui")
local hud = View.create(playerGui, touch, player)
task.spawn(require(script.Parent.MobileHotbar).mount, player, hud.viewport, touch)
local fx = Feedback.create()
local equipped
local activeTool
local sequence = 0
local bindings = {}
local characterConnections = {}
local prompts = {}
local station
local pressedInput
local pressedStation
local sweepInput
local autoSweep = false
local wasFull = false

local function stop(tool)
	if activeTool and activeTool == tool then
		activeTool = nil
		player:SetAttribute("MoonLocalSweeping", false)
		fx.stopSweep()
		sequence += 1
		hud.hold(nil)
	end
end

local function start(tool)
	if not tool or tool ~= equipped or tool == activeTool then
		return
	end
	activeTool = tool
	player:SetAttribute("MoonLocalSweeping", true)
	sequence += 1
	local attempt = sequence
	task.spawn(function()
		while activeTool == tool and sequence == attempt do
			if dust.Value >= packCapacity() then
				stop(tool)
				break
			end
			local aim = player:GetAttribute("MoonLocalSweepAim")
			sweep:FireServer(aim)
			task.wait(Rules.SweepInterval + 0.03)
		end
	end)
end

local function release()
	if pressedStation then
		pressedStation:InputHoldEnd()
	else
		stop(activeTool)
	end
	pressedStation, pressedInput = nil, nil
	hud.hold(nil)
end

local function action()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local nearest, distance
	if root then
		for prompt in prompts do
			local parent = prompt.Parent
			if parent and parent:IsA("BasePart") and (prompt:GetAttribute("MissionStation") ~= "depot" or dust.Value > 0) then
				local gap = (parent.Position - root.Position).Magnitude
				if not distance or gap < distance then
					nearest, distance = prompt, gap
				end
			end
		end
	end
	if station ~= nearest and pressedInput then
		release()
	end
	station = nearest
	if not station then
		hud.showAction(nil)
		return
	end

	local id = station:GetAttribute("MissionStation")
	local input = prompts[station]
	local control = if touch then T("Hold to confirm")
		elseif input == Enum.ProximityPromptInputType.Gamepad then T("Hold %s", station.GamepadKeyCode.Name:gsub("^Button", ""))
		else T("Hold %s", station.KeyboardKeyCode.Name)
	local title, info, tint
	if id == "depot" then
		title, info, tint = T("SELL DUST"), T("Convert cargo to credits"), View.ice
	elseif id == "drone" then
		title, info, tint = T("OPEN DRONE BAY"), T("Kestrel Mk I"), View.ice
	else
		local nextTier = if id == "tools" then Rules.Tools[toolLevel.Value + 1] else Rules.Packs[packLevel.Value + 1]
		title = if id == "tools" then T("UPGRADE SWEEPER") else T("UPGRADE CARGO")
		info, tint = if not nextTier then T("MAX LEVEL")
			elseif id == "storage" and player:GetAttribute("MoonFreePackUpgrade") then T("FREE")
			else T("%d CR", nextTier.cost),
			if id == "tools" then View.amber else View.lilac
	end
	hud.showAction(title, control .. "  ·  " .. info, tint)
end

local function updateObjective()
	local step = Navigation.objective(player, toolLevel.Value)
	local capacity = packCapacity()
	local full = dust.Value >= capacity
	local number, instruction = Onboarding.objective(step, equipped ~= nil, full)
	if step == "Sell" and capacity == math.huge then instruction = "Walk to 01 Depot to sell" end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local unlocked = Navigation.unlockedZone(player)
	local _, objectiveTarget = Navigation.waypoint(player, if number then step else nil, false, "Objective")
	local distance = if root and objectiveTarget then T("%d m", Navigation.distance(root.Position, objectiveTarget)) else ""
	local title = if step == "Tile" then T(instruction, Rules.EarlyLoop.tileBonus, player:GetAttribute("MoonTilePercent") or 0)
		elseif instruction then T(instruction) else nil
	local subtext = if capacity == math.huge then T("Cargo %d/∞", dust.Value) else T("Cargo %d/%d", dust.Value, capacity)
	if unlocked then
		local zone = Rules.Zones[unlocked]
		number, title, subtext = 8, T("New zone: %s", T(zone.name)), T(if zone.gateX < 0 then "West airlock" else "East airlock")
	elseif number and step ~= "Archive" and step ~= "Rebirth" and (player:GetAttribute("MoonShards") or 0) > 0
		and player:GetAttribute("MoonArchiveIntroSeen") == false then
		subtext = T("Spend Shards at 07 Archive")
	end
	hud.showObjective(number, title, subtext, distance, not unlocked)

	local depot = shared:GetAttribute("GuideSell")
	local camera = workspace.CurrentCamera
	local returnTurn
	if root and camera then
		local from = root.Position
		local forward = camera.CFrame.LookVector
		local bearing = Heading.bearing(forward.X, forward.Z)
		local function turnTo(point)
			local delta = point - from
			return Heading.turn(bearing, Heading.bearing(delta.X, delta.Z))
		end
		local markers = {}
		for index, waypoint in { { "Depot", depot }, { "Fleet bays", Navigation.fleetBay(from) },
			{ "Upgrades", shared:GetAttribute("GuideUpgrade") }, { "Objective", objectiveTarget } } do
			local name, point = table.unpack(waypoint)
			if point then
				markers[index] = { T(name), T("%d m", Navigation.distance(from, point)), turnTo(point) }
			end
		end
		if full and depot then
			local _, routeTarget = Navigation.waypoint(player, "Sell", true, "Depot")
			returnTurn = turnTo(routeTarget or depot)
		end
		local directions = { "N", "E", "S", "W" }
		local heading = math.round(bearing / 90)
		hud.showCompass({ T(directions[(heading - 1) % 4 + 1]), T(directions[heading % 4 + 1]),
			T(directions[(heading + 1) % 4 + 1]) }, markers)
	else
		hud.showCompass(nil)
	end
	hud.showFull(if not full then nil elseif root and depot then
		T("Canister full · %d m", Navigation.distance(root.Position, depot)) else T("Canister full"), returnTurn)
end

hud.skip.Activated:Connect(function()
	if Navigation.unlockedZone(player) then return end
	local step = Navigation.objective(player, toolLevel.Value)
	if Navigation.dismissObjective(step) then
		updateObjective()
	elseif step then
		skipOnboarding:FireServer()
	end
end)

local function updateMobile()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local previewTool = equipped
	local backpack = player:FindFirstChildOfClass("Backpack")
	if touch and not previewTool and backpack then
		for _, item in backpack:GetChildren() do
			if item:GetAttribute("MoonSweeper") then
				previewTool = item
				break
			end
		end
	end
	local hasRoom = dust.Value < packCapacity()
	hud.showMobile(not player:GetAttribute("MoonFleetVehicle") and character ~= nil and (not tool or equipped ~= nil), equipped ~= nil, hasRoom, autoSweep,
		tool ~= nil and tool:GetAttribute("MoonBuildHammer") == true, previewTool)
end

local function render()
	local capacity = packCapacity()
	local full = dust.Value >= capacity
	player:SetAttribute("MoonCargoFull", full)
	hud.update(credits.Value, dust.Value, capacity, cleanedTiles.Value, totalTiles.Value,
		T("%s  ·  PACK %02d", T(Rules.Tools[toolLevel.Value].name), packLevel.Value))
	if full and not wasFull then
		fx.sound("full")
	end
	wasFull = full
	if full then
		stop(activeTool)
	elseif autoSweep or sweepInput then
		start(equipped)
	end
	updateObjective()
	updateMobile()
	action()
end

local function bind(tool)
	if not tool:IsA("Tool") or not tool:GetAttribute("MoonSweeper") or bindings[tool] then
		return
	end
	bindings[tool] = {
		tool.Activated:Connect(function()
			start(tool)
		end),
		tool.Deactivated:Connect(function()
			if not autoSweep and not sweepInput then
				stop(tool)
			end
		end),
		tool.Destroying:Connect(function()
			stop(tool)
			for _, connection in bindings[tool] do
				connection:Disconnect()
			end
			bindings[tool] = nil
		end),
	}
end

local function watchCharacter(character)
	for _, connection in characterConnections do
		connection:Disconnect()
	end
	table.clear(characterConnections)
	release()
	stop(activeTool)
	sweepInput, autoSweep = nil, false
	equipped = nil
	local function added(child)
		bind(child)
		if bindings[child] then
			equipped = child
		end
		if child:IsA("Tool") then
			render()
		end
	end
	table.insert(characterConnections, character.ChildAdded:Connect(added))
	table.insert(characterConnections, character.ChildRemoved:Connect(function(child)
		if child == equipped then
			stop(equipped)
			equipped = nil
			sweepInput, autoSweep = nil, false
		end
		if child:IsA("Tool") then
			render()
		end
	end))
	for _, child in character:GetChildren() do
		added(child)
	end
	render()
end

ProximityPromptService.PromptShown:Connect(function(prompt, input)
	if prompt:GetAttribute("MissionStation") then
		prompts[prompt] = input
		action()
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	if prompts[prompt] then
		prompts[prompt] = nil
		action()
	end
end)
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, owner)
	if prompt == station and owner == player then
		hud.hold(prompt.HoldDuration)
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt, owner)
	if prompt == station and owner == player then
		hud.hold(nil)
	end
end)

hud.action.InputBegan:Connect(function(input)
	if pressedInput or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then
		return
	end
	pressedInput = input
	if station then
		pressedStation = station
		station:InputHoldBegin()
	end
end)

hud.sweep.InputBegan:Connect(function(input)
	if not hud.sweep.Interactable or sweepInput
		or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then
		return
	end
	sweepInput = input
	if equipped then
		start(equipped)
	else
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local backpack = player:FindFirstChildOfClass("Backpack")
		if humanoid and backpack then
			for _, item in backpack:GetChildren() do
				if item:IsA("Tool") and item:GetAttribute("MoonSweeper") then
					humanoid:EquipTool(item)
					break
				end
			end
		end
	end
end)
hud.auto.Activated:Connect(function()
	if not equipped then
		return
	end
	autoSweep = not autoSweep
	if autoSweep then
		start(equipped)
	elseif not sweepInput then
		stop(activeTool)
	end
	updateMobile()
end)

UserInputService.InputEnded:Connect(function(input)
	if input == pressedInput then
		release()
	end
	if input == sweepInput then
		sweepInput = nil
		if not autoSweep then
			stop(activeTool)
		end
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	release()
	sweepInput, autoSweep = nil, false
	stop(activeTool)
	updateMobile()
end)
for _, value in { dust, credits, packLevel, toolLevel, cleanedTiles, totalTiles } do
	value.Changed:Connect(render)
end
player:GetAttributeChangedSignal("MoonZoneIndex"):Connect(render)
player:GetAttributeChangedSignal("MoonMetaEffect_capacity"):Connect(render)
player:GetAttributeChangedSignal("MoonInfiniteCanister"):Connect(render)
player:GetAttributeChangedSignal("MoonFleetVehicle"):Connect(updateMobile)
player:GetAttributeChangedSignal("MoonOnboarding"):Connect(render)
player:GetAttributeChangedSignal("MoonFreePackUpgrade"):Connect(action)
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	watchCharacter(player.Character)
end
task.spawn(function()
	while task.wait(0.2) do
		updateObjective()
	end
end)

sweep.OnClientEvent:Connect(function(position, level)
	local vacuumActive = equipped and Rules.Tools[toolLevel.Value].pattern == "Pull"
	fx.sweep(position, if (activeTool or vacuumActive) and level == toolLevel.Value then level else nil)
end)
notify.OnClientEvent:Connect(function(message, kind, amount, position, friendBonus, dailyBonus, shards)
	if kind == "sale" or kind == "autoSale" then
		if kind == "sale" then fx.sale(position) end
		local bonuses = {}
		if friendBonus > 0 then
			table.insert(bonuses, T("Friend bonus   +%d%%", friendBonus))
		end
		if dailyBonus and dailyBonus > 0 then
			table.insert(bonuses, T("Daily bonus   +%d%%", dailyBonus))
		end
		local detail = if #bonuses > 0 then table.concat(bonuses, "  /  ")
			else T(if kind == "autoSale" then "Sold while sweeping." else "Lunar dust transferred to depot.")
		hud.toast(T("Shipment sent   +%d CR", amount), detail, View.ice, "¤")
	elseif kind == "upgrade" then
		fx.sound("upgrade")
		hud.toast(T("Upgrade installed"), message, View.lilac, "↑")
	elseif kind == "tile" then
		hud.tileBonus(amount, shards)
	elseif kind == "zone" then
		hud.toast(T("Zone complete"), message, View.amber, "★")
	elseif kind == "moon" then
		hud.toast(message, T("Open the map to start fresh."), View.amber, "★")
	elseif kind == "moonCredit" then
		hud.toast(T("This Moon Only"), message, View.ice, "∞")
	elseif kind == "zoneUnlocked" then
		fx.sound("upgrade")
		hud.toast(T("NEW ZONE UNLOCKED"), message, View.amber, "↗")
	else
		hud.toast(T("Outpost relay"), message, View.ice, "•")
	end
end)
render()
