local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local make = require(script.Parent.ButtonStyle).make
local Art = require(script.Parent.MenuArt)

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Guidance = require(shared:WaitForChild("ProgressionGuidance"))
local rules = require(shared:WaitForChild("Rules"))
local remote = shared:WaitForChild("GuidanceAction")
local level = player:WaitForChild("MoonInventory"):WaitForChild("ToolLevel")
local rgb = Color3.fromRGB
local navy, tile, white, muted = rgb(18, 29, 47), rgb(28, 46, 66), rgb(240, 248, 255), rgb(195, 216, 232)
local mint, amber = rgb(121, 239, 192), rgb(255, 202, 123)
local content = {
	Archive = {
		title = "Lunar Archive", color = mint, button = "Open Archive",
		"Spend Shards for permanent boosts or unlock a class with a passive bonus.",
		"Nothing resets. Your upgrades, classes and unspent Shards survive rebirth.",
		"Visit after cleaning tiles. Spend Shards as soon as you can afford a boost you want.",
	},
	Rebirth = {
		title = "Rebirth is available", color = amber, button = "Got it — keep playing",
		"Each rebirth adds +50% to base shipment payout. Archive progress, Shards and cosmetics stay.",
		"Credits, cargo, tools, backpack and your buildings reset in this save.",
		"Rebirth at station 04 when you're ready to start over. Keep playing if you want to keep your setup.",
	},
}

local function round(object, radius)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius) })
end

local function block(parent, x, y, w, h, tint, radius)
	local object = make("Frame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BorderSizePixel = 0, BackgroundColor3 = tint,
	})
	round(object, radius)
	return object
end

local function label(parent, class, x, y, w, h, size, tint, bold)
	local object = make(class, parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		Text = "", TextColor3 = tint, TextScaled = true, TextWrapped = true,
		Font = if bold then Enum.Font.SourceSansBold else Enum.Font.SourceSans,
		TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
	})
	make("UITextSizeConstraint", object, { MaxTextSize = size })
	return object
end

local screen = make("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "Progression tutorials", DisplayOrder = 30, ResetOnSpawn = false, Enabled = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
})
local shade = make("Frame", screen, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(3, 10, 23), BackgroundTransparency = 0.28, Active = true,
})
local card = block(shade, 0, 0, 400, 400, navy, 16)
card.AnchorPoint, card.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local scale = make("UIScale", card, {})
local function fit()
	scale.Scale = math.clamp(math.min((shade.AbsoluteSize.X - 22) / 400, (shade.AbsoluteSize.Y - 22) / 400), 0.4, 1)
end
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
local outline = make("UIStroke", card, { Thickness = 2 })
local art = block(card, 20, 17, 72, 66, tile, 14)
local book = block(art, 0, 0, 72, 66, tile, 14)
block(book, 14, 23, 22, 26, mint, 4).Rotation = 9
block(book, 36, 23, 22, 26, rgb(186, 255, 230), 4).Rotation = -9
block(book, 31, 8, 10, 10, white, 2).Rotation = 45
block(book, 20, 31, 12, 2, navy, 1).Rotation = 9
block(book, 41, 31, 12, 2, navy, 1).Rotation = -9
local orbit = block(art, 0, 0, 72, 66, tile, 14)
local ring = block(orbit, 16, 13, 40, 40, tile, 20)
make("UIStroke", ring, { Color = amber, Thickness = 3 })
block(orbit, 25, 22, 22, 22, amber, 11)
block(orbit, 28, 27, 6, 5, rgb(208, 143, 87), 3)
local arrow = block(orbit, 49, 13, 14, 14, amber, 3)
arrow.Rotation = 45
local kind
local illustration = Art.image(art, nil, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
illustration:GetPropertyChangedSignal("IsLoaded"):Connect(function()
	book.Visible = kind == "Archive" and not illustration.IsLoaded
	orbit.Visible = kind == "Rebirth" and not illustration.IsLoaded
end)
local title = label(card, "TextLabel", 106, 22, 274, 54, 30, white, true)
local headings, descriptions = {}, {}
for i, heading in { "What you gain", "What changes", "When to use it" } do
	local row = block(card, 20, 96 + (i - 1) * 79, 360, 72, tile, 8)
	headings[i] = label(row, "TextLabel", 12, 5, 336, 20, 17, mint, true)
	headings[i].Text = T(heading)
	descriptions[i] = label(row, "TextLabel", 12, 25, 336, 41, 17, muted, false)
end
local accept = label(card, "TextButton", 20, 344, 360, 42, 20, navy, true)
accept.TextXAlignment, accept.BackgroundTransparency, accept.Modal = Enum.TextXAlignment.Center, 0, true
round(accept, 8)

local function refresh()
	kind = Guidance.nextIntro(player:GetAttribute("MoonArchiveIntroOpened") == true,
		player:GetAttribute("MoonArchiveIntroSeen") ~= false,
		level.Value == #rules.Tools, player:GetAttribute("MoonRebirthIntroSeen") ~= false)
	screen.Enabled = kind ~= nil
	if not kind then return end
	local info = content[kind]
	outline.Color, accept.BackgroundColor3 = info.color, info.color
	title.Text, accept.Text = T(info.title), T(info.button)
	illustration.Image = Art.content(Art.intros[kind])
	book.Visible, orbit.Visible = kind == "Archive" and not illustration.IsLoaded, kind == "Rebirth" and not illustration.IsLoaded
	for i, description in descriptions do
		headings[i].TextColor3 = info.color
		description.Text = T(info[i])
	end
end
accept.Activated:Connect(function()
	if kind then remote:FireServer(kind) end
end)
for _, attribute in { "MoonArchiveIntroOpened", "MoonArchiveIntroSeen", "MoonRebirthIntroSeen" } do
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end
level.Changed:Connect(refresh)
refresh()
