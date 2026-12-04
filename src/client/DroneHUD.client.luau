local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ActionDock = require(script.Parent.ActionDock)
local MissionLayout = require(script.Parent.MissionLayout)

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local DroneConfig = require(shared:WaitForChild("DroneConfig"))
local Rules = require(shared:WaitForChild("Rules"))
local remote = shared:WaitForChild("DroneShop")
local stats = player:WaitForChild("leaderstats", 30)
if not stats then
	warn("Moon Sweepers: drone HUD could not find leaderstats.")
	return
end
local credits = stats:WaitForChild("Credits", 30)
local dust = stats:WaitForChild("Dust", 30)
if not credits or not dust then
	warn("Moon Sweepers: drone HUD could not find Credits or Dust.")
	return
end
local pack = player:WaitForChild("MoonInventory"):WaitForChild("PackLevel")

local navy = Color3.fromRGB(18, 26, 43)
local blue = Color3.fromRGB(35, 55, 77)
local line = Color3.fromRGB(70, 107, 133)
local ice = Color3.fromRGB(131, 232, 255)
local white = Color3.fromRGB(237, 247, 255)
local muted = Color3.fromRGB(172, 193, 214)
local amber = Color3.fromRGB(255, 200, 102)

local function make(class, parent, properties)
	local object = Instance.new(class)
	for key, value in properties do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function corner(object, radius)
	make("UICorner", object, {CornerRadius = UDim.new(0, radius)})
end

local function surface(parent, position, size, color, radius)
	local object = make("Frame", parent, {
		Position = position, Size = size, BackgroundColor3 = color, BorderSizePixel = 0,
	})
	corner(object, radius)
	return object
end

local function label(parent, x, y, w, h, text, size, color, bold)
	return make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, Text = text, TextColor3 = color, TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
		Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium,
	})
end

local function droneIcon(parent, x, y, size)
	local icon = surface(parent, UDim2.fromOffset(x, y), UDim2.fromOffset(size, size), blue, 10)
	make("UIStroke", icon, {Color = line, Transparency = 0.35})
	surface(icon, UDim2.fromScale(0.18, 0.44), UDim2.fromScale(0.64, 0.09), ice, 4)
	surface(icon, UDim2.fromScale(0.13, 0.37), UDim2.fromScale(0.15, 0.24), ice, 5)
	surface(icon, UDim2.fromScale(0.72, 0.37), UDim2.fromScale(0.15, 0.24), ice, 5)
	surface(icon, UDim2.fromScale(0.31, 0.32), UDim2.fromScale(0.38, 0.34), ice, 6)
	surface(icon, UDim2.fromScale(0.43, 0.41), UDim2.fromScale(0.14, 0.14), navy, 5)
end

local function button(parent, x, y, w, h, text, color, textColor, size)
	local object = make("TextButton", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color, TextColor3 = textColor, BorderSizePixel = 0,
		Text = text, TextSize = size, Font = Enum.Font.GothamBold,
		AutoButtonColor = false, Selectable = true, Modal = true,
	})
	corner(object, 11)
	local scale = make("UIScale", object, {Scale = 1})
	local hovered = false
	local focused = false
	local pressed = false
	local tween
	local function animate()
		if tween then
			tween:Cancel()
		end
		tween = TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			Scale = if pressed then 0.96 elseif hovered or focused then 1.025 else 1,
		})
		tween:Play()
	end
	object.MouseEnter:Connect(function()
		hovered = true
		animate()
	end)
	object.MouseLeave:Connect(function()
		hovered, pressed = false, false
		animate()
	end)
	object.SelectionGained:Connect(function()
		focused = true
		animate()
	end)
	object.SelectionLost:Connect(function()
		focused, pressed = false, false
		animate()
	end)
	object.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressed = true
			animate()
		end
	end)
	object.InputEnded:Connect(function()
		pressed = false
		animate()
	end)
	return object
end

local playerGui = player:WaitForChild("PlayerGui")
local gui = make("ScreenGui", playerGui, {
	Name = "Lunar Drone Bay", ResetOnSpawn = false, DisplayOrder = 10,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
})
local layout = make("Frame", gui, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})
local status = surface(layout, UDim2.new(1, -14, 0, 95), UDim2.fromOffset(190, 52), navy, 10)
status.AnchorPoint = Vector2.new(1, 0)
status.Visible = false
make("UIStroke", status, {Color = line})
droneIcon(status, 9, 9, 34)
label(status, 53, 8, 132, 16, T("KESTREL MK I"), 12, white, true)
local state = label(status, 53, 26, 132, 17, T("AUTO SWEEP ONLINE"), 10, ice, true)

local veil = make("Frame", layout, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(6, 12, 25),
	BackgroundTransparency = 0.27, BorderSizePixel = 0, Active = true, Visible = false,
})
local card = surface(veil, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(350, 282), navy, 18)
card.AnchorPoint = Vector2.new(0.5, 0.5)
make("UIStroke", card, {Color = line, Thickness = 1.5})
make("UIGradient", card, {
	Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(172, 200, 238)),
	Rotation = 72,
})
local scale = make("UIScale", card, {Scale = 1})
droneIcon(card, 17, 17, 50)
label(card, 79, 16, 200, 18, T("OUTPOST 07 / DRONE BAY"), 11, ice, true)
label(card, 79, 34, 220, 29, T("Kestrel Mk I"), 24, white, true)
local close = button(card, 282, 13, 54, 52, "×", blue, white, 25)

