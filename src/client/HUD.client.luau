local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local View = require(script.Parent.MissionView)
local Feedback = require(script.Parent.MissionFeedback)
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
	station = nearest
	if not station then
		if touch then
			hud.showAction(
				if equipped then T("HOLD TO SWEEP") else T("EQUIP SWEEPER"),
				if equipped then T("Collect dust as you move") else T("Tap to get your tool ready"),
				View.ice)
		else
			hud.showAction(nil)
		end
		return
	end

	local id = station:GetAttribute("MissionStation")
	local input = prompts[station]
	local control = if touch then T("Hold to confirm")
		elseif input == Enum.ProximityPromptInputType.Gamepad then T("Hold %s", station.GamepadKeyCode.Name:gsub("^Button", ""))
		else T("Hold %s", station.KeyboardKeyCode.Name)
	local title, info, tint
	if id == "depot" then
		title, info, tint = T("SELL DUST"), if dust.Value > 0 then T("Convert cargo to credits") else T("Cargo empty"), View.ice
	elseif id == "drone" then
		title, info, tint = T("OPEN DRONE BAY"), T("Kestrel Mk I"), View.ice
	else
		local nextTier = if id == "tools" then Rules.Tools[toolLevel.Value + 1] else Rules.Packs[packLevel.Value + 1]
		title = if id == "tools" then T("UPGRADE SWEEPER") else T("UPGRADE CARGO")
		info, tint = if nextTier then T("%d CR", nextTier.cost) else T("MAX LEVEL"),
			if id == "tools" then View.amber else View.lilac
	end
	hud.showAction(title, control .. "  ·  " .. info, tint)
end

local function render()
	local capacity = Rules.Packs[packLevel.Value].capacity
	local full = dust.Value >= capacity
	local step = player:GetAttribute("MoonOnboarding")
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
		T("%s  ·  PACK %02d", T(Rules.Tools[toolLevel.Value].name), packLevel.Value), instruction, T(zone.name:upper()))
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
