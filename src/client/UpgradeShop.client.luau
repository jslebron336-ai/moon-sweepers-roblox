local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local ActionDock = require(script.Parent.ActionDock)
local Style = require(script.Parent.ButtonStyle)
local Art = require(script.Parent.MenuArt)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local Tree = require(shared:WaitForChild("UpgradeTree"))
local SweepPattern = require(shared:WaitForChild("SweepPattern"))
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
	Size = UDim2.fromOffset(460, 367), BackgroundColor3 = Style.ink, BorderSizePixel = 0,
})
make("UICorner", card, { CornerRadius = UDim.new(0, 17) })
make("UIStroke", card, { Color = gold, Transparency = 0.45, Thickness = 1.5 })
local scale = make("UIScale", card, { Scale = 1 })
local function fit()
	local size = overlay.AbsoluteSize
	scale.Scale = math.min(1, math.max(0.1, math.min((size.X - 16) / 460, (size.Y - 12) / 367)))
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

local cyan = rgb(112, 245, 223)
local function block(parent, x, y, width, height, tint, radius)
	local frame = make("Frame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = tint, BorderSizePixel = 0,
	})
	make("UICorner", frame, { CornerRadius = UDim.new(0, radius) })
	return frame
end

local header = block(card, 7, 7, 446, 44, gold, 11)
text("TextLabel", header, 11, 0, 360, 44, T("Upgrade Tree"), 27, Style.ink)
local balance = text("TextLabel", card, 17, 55, 216, 23, "", 17, gold)
local runNote = text("TextLabel", card, 233, 55, 210, 23, T("Upgrades reset on Rebirth"), 15, muted)
runNote.TextXAlignment = Enum.TextXAlignment.Right
local close = text("TextButton", header, 402, 0, 44, 44, "×", 29, Style.ink)
close.TextXAlignment = Enum.TextXAlignment.Center
close.Modal = true
close.Activated:Connect(function()
	setOpen(false)
	player:SetAttribute("MoonUpgradeWaypoint", nil)
end)

local rows = {}
local selected, selectedTier
local routedSelection = false
local graph = block(card, 11, 84, 438, 143, rgb(13, 23, 43), 11)
local root = block(graph, 7, 92, 44, 44, gold, 22)
block(root, 10, 11, 24, 17, Style.ink, 3)
block(root, 13, 14, 18, 11, cyan, 2)
block(root, 16, 29, 12, 4, Style.ink, 2)
local details = block(card, 11, 235, 438, 120, rgb(13, 23, 43), 11)
local selectedArt = Art.image(details, nil, UDim2.fromOffset(352, 28), UDim2.fromOffset(38, 29))
local currentArt = Art.image(details, nil, UDim2.fromOffset(302, 28), UDim2.fromOffset(38, 29))
local heading = text("TextLabel", details, 12, 4, 410, 24, "", 20, pale)
local comparison = {}
for i = 1, 4 do
	comparison[i] = text("TextLabel", details, 12, 25 + i * 17, 246, 19, "", 16, pale)
end
local status = text("TextLabel", details, 12, 26, 240, 18, "", 15, muted)
local buy = text("TextButton", details, 267, 57, 159, 43, "", 18, Style.ink)
buy.BackgroundTransparency = 0
buy.TextXAlignment = Enum.TextXAlignment.Center
buy.TextScaled = true
make("UICorner", buy, { CornerRadius = UDim.new(0, 8) })
make("UITextSizeConstraint", buy, { MaxTextSize = 18 })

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

local function price(row, tier)
	return Tree.price(tier, row.level.Value, row.tiers[tier].cost, Rules.EarlyLoop.freePackLevel,
		row.id == "storage" and player:GetAttribute("MoonFreePackUpgrade") == true)
end

local function rowArt(row, tier)
	return if row.art then Art.upgrades[row.art] else Art[row.id][tier]
end

local function render()
	balance.Text = T("BALANCE   %d CR", credits.Value)
	for _, row in rows do
		row.lane.Visible = row == selected
		row.tab.BackgroundColor3 = if row == selected then row.tint else rgb(31, 44, 68)
		row.tabLabel.TextColor3 = if row == selected then Style.ink else pale
		for tier, node in row.nodes do
			local state = Tree.state(row.level.Value, tier)
			local focus = selected == row and selectedTier == tier
			node.button.BackgroundColor3 = if focus then row.tint elseif state == "Owned" then rgb(41, 92, 94)
				elseif state == "Available" then rgb(44, 67, 99) else rgb(31, 44, 68)
			node.stroke.Transparency = if focus or state == "Available" then 0 else 0.76
			local cost = price(row, tier)
			node.price.Text = if cost == 0 then T("FREE") else T("%d CR", cost)
			node.tier.TextColor3 = if focus then Style.ink else pale
			node.price.TextColor3 = if focus then Style.ink else muted
		end
	end
	if not selected then return end
	local tier, row = selectedTier, selected
	selectedArt.Image = Art.content(rowArt(row, tier))
	currentArt.Image = if row.art then "" else Art.content(rowArt(row, tier - 1))
	local state, cost = Tree.state(row.level.Value, tier), price(row, tier)
	heading.Text = if row.id == "tools" then T(row.tiers[tier - 1].name) .. "  →  " .. T(row.tiers[tier].name)
		else T(row.name) .. "  ·  " .. T("Level %d → %d", tier - 1, tier)
	status.Text = if state == "Locked" then T("Requires level %d", tier - 1) else T(state)
	local stats = Tree.comparison(Rules, row.id, tier, SweepPattern.previewBox)
	for i, label in comparison do
		label.Text = if stats[i] then T(table.unpack(stats[i])) else ""
	end
	buy.Text = if state ~= "Available" then T(state) elseif not row.near then T("FIND STATION")
		elseif cost == 0 then T("CLAIM") elseif credits.Value < cost then T("NEED %d MORE CR", cost - credits.Value)
		else T("Buy · %d CR", cost)
	buy.Interactable = state == "Available" and (not row.near or credits.Value >= cost)
	buy.BackgroundColor3 = if buy.Interactable then row.tint else rgb(95, 114, 141)