local copy = label(card, 17, 75, 314, 40, T("Follows you and sweeps dust straight into your cargo."), 14, white, false)
copy.TextWrapped = true
copy.TextYAlignment = Enum.TextYAlignment.Top
local function badge(x, text)
	local tile = surface(card, UDim2.fromOffset(x, 118), UDim2.fromOffset(151, 33), blue, 8)
	local tag = label(tile, 0, 0, 151, 33, text, 11, ice, true)
	tag.TextXAlignment = Enum.TextXAlignment.Center
end
badge(17, T("%g s / SWEEP", DroneConfig.SweepInterval))
badge(182, T("%d STUD RANGE", DroneConfig.reach))

local balance = label(card, 17, 159, 315, 21, "", 13, white, true)
local deploy = button(card, 17, 188, 316, 53, "", ice, navy, 15)
local deploymentNote = if DroneConfig.FreeTrialEnabled
	then ("First drone free at tool Lv %d after %g min."):format(DroneConfig.FreeTrialToolLevel, DroneConfig.FreeTrialSeconds / 60)
	else T("One deployment per server visit.")
local note = label(card, 17, 247, 316, 20, deploymentNote, 11, muted, false)
note.TextXAlignment = Enum.TextXAlignment.Center

local chime = make("Sound", SoundService, {
	Name = "Drone deployment chime", SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.45,
})
local pending = false
local requestId = 0
local backpackWasEnabled

local function setOpen(open)
	if open == veil.Visible then
		return
	end
	veil.Visible = open
	if open then
		backpackWasEnabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	else
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, backpackWasEnabled)
	end
end

local dockPosition, dockSize
local function updateStatusVisibility()
	local overlapsDock = false
	if dockPosition and dockSize then
		local position, size = status.AbsolutePosition, status.AbsoluteSize
		overlapsDock = MissionLayout.overlaps(position.X, position.Y, size.X, size.Y,
			dockPosition.X, dockPosition.Y, dockSize.X, dockSize.Y)
	end
	status.Visible = player:GetAttribute("DroneDeployed") == true and not overlapsDock
		and not playerGui:GetAttribute("CompactStationCard")
end

local function update()
	local owned = player:GetAttribute("DroneDeployed") == true
	local hasFunds = credits.Value >= DroneConfig.Price
	updateStatusVisibility()
	local full = dust.Value >= Rules.Packs[pack.Value].capacity
	state.Text = if full then T("CARGO FULL • SELL AT DEPOT") else T("AUTO SWEEP ONLINE")
	state.TextColor3 = if full then amber else ice
	balance.Text = T("BALANCE   %d CR", credits.Value)
	deploy.Text = if owned then T("ALREADY DEPLOYED") elseif pending then T("DEPLOYING…") elseif hasFunds
		then T("DEPLOY   •   %d CR", DroneConfig.Price)
		else T("%d CR MORE NEEDED", DroneConfig.Price - credits.Value)
	deploy.BackgroundColor3 = if owned or pending or not hasFunds then blue else ice
	deploy.TextColor3 = if owned or pending or not hasFunds then white else navy
end

local function fit()
	local size = layout.AbsoluteSize
	scale.Scale = math.clamp(math.min((size.X - 20) / 350, (size.Y - 12) / 282), 0.84, 1)
	local portrait = size.X < 660 and size.Y >= 420
	status.AnchorPoint = if portrait then Vector2.new(0.5, 1) else Vector2.new(1, 0)
	status.Position = if portrait then UDim2.new(0.5, 0, 1, -174)
		elseif size.X < 660 then UDim2.new(1, -14, 0, 136)
		else UDim2.new(1, -14, 0, if size.Y < 450 then 64 else 95)
end

layout:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
if UserInputService.TouchEnabled then
	ActionDock.observeBounds(function(position, size)
		dockPosition, dockSize = position, size
		updateStatusVisibility()
	end)
	status:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateStatusVisibility)
	status:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateStatusVisibility)
end
for _, value in {credits, dust, pack} do
	value.Changed:Connect(update)
end
player:GetAttributeChangedSignal("DroneDeployed"):Connect(update)
playerGui:GetAttributeChangedSignal("CompactStationCard"):Connect(updateStatusVisibility)
player.CharacterAdded:Connect(function()
	setOpen(false)
end)
close.Activated:Connect(function()
	setOpen(false)
end)
deploy.Activated:Connect(function()
	if pending or player:GetAttribute("DroneDeployed") or credits.Value < DroneConfig.Price then
		return
	end
	pending = true
	requestId += 1
	local id = requestId
	update()
	remote:FireServer()
	task.delay(3, function()
		if id == requestId and pending then
			pending = false
			update()
		end
	end)
end)

remote.OnClientEvent:Connect(function(action, message)
	if action == "OPEN" then
		note.Text = deploymentNote
		note.TextColor3 = muted
		setOpen(true)
	elseif action == "DEPLOYED" then
		pending = false
		setOpen(false)
		chime:Play()
	elseif action == "ERROR" then
		pending = false
		note.Text = message
		note.TextColor3 = amber
	end
	update()
end)

fit()
update()
