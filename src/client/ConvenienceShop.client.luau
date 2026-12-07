local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Config = require(shared:WaitForChild("Passes"))
local remote = shared:WaitForChild("ConvenienceShop")
local Art = require(script.Parent.MenuArt)
local Style = require(script.Parent.ButtonStyle)
local make = Style.make
local preview = remote:GetAttribute("StudioPreview")
local rgb = Color3.fromRGB
local white, muted, gold, slate = rgb(238, 247, 255), rgb(169, 196, 218), rgb(255, 201, 119), rgb(42, 65, 92)

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "Convenience Passes", ResetOnSpawn = false, DisplayOrder = 10, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	Enabled = false,
})
local shade = make("Frame", gui, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.ink, BackgroundTransparency = 0.22, Active = true,
})
local function round(object, radius)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius) })
	return object
end
local card = round(make("Frame", shade, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, -16, 1, -16), BackgroundColor3 = Style.ink,
}), 15)
make("UISizeConstraint", card, { MaxSize = Vector2.new(550, 590) })
make("UIStroke", card, { Color = gold, Transparency = 0.35 })
local function text(class, parent, size, position, content, textSize)
	return make(class, parent, {
		Size = size, Position = position, Text = content, TextSize = textSize, TextColor3 = white,
		Font = Enum.Font.SourceSansBold, BackgroundTransparency = 1, BorderSizePixel = 0,
	})
end
local heading = text("TextLabel", card, UDim2.new(1, -80, 0, 39), UDim2.fromOffset(14, 7), T("Game Passes"), 28)
heading.TextXAlignment = Enum.TextXAlignment.Left
local note = text("TextLabel", card, UDim2.new(1, -30, 0, 24), UDim2.fromOffset(14, 43),
	T(if preview then "Studio preview • no Robux spent" else "Permanent benefits unless marked This Moon Only."), 14)
note.TextColor3, note.TextXAlignment = muted, Enum.TextXAlignment.Left
local close = text("TextButton", card, UDim2.fromOffset(44, 44), UDim2.new(1, -51, 0, 2), "×", 28)
close.Modal = true
close.Activated:Connect(function() gui.Enabled = false end)
local list = make("ScrollingFrame", card, {
	Position = UDim2.fromOffset(8, 76), Size = UDim2.new(1, -16, 1, -84), BackgroundTransparency = 1,
	BorderSizePixel = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.fromOffset(0, 0),
	ScrollBarThickness = 5, ScrollingDirection = Enum.ScrollingDirection.Y,
})
make("UIListLayout", list, { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder })
local prices = {}
for index, item in Config.order do
	local tile = round(make("Frame", list, {
		Size = UDim2.new(1, -8, 0, if item.key == "everything" then 110 else 85),
		LayoutOrder = if item.key == "everything" then 0 else index, BackgroundColor3 = slate,
	}), 9)
	Art.image(tile, Art.passes[item.key], UDim2.fromOffset(6, 11), UDim2.fromOffset(50, 50))
	local title = text("TextLabel", tile, UDim2.new(1, -143, 0, 25), UDim2.fromOffset(62, 5), T(item.name), 20)
	title.TextColor3, title.TextXAlignment, title.TextScaled = gold, Enum.TextXAlignment.Left, true
	make("UITextSizeConstraint", title, { MaxTextSize = 20 })
	local detail = text("TextLabel", tile, UDim2.new(1, -72, 1, -38), UDim2.fromOffset(62, 32), T(item.description), 15)
	detail.TextXAlignment, detail.TextYAlignment, detail.TextWrapped = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top, true
	local buy = round(text("TextButton", tile, UDim2.fromOffset(71, 34), UDim2.new(1, -77, 0, 1), "", 15), 7)
	buy.BackgroundTransparency = 0
	local function render()
		local owned = player:GetAttribute("MoonPass_" .. item.key)
		local price = prices[item.key]
		local eligible = not item.product or player:GetAttribute("MoonCanBuyTemporary") == true
		buy.Interactable = not owned and eligible and price ~= nil and player:GetAttribute("MoonPassesReady") == true
		buy.BackgroundColor3 = if buy.Interactable then gold else Style.ink
		buy.TextColor3 = if buy.Interactable then Style.ink else white
		buy.Text = if owned then T("Owned") elseif not eligible then T("Saved moon only")
			elseif price then T("%d R$", price) else T("SOON")
		if item.key == "infinite" then player:SetAttribute("MoonPassInfinitePrice", price) end
	end
	player:GetAttributeChangedSignal("MoonPass_" .. item.key):Connect(render)
	player:GetAttributeChangedSignal("MoonPassesReady"):Connect(render)
	player:GetAttributeChangedSignal("MoonCanBuyTemporary"):Connect(render)
	if preview then prices[item.key] = item.price end
	render()
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, item.id,
			if item.product then Enum.InfoType.Product else Enum.InfoType.GamePass)
		if not ok then return end
		if not preview and info.IsForSale then prices[item.key] = info.PriceInRobux end
		render()
	end)
	buy.Activated:Connect(function()
		if buy.Interactable then remote:FireServer(item.key) end
	end)
end
player:GetAttributeChangedSignal("MoonOpenPasses"):Connect(function() gui.Enabled = true end)
UserInputService.InputBegan:Connect(function(input, consumed)
	if not consumed and input.KeyCode == Enum.KeyCode.P then gui.Enabled = not gui.Enabled end
end)
player.CharacterAdded:Connect(function() gui.Enabled = false end)