end

local branches = {
	{ id = "tools", target = "Upgrade", name = "02 Tools", level = "ToolLevel", tiers = Rules.Tools, tint = gold },
	{ id = "storage", target = "Backpack", name = "Canister", level = "PackLevel", tiers = Rules.Packs, tint = cyan },
}
for _, branch in Tree.specialties do
	table.insert(branches, { id = branch.id, target = "Upgrade", name = branch.name, tiers = branch.tiers, tint = cyan, art = branch.art })
end
for index, config in branches do
	local attribute = "MoonRunUpgrade_" .. config.id
	local level = if config.level then inventory:WaitForChild(config.level) else { Value = player:GetAttribute(attribute) or 1 }
	local row = { id = config.id, target = config.target, name = config.name, tiers = config.tiers,
		level = level, tint = config.tint, nodes = {}, near = false, art = config.art }
	rows[config.id] = row
	local tab = text("TextButton", graph, 7 + ((index - 1) % 4) * 106, 6 + math.floor((index - 1) / 4) * 40,
		102, 36, "", 16, pale)
	tab.BackgroundTransparency = 0
	make("UICorner", tab, { CornerRadius = UDim.new(0, 7) })
	Art.image(tab, rowArt(row, 1), UDim2.fromOffset(4, 7), UDim2.fromOffset(22, 22))
	local tabLabel = text("TextLabel", tab, 28, 0, 70, 36, T(row.name), 16, pale)
	tabLabel.TextScaled = true
	make("UITextSizeConstraint", tabLabel, { MaxTextSize = 16 })
	row.tab, row.tabLabel = tab, tabLabel
	local lane = make("Frame", graph, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	row.lane = lane
	local y = 114
	local wire = row.tint:Lerp(Style.ink, 0.44)
	block(lane, 50, y - 1, 37 + (#row.tiers - 2) * 62, 3, wire, 2)
	for tier = 2, #row.tiers do
		local x = 60 + (tier - 2) * 62
		local node = text("TextButton", lane, x, y - 21, 54, 42, "", 17, pale)
		node.BackgroundTransparency = 0
		node.BorderSizePixel = 0
		make("UICorner", node, { CornerRadius = UDim.new(0, 13) })
		local stroke = make("UIStroke", node, { Color = row.tint, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		Art.image(node, rowArt(row, tier), UDim2.fromOffset(5, 0), UDim2.fromOffset(24, 23))
		local number = text("TextLabel", node, 28, 0, 24, 23, tostring(tier), 16, pale)
		local cost = text("TextLabel", node, 2, 22, 50, 17, "", 13, muted)
		number.TextXAlignment, cost.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
		cost.TextScaled = true
		make("UITextSizeConstraint", cost, { MaxTextSize = 13 })
		row.nodes[tier] = { button = node, stroke = stroke, tier = number, price = cost }
		node.Activated:Connect(function()
			selected, selectedTier = row, tier
			render()
		end)
	end
	tab.Activated:Connect(function()
		selected, selectedTier = row, math.min(level.Value + 1, #row.tiers)
		render()
	end)
	local changed = if config.level then level.Changed else player:GetAttributeChangedSignal(attribute)
	changed:Connect(function()
		if not config.level then level.Value = player:GetAttribute(attribute) or 1 end
		if player:GetAttribute("MoonUpgradeWaypoint") == config.target then
			player:SetAttribute("MoonUpgradeWaypoint", nil)
		end
		if selected == row and selectedTier <= level.Value then
			selectedTier = math.clamp(level.Value + 1, 2, #row.tiers)
		end
		render()
	end)
end

buy.Activated:Connect(function()
	local row, tier = selected, selectedTier
	if not row or tier ~= row.level.Value + 1 then return end
	if not canBuyHere(row.target) then
		routedSelection = true
		player:SetAttribute("MoonUpgradeWaypoint", row.target)
		setOpen(false)
	elseif credits.Value >= price(row, tier) then
		remote:FireServer(row.id, row.level.Value)
	end
end)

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
	selected, selectedTier = Tree.openSelection(rows, player:GetAttribute("MoonOnboarding"), if routedSelection then selected else nil, selectedTier)
	routedSelection = false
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
	routedSelection = false
	setOpen(false)
	player:SetAttribute("MoonUpgradeWaypoint", nil)
end)
