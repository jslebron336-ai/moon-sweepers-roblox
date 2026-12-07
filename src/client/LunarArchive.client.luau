local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Style = require(script.Parent.ButtonStyle)
local Art = require(script.Parent.MenuArt)
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
while shared:GetAttribute("MoonMetaEnabled") == nil do
	shared:GetAttributeChangedSignal("MoonMetaEnabled"):Wait()
end
if not shared:GetAttribute("MoonMetaEnabled") then return end

local Meta = require(shared:WaitForChild("LunarMeta"))
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local remote = shared:WaitForChild("LunarMetaAction")
local gui = player:WaitForChild("PlayerGui")
local make, rgb = Style.make, Color3.fromRGB
local mint, gold = rgb(121, 239, 192), rgb(255, 202, 123)
local paper, muted = rgb(235, 246, 255), rgb(168, 191, 217)
local rowColor = rgb(31, 48, 72)

local function round(object, radius)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius) })
end

local function text(parent, class, caption, position, size, fontSize, color)
	local item = make(class, parent, {
		Position = position, Size = size, Text = caption, AutoLocalize = false,
		BackgroundTransparency = 1, TextScaled = true, Font = Enum.Font.SourceSansBold, TextColor3 = color,
	})
	make("UITextSizeConstraint", item, { MaxTextSize = fontSize })
	return item
end

local screen = make("ScreenGui", gui, {
	Name = "Lunar Archive", Enabled = false, ResetOnSpawn = false, DisplayOrder = 10,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
})
local shade = make("Frame", screen, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.ink, BackgroundTransparency = 0.35, Active = true,
})
local card = make("Frame", shade, {
	Size = UDim2.new(1, -16, 1, -14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Style.ink,
})
round(card, 14)
make("UISizeConstraint", card, { MaxSize = Vector2.new(602, 510) })
make("UIStroke", card, { Color = mint, Transparency = 0.3 })
local header = make("Frame", card, {
	Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 36), BackgroundColor3 = mint,
})
round(header, 10)
local title = text(header, "TextLabel", T("Lunar Archive"), UDim2.fromOffset(10, 0), UDim2.new(1, -64, 1, 0), 27, Style.ink)
title.TextXAlignment = Enum.TextXAlignment.Left
local close = text(header, "TextButton", "×", UDim2.new(1, -39, 0, 0), UDim2.fromOffset(36, 36), 26, Style.ink)
close.Modal = true
local wallet = text(card, "TextLabel", "", UDim2.fromOffset(12, 46), UDim2.new(1, -24, 0, 22), 18, gold)
wallet.TextXAlignment = Enum.TextXAlignment.Left
local function tab(label, x, offset)
	local item = text(card, "TextButton", T(label), UDim2.new(x, offset, 0, 73), UDim2.new(0.5, -13, 0, 30), 18, paper)
	item.BackgroundTransparency = 0
	round(item, 7)
	return item
