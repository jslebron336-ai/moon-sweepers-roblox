local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local View = require(script.Parent.MissionView)
local StationView = require(script.Parent.StationView)
local Feedback = require(script.Parent.MissionFeedback)
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Rules = require(shared:WaitForChild("Rules"))
local Stations = require(shared:WaitForChild("StationPresentation"))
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
local terminal = StationView.create(player.PlayerGui, touch)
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
local wasFull = false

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
	terminal.hold(nil)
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
	if station ~= nearest and pressedInput then
		release()
	end
	if station ~= nearest then
		terminal.hold(nil)
	end
	station = nearest
	hud.setStationActive(station ~= nil)
	if not station then
		terminal.hide()
		if touch then
			hud.showAction(
				if equipped then T("SWEEP") else T("EQUIP"),
				if equipped then T("HOLD") else "",
				if equipped then View.amber else View.ice)
		else
			hud.showAction(nil)
		end
		return
	end

	local id = station:GetAttribute("MissionStation")
	local spec = Stations.byId[id]
	local input = prompts[station]
	local control = if input == Enum.ProximityPromptInputType.Touch then T("Hold to confirm")
		elseif input == Enum.ProximityPromptInputType.Gamepad then T("Hold %s", station.GamepadKeyCode.Name:gsub("^Button", ""))
		else T("Hold %s", station.KeyboardKeyCode.Name)
	local title, detail, cost
	if id == "depot" then
		title, detail = T("SELL DUST"), if dust.Value > 0 then T(spec.detail) else T("Cargo empty")
	elseif id == "rebirth" then
		title, detail = T(spec.action), T("MAX TOOL REQUIRED  /  +%d%% BASE SALES", Rules.RebirthBonus * 100)
	elseif id == "tools" or id == "storage" then
		local tiers = if id == "tools" then Rules.Tools else Rules.Packs
		local level = if id == "tools" then toolLevel.Value else packLevel.Value
		title = T(spec.detail)
		detail, cost = Stations.upgradeDetails(id, tiers, level, T)
	else
		title, detail = T(spec.action), T(spec.detail)
	end
	hud.showAction(nil)
	terminal.show(spec, T(spec.title), title, detail, cost, control,
		if input == Enum.ProximityPromptInputType.Touch then T("HOLD") else nil)
end

local function render()
	local capacity = Rules.Packs[packLevel.Value].capacity
	local full = dust.Value >= capacity
	local step = if player:GetAttribute("MoonGuideDismissed") then nil else player:GetAttribute("MoonOnboarding")
	local instruction = if step == "Sweep" then T("01  /  Equip your sweeper and hold to collect dust")
		elseif step == "Sell" and full then T("02  /  Walk to 01 Depot to sell automatically")
		elseif step == "Sell" then T("02  /  Fill your pack, then walk to 01 Depot")
		elseif step == "Upgrade" then T("03  /  Buy your first upgrade at 02 Tools")
		else ""
	local index = player:GetAttribute("MoonZoneIndex") or 1
	local zone = Rules.Zones[index]
	local progress = zoneProgress:FindFirstChild(tostring(index))
	hud.update(credits.Value, dust.Value, capacity, progress and progress.Value or 0,
		progress and progress:GetAttribute("Total") or zone.columns * zone.rows,
		T("%s  ·  PACK %02d", T(Rules.Tools[toolLevel.Value].name), packLevel.Value), T(zone.name:upper()))
	hud.guide(step, instruction)
	if full and not wasFull then
		fx.sound("full")
		hud.toast(T("Cargo full"), T("Return to 01 Depot to turn dust into credits."), View.amber, "!")
	end
	wasFull = full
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
	equipped = nil
	local function added(child)
		bind(child)
		if bindings[child] then
			equipped = child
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

ProximityPromptService.PromptShown:Connect(function(prompt, input)
	if Stations.byId[prompt:GetAttribute("MissionStation")] then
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
		terminal.hold(prompt.HoldDuration)
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt, owner)
	if prompt == station and owner == player then
		terminal.hold(nil)
	end
end)

local function pressAction(input)
	if pressedInput or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then
		return
	end
	pressedInput = input
	if station then
		pressedStation = station
		station:InputHoldBegin()
	elseif equipped then
		hud.hold(0)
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
end
hud.action.InputBegan:Connect(pressAction)
terminal.button.InputBegan:Connect(pressAction)
hud.skipGuide.Activated:Connect(function()
	player:SetAttribute("MoonGuideDismissed", true)
end)

UserInputService.InputEnded:Connect(function(input)
	if input == pressedInput then
		release()
	end
end)
UserInputService.WindowFocusReleased:Connect(release)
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
player:GetAttributeChangedSignal("MoonOnboarding"):Connect(render)
player:GetAttributeChangedSignal("MoonGuideDismissed"):Connect(render)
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
