local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local View = require(script.Parent.MissionView)
local Feedback = require(script.Parent.MissionFeedback)
local Navigation = require(script.Parent.Navigation)
local ActionDock = require(script.Parent.ActionDock)
local MobileSweep = require(script.Parent.MobileSweep)
local L = require(script.Parent.OnboardingText)
local HudLocale = require(script.Parent.HudLocale)
local StationCard = require(script.Parent.StationCard)
local stationText = require(script.Parent.StationText)
local hudText = require(script.Parent.HudText)
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = HudLocale.translate
local Rules = require(shared:WaitForChild("Rules"))
local Steps = require(shared:WaitForChild("OnboardingSteps"))
local DroneConfig = require(shared:WaitForChild("DroneConfig"))
local sweep = shared:WaitForChild("Sweep")
local skipOnboarding = shared:WaitForChild("SkipOnboarding")
local notify = shared:WaitForChild("Notify")
local zoneProgress = shared:WaitForChild("ZoneProgress")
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

local touch = UserInputService.TouchEnabled
local playerGui = player:WaitForChild("PlayerGui")
local hud = View.create(playerGui, touch)
task.spawn(require(script.Parent.MobileHotbar).mount, player, hud.viewport, touch, toolLevel)
local shop = ActionDock.add(playerGui, 0, "shop", T("SHOP"), View.amber)
local stationPicker = View.stationPicker(playerGui, function(step)
	player:SetAttribute("MoonShopWaypoint", step)
end)
shop.Activated:Connect(stationPicker)
hud.skip.Activated:Connect(function()
	skipOnboarding:FireServer()
end)
local fx = Feedback.create(hud.viewport.Parent)
local equipped
local activeTool
local sequence = 0
local bindings = {}
local characterConnections = {}
local prompts = {}
local station
local pressedInput
local pressedStation
local promptHolding = false
local sweepInput
local autoSweep = MobileSweep.DefaultEnabled
local autoEquipPending = true
local focused = true
local nextSweep = 0
local wasFull = false

local function usingTouch()
	return touch and UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function requestSweep()
	if time() >= nextSweep then
		nextSweep = time() + Rules.SweepInterval + 0.03
		sweep:FireServer(player:GetAttribute("MoonLocalSweepAim"))
	end
end

local function backpackSweeper()
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, item in backpack:GetChildren() do
			if item:IsA("Tool") and item:GetAttribute("MoonSweeper") then
				return item
			end
		end
	end
end

local function equipSweeper()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = backpackSweeper()
	if humanoid and tool then
		humanoid:EquipTool(tool)
	end
end

local function stop(tool)
	if activeTool and activeTool == tool then
		activeTool = nil
		sequence += 1
		hud.showSweepActive(false)
	end
end

local function start(tool)
	if not tool or tool ~= equipped or tool == activeTool then
		return
	end
	activeTool = tool
	if sweepInput then hud.showSweepActive(true) end
	sequence += 1
	local attempt = sequence
	task.spawn(function()
		while activeTool == tool and sequence == attempt do
			if dust.Value >= Rules.Packs[packLevel.Value].capacity then
				stop(tool)
				break
			end
			requestSweep()
			task.wait(Rules.SweepInterval + 0.03)
		end
	end)
end

local function release()
	local prompt = pressedStation
	pressedStation, pressedInput = nil, nil
	if prompt then
		prompt:InputHoldEnd()
	end
	hud.stationHold(nil)
end

local function beginStationHold(prompt, input)
	if focused and prompt == station and prompt.Enabled and not pressedInput and not promptHolding then
		pressedInput, pressedStation = input, prompt
		prompt:InputHoldBegin()
	end
end

local function action()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local nearest, distance
	if root then
		for prompt in prompts do
			local parent = prompt.Parent
			if parent and parent:IsA("BasePart") then
				local gap = (parent.Position - root.Position).Magnitude
				if not distance or gap < distance then
					nearest, distance = prompt, gap
				end
			end
		end
	end
	if station ~= nearest then
		release()
		promptHolding = false
	end
	station = nearest
	if not station then
		hud.showStation(nil)
		return
	end

	local id = station:GetAttribute("MissionStation")
	local key = StationCard.holdKey(station, UserInputService.PreferredInput == Enum.PreferredInput.Gamepad)
	local control = if usingTouch() then stationText("Hold to confirm") else stationText("Hold %s", key.Name:gsub("^Button", ""))
	hud.showStation(StationCard.get(id, Rules, dust.Value, toolLevel.Value, packLevel.Value, stationText, hudText), control)
end

