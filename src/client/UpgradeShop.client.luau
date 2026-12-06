local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local ActionDock = require(script.Parent.ActionDock)
local Style = require(script.Parent.ButtonStyle)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local StationLayout = require(shared:WaitForChild("StationLayout"))
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local remote = shared:WaitForChild("UpgradeShop")
local inventory = player:WaitForChild("MoonInventory", 30)
local stats = player:WaitForChild("leaderstats", 30)
if not inventory or not stats then
	return
end
local credits = stats:WaitForChild("Credits")
local make, rgb = Style.make, Color3.fromRGB
local gold, pale, muted = rgb(255, 201, 119), rgb(237, 247, 255), rgb(172, 193, 214)

local launcher = ActionDock.add(playerGui, 0, "shop", T("SHOP"), gold)
local screen = make("ScreenGui", playerGui, {
	Name = "Lunar Upgrade Shop", ResetOnSpawn = false, DisplayOrder = 9,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false,
})
local backpackWasEnabled
local function setOpen(open)
	if screen.Enabled == open then
		return
	end
	if open then
		backpackWasEnabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	else
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, backpackWasEnabled)
	end
	screen.Enabled = open
end

local overlay = make("Frame", screen, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(4, 8, 19), BackgroundTransparency = 0.25,
	BorderSizePixel = 0, Active = true,
})
local card = make("Frame", overlay, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(378, 290), BackgroundColor3 = Style.ink, BorderSizePixel = 0,
})
make("UICorner", card, { CornerRadius = UDim.new(0, 17) })
make("UIStroke", card, { Color = gold, Transparency = 0.45, Thickness = 1.5 })
local scale = make("UIScale", card, { Scale = 1 })
local function fit()
	local size = overlay.AbsoluteSize
	scale.Scale = math.clamp(math.min((size.X - 20) / 378, (size.Y - 12) / 290), 0.55, 1)
end
overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local function text(class, parent, x, y, width, height, title, fontSize, tint)
	local label = make(class, parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height),
		Text = title, Font = Enum.Font.SourceSansBold, TextSize = fontSize, TextColor3 = tint,
		TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
	})
	return label
end

text("TextLabel", card, 16, 12, 266, 36, T("Upgrade Shop"), 27, pale)
local balance = text("TextLabel", card, 16, 49, 300, 20, "", 16, gold)
text("TextLabel", card, 16, 255, 346, 24, T("Buy upgrades inside their stations."), 15, muted)
local close = text("TextButton", card, 314, 12, 48, 44, "×", 28, pale)
close.TextXAlignment = Enum.TextXAlignment.Center
close.Modal = true
close.Activated:Connect(function()
	setOpen(false)
	player:SetAttribute("MoonUpgradeWaypoint", nil)
end)

local rows = {}
local function canBuyHere(target)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local terminal = shared:GetAttribute(target .. "Terminal")
	if not root or not terminal then
		return false
	end
	local offset = terminal:PointToObjectSpace(root.Position)
	return StationLayout.inReach(offset.X, offset.Y, offset.Z, StationLayout.activationDistance + 1)
end

local function render()
	balance.Text = T("BALANCE   %d CR", credits.Value)
	for _, row in rows do
		local tier = row.level.Value
		local nextTier = row.tiers[tier + 1]
		local free = row.id == "storage" and tier + 1 == Rules.EarlyLoop.freePackLevel
			and player:GetAttribute("MoonFreePackUpgrade") == true
		local cost = if free then 0 elseif nextTier then nextTier.cost else 0
		row.heading.Text = if nextTier then T("Level %d → %d", tier, tier + 1) else T("MAX LEVEL")
		row.detail.Text = if not nextTier then "" elseif row.id == "tools"
			then T(nextTier.name) .. " · " .. T("%d CR", nextTier.cost)
			else T("%.1f KG", nextTier.capacity * Rules.DustKgPerUnit) .. " · " .. (if free then T("FREE") else T("%d CR", cost))
		row.label.Text = if not row.near then T("FIND STATION") elseif free then T("CLAIM")
			elseif nextTier and credits.Value < cost then T("NEED %d MORE CR", cost - credits.Value) else T("BUY")
		row.button.Visible = nextTier ~= nil
		row.button.Interactable = not row.near or (nextTier ~= nil and credits.Value >= cost)
	end
end

for index, config in {
	{ id = "tools", target = "Upgrade", name = "02 Tools", level = "ToolLevel", tiers = Rules.Tools },
	{ id = "storage", target = "Backpack", name = "03 Backpack", level = "PackLevel", tiers = Rules.Packs },
} do
	local tile = make("Frame", card, {
		Position = UDim2.fromOffset(16, 78 + (index - 1) * 88), Size = UDim2.fromOffset(346, 80),
		BackgroundColor3 = rgb(35, 55, 77), BorderSizePixel = 0,
	})
	make("UICorner", tile, { CornerRadius = UDim.new(0, 12) })
	text("TextLabel", tile, 12, 4, 204, 25, T(config.name), 20, pale)
	local heading = text("TextLabel", tile, 12, 30, 204, 19, "", 16, gold)
	local detail = text("TextLabel", tile, 12, 50, 204, 22, "", 15, muted)
	local button = make("TextButton", tile, {
		Position = UDim2.fromOffset(222, 15), Size = UDim2.fromOffset(114, 51), Text = "",
		BackgroundColor3 = gold, BorderSizePixel = 0,
	})
	local face = Style.face(button, UDim.new(0, 10), false, true)
	local label = text("TextLabel", face, 4, 0, 106, 44, "", 15, Style.ink)
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	make("UITextSizeConstraint", label, { MaxTextSize = 15 })
	local level = inventory:WaitForChild(config.level)
	local row = { id = config.id, target = config.target, tiers = config.tiers, level = level, heading = heading, detail = detail,
		button = button, label = label, near = false }
	rows[config.id] = row
	button.Activated:Connect(function()
		if not config.tiers[level.Value + 1] then
			return
		end
		if canBuyHere(config.target) then
			remote:FireServer(config.id, level.Value)
		else
			player:SetAttribute("MoonUpgradeWaypoint", config.target)
			setOpen(false)
		end
	end)
	level.Changed:Connect(function()
		if player:GetAttribute("MoonUpgradeWaypoint") == config.target then
			player:SetAttribute("MoonUpgradeWaypoint", nil)
		end
		render()
	end)
end

local function refreshStations()
	local changed = false
	local waypoint = player:GetAttribute("MoonUpgradeWaypoint")
	for _, row in rows do
		local near = canBuyHere(row.target)
		if near and row.target == waypoint then
			player:SetAttribute("MoonUpgradeWaypoint", nil)
		end
		if near ~= row.near then
			row.near = near
			changed = true
		end
	end
	return changed
end
credits.Changed:Connect(render)
player:GetAttributeChangedSignal("MoonFreePackUpgrade"):Connect(render)
launcher.Activated:Connect(function()
	refreshStations()
	render()
	setOpen(true)
end)
task.spawn(function()
	while task.wait(0.1) do
		if (screen.Enabled or player:GetAttribute("MoonUpgradeWaypoint")) and refreshStations() and screen.Enabled then
			render()
		end
	end
end)
player.CharacterAdded:Connect(function()
	setOpen(false)
	player:SetAttribute("MoonUpgradeWaypoint", nil)
end)