end
local upgradesTab = tab("Permanent upgrades", 0, 10)
local classesTab = tab("Space classes", 0.5, 3)
local list = make("ScrollingFrame", card, {
	Position = UDim2.fromOffset(10, 112), Size = UDim2.new(1, -20, 1, -145),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = mint,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.fromOffset(0, 0),
})
make("UIListLayout", list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
local foot = text(card, "TextLabel", "", UDim2.new(0, 12, 1, -28), UDim2.new(1, -24, 0, 22), 15, muted)
foot.TextXAlignment = Enum.TextXAlignment.Left

local rows = {}
local function row(group, index, name, action, stat)
	local box = make("Frame", list, {
		Size = UDim2.new(1, -8, 0, 64), LayoutOrder = index, BackgroundColor3 = rowColor,
	})
	round(box, 8)
	local offset = if index == 0 then 10 else 50
	if index ~= 0 then Art.image(box, Art[group][index], UDim2.fromOffset(5, 11), UDim2.fromOffset(40, 40)) end
	local heading = text(box, "TextLabel", name, UDim2.fromOffset(offset, 5), UDim2.new(0.64, -offset - 6, 0, 25), 20, paper)
	local detail = text(box, "TextLabel", "", UDim2.fromOffset(offset, 31), UDim2.new(0.64, -offset - 6, 0, 26), 15, muted)
	heading.TextXAlignment, detail.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
	local button = text(box, "TextButton", "", UDim2.new(0.64, 0, 0, 10), UDim2.new(0.36, -9, 0, 44), 16, Style.ink)
	button.BackgroundTransparency = 0
	round(button, 7)
	local item = { group = group, box = box, detail = detail, button = button, action = action, stat = stat, target = index }
	table.insert(rows, item)
	button.Activated:Connect(function()
		remote:FireServer(item.action, item.stat, item.target)
	end)
end

for i, item in Meta.Balance.upgrades do row("upgrades", i, T(item.name), "upgrade", item.stat) end
row("classes", 0, T("No class"), "equip", "")
for i, class in Meta.Balance.classes do row("classes", i, T(class.title), "unlock", "") end

local selected = "upgrades"
local failed = false
local backpackWasEnabled
local function render()
	local shards = player:GetAttribute("MoonShards")
	local unlocked = player:GetAttribute("MoonClassesUnlocked") or 0
	local equipped = player:GetAttribute("MoonClassEquipped") or 0
	wallet.Text = if shards == nil then T("Shard balance unavailable") else T("%d Lunar Shards", shards)
	foot.Text = if failed then T("Archive unavailable. Try again.")
		elseif selected == "classes" then T("Unlock classes in order. Equip one passive.")
		else T("Upgrades carry across saves and rebirths.")
	upgradesTab.BackgroundColor3 = if selected == "upgrades" then rgb(53, 105, 100) else rowColor
	classesTab.BackgroundColor3 = if selected == "classes" then rgb(53, 105, 100) else rowColor
	for index, item in rows do
		item.box.Visible = item.group == selected
		local cost, label
		if item.group == "upgrades" then
			local upgrade = Meta.Balance.upgrades[index]
			local level = player:GetAttribute("MoonMetaLevel_" .. item.stat) or 0
			item.target = level + 1
			cost = upgrade.costs[item.target]
			item.detail.Text = T(if cost then "Lv %d/%d · Next: %s" else "Lv %d/%d · %s", level, #upgrade.costs,
				Meta.effectText(T, item.stat, upgrade.step * (if cost then item.target else level)))
			label = if cost then T("%d Shards", cost) else T("Max level")
		else
			local class = Meta.Balance.classes[item.target]
			item.detail.Text = if class then Meta.effectText(T, class.stat, class.bonus) else T("No passive")
			if item.target == equipped then label = T("Equipped")
			elseif item.target <= unlocked then
				item.action, cost, label = "equip", 0, T("Equip")
			elseif item.target == unlocked + 1 then
				item.action, cost = "unlock", class.cost
				label = T("%d Shards", cost)
			else label = T("Locked") end
		end
		local enabled = shards ~= nil and cost ~= nil and shards >= cost
		item.button.Interactable = enabled
		item.button.BackgroundColor3 = if enabled then mint else rgb(70, 88, 111)
		item.button.TextColor3 = if enabled then Style.ink else paper
		item.button.Text = label
	end
end

local function select(group)
	selected, failed = group, false
	list.CanvasPosition = Vector2.zero
	render()
end
upgradesTab.Activated:Connect(function() select("upgrades") end)
classesTab.Activated:Connect(function() select("classes") end)
local function setOpen(enabled)
	if enabled == screen.Enabled then return end
	screen.Enabled = enabled
	if enabled then
		local ok, previous = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack)
		if ok then
			backpackWasEnabled = previous
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false)
		end
		select("upgrades")
	elseif backpackWasEnabled ~= nil then
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, backpackWasEnabled)
		backpackWasEnabled = nil
	end
end
close.Activated:Connect(function() setOpen(false) end)
player.CharacterAdded:Connect(function() setOpen(false) end)
remote.OnClientEvent:Connect(function(action)
	if action == "open" then setOpen(true)
	elseif action == "error" and screen.Enabled then
		failed = true
		render()
	end
end)
player.AttributeChanged:Connect(function(name)
	if screen.Enabled and (name == "MoonShards" or name == "MoonClassesUnlocked" or name == "MoonClassEquipped"
		or string.sub(name, 1, #"MoonMetaLevel_") == "MoonMetaLevel_") then
		failed = false
		render()
	end
end)

local watchers = {}
local function watch(member)
	local billboard
	local function update()
		local character = member.Character
		local head = character and character:FindFirstChild("Head")
		local class = Meta.Balance.classes[member:GetAttribute("MoonClassEquipped") or 0]
		if billboard then
			billboard:Destroy()
			billboard = nil
		end
		if not head or not class then return end
		billboard = make("BillboardGui", head, {
			Name = "Moon Class Title", Adornee = head, Size = UDim2.fromOffset(148, 22),
			StudsOffset = Vector3.new(0, 2.7, 0), MaxDistance = 60,
		})
		local plaque = text(billboard, "TextLabel", T(class.title), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 16, mint)
		plaque.BackgroundColor3, plaque.BackgroundTransparency = Style.ink, 0.2
		round(plaque, 6)
	end
	watchers[member] = {
		member:GetAttributeChangedSignal("MoonClassEquipped"):Connect(update),
		member.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head")
			if member.Character == character then update() end
		end),
	}
	update()
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(member)
	for _, connection in watchers[member] or {} do connection:Disconnect() end
	watchers[member] = nil
end)
for _, member in Players:GetPlayers() do watch(member) end