local function updateObjective()
	local capacity = Rules.Packs[packLevel.Value].capacity
	local full = dust.Value >= capacity
	local progress = player:GetAttribute("OnboardingProgress")
	local number = if progress and not player:GetAttribute("MoonOnboardingSkipped") then Steps.current(progress) else nil
	local target, title, detail, params
	local supply = if full then "Sell" else "Sweep"
	if number == 1 then
		title, target = "collect", "Sweep"
		detail = if usingTouch() and autoSweep then "collect.touch" else "collect.desktop"
	elseif number == 2 then
		title, detail, target = "sell", if full then "sell.walk" else "sell.hint", supply
	elseif number == 3 then
		local cost = Rules.Tools[2].cost
		title, detail, target = "upgrade", "upgrade.hint", if credits.Value >= cost then "Upgrade" else supply
		params = {amount = cost}
	elseif number == 4 then
		title = "robot"
		if DroneConfig.FreeTrialEnabled then
			detail, target = "robot.free", if toolLevel.Value < DroneConfig.FreeTrialToolLevel then "Upgrade" else nil
			params = {level = DroneConfig.FreeTrialToolLevel, minutes = ("%g"):format(DroneConfig.FreeTrialSeconds / 60)}
		else
			detail, target = "robot.bay", "Drone"
		end
	elseif number == 5 then
		title, detail, target = "zone", "zone.hint", "Upgrade"
		params = {level = Rules.Zones[2].requiredTool}
	end
	if player:GetAttribute("MoonOnboarding") ~= target then
		player:SetAttribute("MoonOnboarding", target)
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local targetStep, targetPosition, final = Navigation.target(player, root and root.Position)
	local distance = if root and targetPosition then T("%d m", Navigation.distance(root.Position, targetPosition)) else ""
	hud.showObjective(number, if title then L.t("onboarding." .. title) else nil,
		if detail then L.t("onboarding." .. detail, params) else nil, T("Cargo %d/%d", dust.Value, capacity), distance)

	local depot = Navigation.position("Sell", root and root.Position)
	hud.showFull(if dust.Value >= capacity then T("Cargo full") else nil,
		if dust.Value >= capacity and root and depot then T("%d m", Navigation.distance(root.Position, depot)) else nil)
	local camera = workspace.CurrentCamera
	if root and targetPosition and camera then
		if final and player:GetAttribute("MoonShopWaypoint") and (targetPosition - root.Position).Magnitude < 6 then
			player:SetAttribute("MoonShopWaypoint", nil)
		end
		local delta = targetPosition - root.Position
		local forward = camera.CFrame.LookVector
		local bearing = math.atan2(forward.X, -forward.Z)
		local targetBearing = math.atan2(delta.X, -delta.Z)
		local turn = math.deg((targetBearing - bearing + math.pi) % (2 * math.pi) - math.pi)
		local directions = { "N", "E", "S", "W" }
		local heading = math.round(bearing / (math.pi / 2))
		hud.showCompass({ T(directions[(heading - 1) % 4 + 1]), T(directions[heading % 4 + 1]),
			T(directions[(heading + 1) % 4 + 1]) }, turn, Navigation.icons[targetStep], distance, targetStep == "Sell")
	else
		hud.showCompass(nil)
	end
end

local function updateMobile()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local hasRoom = dust.Value < Rules.Packs[packLevel.Value].capacity
	hud.showMobile(usingTouch() and character ~= nil and (not tool or equipped ~= nil), equipped ~= nil, hasRoom, autoSweep,
		equipped or (touch and backpackSweeper()) or nil)
end

local function render()
	local capacity = Rules.Packs[packLevel.Value].capacity
	local full = dust.Value >= capacity
	player:SetAttribute("MoonCargoFull", full)
	local index = player:GetAttribute("MoonZoneIndex") or 1
	local zone = Rules.Zones[index]
	local progress = zoneProgress:FindFirstChild(tostring(index))
	hud.update(credits.Value, dust.Value, capacity, progress and progress.Value or 0,
		progress and progress:GetAttribute("Total") or zone.columns * zone.rows,
		T("%s  ·  PACK %02d", T(Rules.Tools[toolLevel.Value].name), packLevel.Value), T(zone.name:upper()))
	if full and not wasFull then
		fx.sound("full")
	end
	wasFull = full
	if full then
		stop(activeTool)
	elseif sweepInput then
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
			if not sweepInput then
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
	table.clear(prompts)
	station, promptHolding = nil, false
	stop(activeTool)
	sweepInput, autoEquipPending = nil, true
	equipped = nil
	local function added(child)
		bind(child)
		if bindings[child] then
			equipped = child
			autoEquipPending = false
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
			sweepInput = nil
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

