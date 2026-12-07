local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ActionDock = require(script.Parent.ActionDock)
local Art = require(script.Parent.MenuArt)

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Config = require(shared:WaitForChild("CosmeticsConfig"))
local remote = shared:WaitForChild("CosmeticsShop")
local preview = remote:GetAttribute("StudioPreview")

local rgb = Color3.fromRGB
local navy, slate = rgb(18, 26, 43), rgb(35, 55, 77)
local cyan, white, muted = rgb(131, 232, 255), rgb(237, 247, 255), rgb(166, 192, 212)
local gold, violet = rgb(255, 201, 119), rgb(194, 168, 255)

local function make(class, parent, properties)
	local object = Instance.new(class)
	for key, value in properties do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function round(object, radius)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius) })
end

local function panel(parent, x, y, width, height, color)
	return make("Frame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = color, BorderSizePixel = 0,
	})
end

local function label(parent, x, y, width, height, title, size, color, bold)
	return make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1,
		Text = title, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left,
		Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium,
	})
end

local function button(parent, x, y, width, height, title)
	local object = make("TextButton", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), BackgroundColor3 = slate,
		Text = title, TextSize = 14, TextColor3 = white, Font = Enum.Font.GothamBold, BorderSizePixel = 0,
	})
	round(object, 10)
	return object
end

local playerGui = player:WaitForChild("PlayerGui")
local screen = make("ScreenGui", playerGui, {
	Name = T("Lunar Outfitters"), ResetOnSpawn = false, DisplayOrder = 9, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
})
local layout = make("Frame", screen, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local launcher = ActionDock.add(playerGui, 2, "outfits", T("OUTFITS"), violet)

local overlay = make("Frame", layout, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(4, 8, 19),
	BackgroundTransparency = 0.25, BorderSizePixel = 0, Active = true, Visible = false,
})
local card = panel(overlay, 0, 0, 378, 294, navy)
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
round(card, 17)
make("UIStroke", card, { Color = rgb(78, 114, 143), Thickness = 1.5 })
make("UIGradient", card, { Color = ColorSequence.new(white, rgb(164, 195, 228)), Rotation = 61 })
local scale = make("UIScale", card, { Scale = 1 })
local function fit()
	local view = layout.AbsoluteSize
	scale.Scale = math.clamp(math.min((view.X - 20) / 378, (view.Y - 12) / 294), 0.55, 1)
end
layout:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

label(card, 16, 12, 265, 20, T("LUNAR OUTPOST / COSMETICS"), 11, cyan, true)
label(card, 16, 32, 265, 32, T("Lunar Outfitters"), 25, white, true)
local close = button(card, 310, 14, 52, 48, "×")
local passes = button(card, 197, 15, 106, 30, T("Game Passes"))
close.TextSize = 25
close.Modal = true

local productList = make("Frame", card, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local function item(y, icon, tint, name, detail)
	local tile = panel(productList, 16, y, 346, 80, slate)
	tile.BackgroundTransparency = 0.37
	round(tile, 12)
	local chip = panel(tile, 9, 15, 43, 50, tint)
	chip.BackgroundTransparency = 0.77
	round(chip, 8)
	Art.image(chip, icon, UDim2.fromOffset(0, 3), UDim2.fromOffset(43, 44))
	local title = label(tile, 62, 9, 164, 29, name, 17, tint, true)
	title.TextScaled = true
	make("UITextSizeConstraint", title, { MaxTextSize = 17 })
	local description = label(tile, 62, 41, 164, 30, detail, 12, white, false)
	description.TextWrapped = true
	return button(tile, 238, 15, 99, 50, ""), description
end
local goldButton, goldDetail = item(78, Art.shop[1], gold, T("Lunar Gold Trim"), T("Permanent suit glow"))
local dustButton, dustDetail = item(168, Art.shop[2], violet, T("Stardust Wake"), T("%d min • visual trail", Config.StardustMinutes))
local info = label(productList, 17, 255, 344, 28, "", 12, muted, false)

local function showPrice(id, infoType, description, shortDetail)
	if preview or not Config.configured(id) then
		return
	end
	task.spawn(function()
		local ok, product = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, infoType)
		if ok and type(product.PriceInRobux) == "number" then
			description.Text = T("%s • R$ %d", shortDetail, product.PriceInRobux)
		end
	end)
end
showPrice(Config.GoldSuitPassId, Enum.InfoType.GamePass, goldDetail, T("Permanent"))
showPrice(Config.StardustProductId, Enum.InfoType.Product, dustDetail, T("%d min", Config.StardustMinutes))

local confirmation = make("Frame", card, {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false,
})
local previewTitle = label(confirmation, 17, 91, 340, 37, "", 20, white, true)
label(confirmation, 17, 139, 340, 30, T("Studio only. No Robux will be spent."), 14, muted, false)
local cancel = button(confirmation, 16, 203, 134, 53, T("BACK"))
local apply = button(confirmation, 162, 203, 200, 53, T("APPLY PREVIEW"))
apply.BackgroundColor3 = cyan
apply.TextColor3 = navy

