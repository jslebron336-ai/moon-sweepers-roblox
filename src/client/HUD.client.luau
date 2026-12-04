local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local View = require(script.Parent.MissionView)
local Feedback = require(script.Parent.MissionFeedback)
local MobileSweep = require(script.Parent.MobileSweep)
local StationCard = require(script.Parent.StationCard)
local stationText = require(script.Parent.StationText)
local hudText = require(script.Parent.HudText)
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Rules = require(shared:WaitForChild("Rules"))
local sweep = shared:WaitForChild("Sweep")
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
local hud = View.create(player:WaitForChild("PlayerGui"), touch)
local fx = Feedback.create(hud.gui)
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
local wasFull = false
local cargoDistance
local autoEnabled = MobileSweep.DefaultEnabled
local autoEquipPending = true
local focused = true
local nextSweep = 0
local sweepPeriod = Rules.SweepInterval + 0.03

local function usingTouch()
	return touch and UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function requestSweep()
	local now = time()
	if now >= nextSweep then
		nextSweep = now + sweepPeriod
		sweep:FireServer(player:GetAttribute("MoonLocalSweepAim"))
	end
end

local function equipSweeper(humanoid)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	for _, item in backpack:GetChildren() do
		if item:IsA("Tool") and item:GetAttribute("MoonSweeper") then
			humanoid:EquipTool(item)
			return
		end
	end
end

local function stop(tool)
	if activeTool and activeTool == tool then
		activeTool = nil
		sequence += 1
		hud.hold(nil)
	end
end

local function start(tool)
	if not tool or tool ~= equipped or tool == activeTool then
		return
	end
	activeTool = tool
	sequence += 1
	local attempt = sequence
	task.spawn(function()
		while activeTool == tool and sequence == attempt do
			requestSweep()
			task.wait(sweepPeriod)
		end
	end)
end

local function release()
	local prompt = pressedStation
	pressedStation, pressedInput = nil, nil
	if prompt then
		prompt:InputHoldEnd()
	else
		stop(activeTool)
	end
	hud.hold(nil)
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
		if pressedInput then
			release()
		else
			hud.stationHold(nil)
		end
		promptHolding = false
	end
	station = nearest
	if not station then
		hud.showStation(nil)
		if usingTouch() and not (equipped and autoEnabled) then
			hud.showAction(
				if equipped then T("HOLD TO SWEEP") else T("EQUIP SWEEPER"),
				nil,
				View.ice,
				equipped ~= nil)
		else
			hud.showAction(nil)
		end
		hud.showAutoSweep(usingTouch(), autoEnabled)
		return
	end

	local id = station:GetAttribute("MissionStation")
	local gamepad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local key = StationCard.holdKey(station, gamepad)
	local control = if usingTouch() then stationText("Hold to confirm")
		else stationText("Hold %s", key.Name:gsub("^Button", ""))
	hud.showAction(nil)
	hud.showStation(StationCard.get(id, Rules, dust.Value, toolLevel.Value, packLevel.Value, stationText, hudText), control)
	hud.showAutoSweep(usingTouch(), autoEnabled)
end

local function render()
	hud.gui:SetAttribute("MoveToSweep", autoEnabled)
	local capacity = Rules.Packs[packLevel.Value].capacity
	local full = dust.Value >= capacity
	local objective = if full then "hud.next.sell"
		elseif credits.Value >= Rules.Tools[2].cost and toolLevel.Value == 1 then "hud.next.upgrade"
		elseif dust.Value > 0 then "hud.next.fill"
		elseif usingTouch() and autoEnabled then "hud.next.auto"
		elseif not equipped then "hud.next.equip"
		else "hud.next.hold"
	local instruction = if player:GetAttribute("OnboardingProgress") == nil or hud.gui:GetAttribute("OnboardingOwnsObjective")
		then "" else hudText(objective)
	local index = player:GetAttribute("MoonZoneIndex") or 1
	local zone = Rules.Zones[index]
	local progress = zoneProgress:FindFirstChild(tostring(index))
	hud.update(credits.Value, dust.Value, capacity, progress and progress.Value or 0,
		progress and progress:GetAttribute("Total") or zone.columns * zone.rows,
		T("%s  ·  PACK %02d", T(Rules.Tools[toolLevel.Value].name), packLevel.Value), instruction, T(zone.name:upper()))
	if full and not wasFull then
		fx.sound("full")
	end
	if not full and cargoDistance then
		cargoDistance = nil
		hud.cargoStatus(nil)
	end
	wasFull = full
	action()
end

if touch then
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.15 then
			return
		end
		elapsed = 0
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local depot = shared:GetAttribute("OnboardingDepot")
		local distance = if usingTouch() and wasFull and root and depot then math.round((root.Position - depot).Magnitude) else nil
		if cargoDistance ~= distance then
			cargoDistance = distance
			hud.cargoStatus(if distance then hudText("hud.cargo.distance", {distance = distance}) else nil)
		end
	end)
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
			stop(tool)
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
	station = nil
	promptHolding = false
	equipped = nil
	autoEquipPending = true
	local previousHumanoid
	local function autoSweep()
		local humanoid = previousHumanoid
		if not humanoid or not humanoid.Parent then
			humanoid = character:FindFirstChildOfClass("Humanoid")
			previousHumanoid = humanoid
		end
		if not humanoid or humanoid.Health <= 0 or activeTool or pressedInput or time() < nextSweep then
			return
		end
		if not MobileSweep.canSweep(autoEnabled, usingTouch(), focused, humanoid.MoveDirection.Magnitude > 0, station ~= nil, wasFull) then
			return
		end
		if equipped then
			requestSweep()
		elseif autoEquipPending and not character:FindFirstChildOfClass("Tool") then
			nextSweep = time() + sweepPeriod
			equipSweeper(humanoid)
		end
	end
	if touch then
		table.insert(characterConnections, RunService.Heartbeat:Connect(autoSweep))
	end
	local function added(child)
		bind(child)
		if bindings[child] then
			equipped = child
			autoEquipPending = false
			render()
		end
	end
	table.insert(characterConnections, character.ChildAdded:Connect(added))
	table.insert(characterConnections, character.ChildRemoved:Connect(function(child)
		if child == equipped then
			stop(equipped)
			equipped = nil
			render()
		end
	end))
	for _, child in character:GetChildren() do
		added(child)
	end
	render()
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	local id = prompt:GetAttribute("MissionStation")
	if StationCard.supports(id) then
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

hud.action.InputBegan:Connect(function(input)
	if station or pressedInput or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then
		return
	end
	pressedInput = input
	if equipped then
		hud.hold(0)
		start(equipped)
	else
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			equipSweeper(humanoid)
		end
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

UserInputService.InputEnded:Connect(function(input)
	if input == pressedInput then
		release()
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	focused = false
	release()
	promptHolding = false
end)
UserInputService.WindowFocused:Connect(function()
	focused = true
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(render)
hud.gui:GetAttributeChangedSignal("OnboardingOwnsObjective"):Connect(render)
player:GetAttributeChangedSignal("OnboardingProgress"):Connect(function()
	task.defer(render)
end)
hud.autoSweep.Activated:Connect(function()
	autoEnabled = not autoEnabled
	if autoEnabled then
		autoEquipPending = true
	end
	release()
	render()
end)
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
player.CharacterRemoving:Connect(function()
	release()
	table.clear(prompts)
	station = nil
	promptHolding = false
	hud.showStation(nil)
end)
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	watchCharacter(player.Character)
end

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
render()