ProximityPromptService.PromptShown:Connect(function(prompt)
	if StationCard.supports(prompt:GetAttribute("MissionStation")) then
		prompts[prompt] = true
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
		promptHolding = true
		hud.stationHold(prompt.HoldDuration)
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt, owner)
	if prompt == station and owner == player then
		promptHolding = false
		hud.stationHold(nil)
	end
end)

hud.stationButton.InputBegan:Connect(function(input)
	if station and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
		beginStationHold(station, input)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	local prompt = station
	if processed or not prompt or UserInputService:GetFocusedTextBox() then
		return
	end
	local kind = input.UserInputType
	local gamepad = kind.Name:match("^Gamepad%d+$") ~= nil
	if (kind == Enum.UserInputType.Keyboard or gamepad) and input.KeyCode == StationCard.holdKey(prompt, gamepad) then
		-- Give the native prompt first chance to start the hold.
		task.defer(function()
			local state = input.UserInputState
			if state ~= Enum.UserInputState.End and state ~= Enum.UserInputState.Cancel and not UserInputService:GetFocusedTextBox() then
				beginStationHold(prompt, input)
			end
		end)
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
		equipSweeper()
	end
end)
hud.auto.Activated:Connect(function()
	if not equipped then
		return
	end
	autoSweep = not autoSweep
	updateMobile()
	updateObjective()
end)

UserInputService.InputEnded:Connect(function(input)
	if input == pressedInput then
		release()
	end
	if input == sweepInput then
		sweepInput = nil
		stop(activeTool)
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	focused = false
	release()
	promptHolding = false
	sweepInput = nil
	stop(activeTool)
	updateMobile()
end)
UserInputService.WindowFocused:Connect(function()
	focused = true
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(render)
if touch then
	local backpack = player:WaitForChild("Backpack")
	backpack.ChildAdded:Connect(updateMobile)
	backpack.ChildRemoved:Connect(updateMobile)
	RunService.Heartbeat:Connect(function()
		if activeTool or sweepInput or time() < nextSweep then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and MobileSweep.canSweep(autoSweep, usingTouch(), focused,
			humanoid.MoveDirection.Magnitude > 0, station ~= nil, wasFull) then
			if equipped then
				requestSweep()
			elseif autoEquipPending and not character:FindFirstChildOfClass("Tool") then
				nextSweep = time() + Rules.SweepInterval
				equipSweeper()
			end
		end
	end)
end
for _, value in { dust, credits, packLevel, toolLevel } do
	value.Changed:Connect(render)
end
local function watchProgress(value)
	value.Changed:Connect(render)
	value:GetAttributeChangedSignal("Total"):Connect(render)
	render()
end
zoneProgress.ChildAdded:Connect(watchProgress)
for _, value in zoneProgress:GetChildren() do
	watchProgress(value)
end
player:GetAttributeChangedSignal("MoonZoneIndex"):Connect(render)
player:GetAttributeChangedSignal("OnboardingProgress"):Connect(render)
player:GetAttributeChangedSignal("MoonOnboardingSkipped"):Connect(render)
player.CharacterRemoving:Connect(function()
	release()
	table.clear(prompts)
	station, promptHolding = nil, false
	hud.showStation(nil)
end)
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	watchCharacter(player.Character)
end
task.spawn(function()
	while task.wait(0.2) do
		updateObjective()
	end
end)

sweep.OnClientEvent:Connect(function(position)
	fx.sweep(position)
end)
notify.OnClientEvent:Connect(function(message, kind, amount, position, friendBonus, dailyBonus)
	if kind == "sale" then
		fx.sale(position)
		local bonuses = {}
		if friendBonus > 0 then
			table.insert(bonuses, T("Friend bonus   +%d%%", friendBonus))
		end
		if dailyBonus and dailyBonus > 0 then
			table.insert(bonuses, T("Daily bonus   +%d%%", dailyBonus))
		end
		local detail = if #bonuses > 0 then table.concat(bonuses, "  /  ") else T("Lunar dust transferred to depot.")
		hud.toast(T("Shipment sent   +%d CR", amount), detail, View.ice, "¤")
	elseif kind == "upgrade" then
		fx.sound("upgrade")
		hud.toast(T("Upgrade installed"), message, View.lilac, "↑")
	elseif kind == "zone" then
		hud.toast(T("Zone complete"), message, View.amber, "★")
	else
		hud.toast(T("Outpost relay"), message, View.ice, "•")
	end
end)
HudLocale.changed:Connect(render)
render()