local pending, confirming, backpackEnabled
local hint = ""
local function render()
	local owned = player:GetAttribute("LunarGoldOwned") == true
	local wearing = player:GetAttribute("LunarGoldEquipped") == true
	local left = math.max(0, (player:GetAttribute("LunarStardustUntil") or 0) - os.time())
	local goldAvailable = preview or Config.configured(Config.GoldSuitPassId) or owned
	local dustAvailable = preview or Config.configured(Config.StardustProductId)
	goldButton.Text = if pending == "gold" then T("WAITING…") elseif owned then (if wearing then T("UNEQUIP") else T("EQUIP"))
		elseif preview then T("PREVIEW") elseif goldAvailable then T("VIEW PASS") else T("SOON")
	dustButton.Text = if pending == "dust" then T("WAITING…") elseif preview then T("PREVIEW")
		elseif dustAvailable then T("VIEW PRODUCT") else T("SOON")
	for _, data in { { goldButton, goldAvailable, gold }, { dustButton, dustAvailable, violet } } do
		local control, available, color = table.unpack(data)
		control.Interactable = available and pending == nil
		control.BackgroundColor3 = if control.Interactable then color else slate
		control.TextColor3 = if control.Interactable then navy else white
	end
	info.Text = if hint ~= "" then hint elseif preview and left <= 0 then T("Studio preview • cosmetic only • no Robux")
		elseif left > 0 then T("Stardust active • %d:%02d remaining", math.floor(left / 60), left % 60)
		elseif not goldAvailable and not dustAvailable then T("Not configured • no purchases available")
		else T("Cosmetic only • no changes to sweep, cargo or credits")
end

local function setOpen(open)
	if overlay.Visible == open then
		return
	end
	overlay.Visible = open
	if open then
		backpackEnabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		card.Position = UDim2.new(0.5, 0, 0.5, 8)
		TweenService:Create(card, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0.5, 0.5),
		}):Play()
	else
		confirmation.Visible, productList.Visible = false, true
		confirming = nil
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, backpackEnabled)
	end
	render()
end

local request = 0
local function startRequest(key, timeout)
	request += 1
	local current = request
	pending = key
	hint = ""
	render()
	task.delay(timeout, function()
		if current == request and pending then
			pending = nil
			hint = T("Still waiting. Check back to see your cosmetics.")
			render()
		end
	end)
end

local function choose(key)
	if pending then
		return
	end
	if key == "gold" and player:GetAttribute("LunarGoldOwned") then
		remote:FireServer("ToggleGold")
	elseif preview then
		confirming = key
		confirmation.Visible, productList.Visible = true, false
		previewTitle.Text = if key == "gold" then T("Preview Lunar Gold Trim?") else T("Preview Stardust Wake?")
	else
		local id = if key == "gold" then Config.GoldSuitPassId else Config.StardustProductId
		if not Config.configured(id) then
			return
		end
		startRequest(key, 45)
		local prompt = if key == "gold" then MarketplaceService.PromptGamePassPurchase else MarketplaceService.PromptProductPurchase
		if not pcall(prompt, MarketplaceService, player, id) then
			pending = nil
			hint = T("Purchase prompt unavailable. Try again later.")
			render()
		end
	end
end

for _, attribute in { "LunarGoldOwned", "LunarGoldEquipped", "LunarStardustUntil" } do
	player:GetAttributeChangedSignal(attribute):Connect(function()
		if (attribute == "LunarGoldOwned" and pending == "gold")
			or (attribute == "LunarStardustUntil" and pending == "dust") then
			pending = nil
			hint = ""
		end
		render()
	end)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, id, purchased)
	if who == player and id == Config.GoldSuitPassId and pending == "gold" and not purchased then
		pending = nil
		render()
	end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, id, purchased)
	if userId == player.UserId and id == Config.StardustProductId and pending == "dust" and not purchased then
		pending = nil
		render()
	end
end)

launcher.Activated:Connect(function()
	setOpen(true)
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who == player and prompt:GetAttribute("MoonOutfitTerminal") then
		setOpen(true)
	end
end)
close.Activated:Connect(function()
	setOpen(false)
end)
passes.Activated:Connect(function()
	setOpen(false)
	player:SetAttribute("MoonOpenPasses", os.clock())
end)
player.CharacterAdded:Connect(function()
	setOpen(false)
end)
goldButton.Activated:Connect(function()
	choose("gold")
end)
dustButton.Activated:Connect(function()
	choose("dust")
end)
cancel.Activated:Connect(function()
	confirming = nil
	confirmation.Visible, productList.Visible = false, true
end)
apply.Activated:Connect(function()
	local key = confirming
	if not key then
		return
	end
	confirming = nil
	confirmation.Visible, productList.Visible = false, true
	startRequest(key, 4)
	remote:FireServer(if key == "gold" then "PreviewGold" else "PreviewStardust")
end)

task.spawn(function()
	while true do
		task.wait(1)
		if overlay.Visible then
			render()
		end
	end
end)
render()
