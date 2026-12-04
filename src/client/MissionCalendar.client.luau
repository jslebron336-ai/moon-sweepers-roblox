local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local DispatchLayout = require(script.Parent.DispatchLayout)
local hudText = require(script.Parent.HudText)
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local remote = shared:WaitForChild("MissionCalendar")
local rgb = Color3.fromRGB
local navy, blue = rgb(18, 26, 43), rgb(35, 55, 77)
local cyan, pale, muted = rgb(131, 232, 255), rgb(237, 247, 255), rgb(166, 192, 212)
local gold = rgb(255, 200, 102)

local function make(class, parent, properties)
	local object = Instance.new(class)
	for key, value in properties do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function rounded(object, radius)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius) })
end

local function label(parent, x, y, w, h, text, size, color, bold)
	return make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
		Text = text, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium,
	})
end

local function button(parent, x, y, w, h, text)
	local object = make("TextButton", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = blue,
		Text = text, TextSize = 14, TextColor3 = pale, Font = Enum.Font.GothamBold, BorderSizePixel = 0,
	})
	rounded(object, 10)
	return object
end

local screen = make("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "Lunar Dispatch", ResetOnSpawn = false, DisplayOrder = 8, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local layout = make("Frame", screen, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local badge = button(layout, 0, 0, DispatchLayout.ButtonWidth, DispatchLayout.ButtonHeight, "")
badge.BackgroundColor3 = gold
make("UIStroke", badge, { Color = rgb(255, 232, 179), Thickness = 1.5 })
local emblem = label(badge, 10, 0, 22, 48, "▤", 19, navy, true)
emblem.Active = false
local shortcutText = label(badge, 34, 0, 70, 48, hudText("hud.dispatch"), 13, navy, true)
shortcutText:SetAttribute("Localized", true)
shortcutText.AutoLocalize = false
local claimDot = make("Frame", badge, {
	Size = UDim2.fromOffset(10, 10), Position = UDim2.new(1, -6, 0, 0), AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = rgb(139, 255, 158), BorderSizePixel = 0, Visible = false,
})
rounded(claimDot, 5)
make("UIStroke", claimDot, { Color = navy, Thickness = 2 })

local overlay = make("Frame", layout, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(4, 8, 19), BackgroundTransparency = 0.47,
	BorderSizePixel = 0, Active = true, Visible = false,
})
local outside = {}
for i = 1, 4 do
	outside[i] = make("TextButton", overlay, {
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = false,
	})
end
local card = make("Frame", overlay, {
	Size = UDim2.fromOffset(372, 302), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = navy, BorderSizePixel = 0, Active = true, ZIndex = 2,
})
rounded(card, 16)
make("UIStroke", card, { Color = rgb(78, 114, 143), Thickness = 1.5 })
make("UIGradient", card, { Color = ColorSequence.new(pale, rgb(164, 195, 228)), Rotation = 58 })
local scale = make("UIScale", card, { Scale = 1 })
local header = make("Frame", card, {
	Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(356, 48), BackgroundColor3 = cyan, BorderSizePixel = 0,
})
rounded(header, 11)
local kicker = label(card, 16, 9, 266, 20, T("LUNAR OUTPOST / MISSION CONTROL"), 11, cyan, true)
local heading = label(card, 16, 28, 266, 32, T("Lunar Dispatch"), 25, pale, true)
local close = button(card, 306, 12, 52, 48, "×")
close.TextSize = 24
close.BackgroundColor3 = rgb(157, 45, 65)
local dailyTab = button(card, 16, 68, 166, 44, T("DAILY REWARD"))
local rankTab = button(card, 190, 68, 166, 44, T("GLOBAL RANKS"))
local daily = make("Frame", card, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local ranking = make("Frame", card, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })

local title = label(daily, 16, 120, 340, 34, T("Connecting to Mission Control…"), 19, pale, true)
local streak = label(daily, 16, 154, 340, 25, "", 13, gold, true)
local detail = label(daily, 16, 181, 340, 27, "", 13, muted, false)
local claim = button(daily, 16, 219, 340, 52, T("LOADING"))
local countdown = label(daily, 16, 276, 340, 20, T("Resets daily at 00:00 UTC"), 11, muted, false)
local boardTitle = label(ranking, 16, 116, 340, 27, T("Lifetime lunar dust swept"), 16, pale, true)
local rows = {}
for i = 1, 5 do
	local y = 146 + (i - 1) * 25
	local place = label(ranking, 16, y, 32, 24, tostring(i), 12, if i == 1 then gold else cyan, true)
	local name = label(ranking, 52, y, 201, 24, "—", 13, pale, false)
	name:SetAttribute("LocalizationSkip", true)
	local dust = label(ranking, 256, y, 100, 24, "", 13, pale, true)
	dust.TextXAlignment = Enum.TextXAlignment.Right
	rows[i] = { place = place, name = name, dust = dust }
end
local lifetime = label(ranking, 16, 275, 340, 22, T("Ranks refresh about once a minute"), 11, muted, false)

local function moveToY(gui, y)
	gui.Position = UDim2.fromOffset(gui.Position.X.Offset, y)
end

local function fit()
	local view = layout.AbsoluteSize
	local compact = DispatchLayout.compact(UserInputService.TouchEnabled, view.X, view.Y)
	local height, panelScale = DispatchLayout.panel(view.X, view.Y, compact)
	card.Size = UDim2.fromOffset(372, height)
	scale.Scale = panelScale
	local halfWidth, halfHeight = 186 * panelScale, height * panelScale / 2
	outside[1].Size = UDim2.new(1, 0, 0.5, -halfHeight)
	outside[2].Position, outside[2].Size = UDim2.new(0, 0, 0.5, halfHeight), outside[1].Size
	outside[3].Position, outside[3].Size = UDim2.new(0, 0, 0.5, -halfHeight), UDim2.new(0.5, -halfWidth, 0, 2 * halfHeight)
	outside[4].Position, outside[4].Size = UDim2.new(0.5, halfWidth, 0.5, -halfHeight), outside[3].Size
	badge.Position = UDim2.fromOffset(DispatchLayout.Margin, DispatchLayout.buttonTop(UserInputService.TouchEnabled))
	header.Visible = compact
	heading.TextColor3 = if compact then navy else pale
	close.Size = UDim2.fromOffset(52, if compact then 44 else 48)
	moveToY(close, if compact then 8 else 12)
	kicker.Visible = not compact
	moveToY(heading, if compact then 15 else 28)
	moveToY(dailyTab, if compact then 60 else 68)
	moveToY(rankTab, if compact then 60 else 68)
	moveToY(title, if compact then 111 else 120)
	moveToY(streak, if compact then 141 else 154)
	moveToY(detail, if compact then 163 else 181)
	moveToY(claim, if compact then 190 else 219)
	claim.Size = UDim2.fromOffset(340, if compact then 44 else 52)
	moveToY(countdown, if compact then 236 else 276)
	moveToY(boardTitle, if compact then 105 else 116)
	for i, row in rows do
		local y = if compact then 130 + (i - 1) * 21 else 146 + (i - 1) * 25
		for _, item in row do
			moveToY(item, y)
		end
	end
	moveToY(lifetime, if compact then 235 else 275)
end
layout:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local reward, board, total
local preview = false
local waiting = false
local initialized = false
local backpackWasEnabled = true

local function selectDaily(selected)
	daily.Visible, ranking.Visible = selected, not selected
	dailyTab.BackgroundColor3, rankTab.BackgroundColor3 = if selected then cyan else blue, if selected then blue else cyan
	dailyTab.TextColor3, rankTab.TextColor3 = if selected then navy else pale, if selected then pale else navy
end

local function render()
	local available = reward and not reward.claimed
	claimDot.Visible = available == true
	claim.Active = available == true and not waiting
	claim.Interactable = claim.Active
	claim.BackgroundColor3 = if claim.Active then cyan else blue
	claim.TextColor3 = if claim.Active then navy else pale
	if reward then
		title.Text = if reward.claimed then T("+%d%% sale bonus active", reward.bonus)
			else T("Claim +%d%% on dust sales", reward.bonus)
		streak.Text = if reward.streak == 1 then T("1 DAY STREAK") else T("%d DAY STREAK", reward.streak)
		detail.Text = if reward.claimed then T("Sweep and sell before the daily reset.")
			else T("Claim daily to build a streak and boost sales.")
	else
		title.Text = if initialized then T("Daily reward unavailable") else T("Connecting to Mission Control…")
		streak.Text = ""
		detail.Text = if initialized then T("Reopen Dispatch to retry.") else ""
	end
	claim.Text = if waiting then T("CONTACTING OUTPOST…") elseif available then T("CLAIM DAILY BONUS")
		elseif reward then T("CLAIMED TODAY") elseif initialized then T("UNAVAILABLE") else T("LOADING")
	countdown.Text = if preview then T("Studio preview • resets when this session ends") else T("Resets daily at 00:00 UTC")

	boardTitle.Text = if not board then T("Global ranks unavailable")
		elseif #board == 0 then T("No pilots ranked yet") else T("Lifetime lunar dust swept")
	for i, row in rows do
		local entry = board and board[i]
		row.name.Text = if not entry then "—" elseif entry.name then entry.name else T("Pilot %s", tostring(entry.id))
		row.dust.Text = if entry then tostring(entry.dust) else ""
	end
	lifetime.Text = if preview then T("Studio preview • your dust: %d", total or 0)
		else T("Your dust: %d  /  refreshes about once a minute", total or 0)
end

local request = 0
local function send(action)
	request += 1
	local current = request
	waiting = action == "claim"
	render()
	remote:FireServer(action)
	task.delay(12, function()
		if current == request and waiting then
			waiting = false
			render()
		end
	end)
end

remote.OnClientEvent:Connect(function(nextReward, ranks, dust, isPreview)
	reward, board, total, preview = nextReward, ranks, dust, isPreview
	initialized = true
	waiting = false
	render()
end)

badge.Activated:Connect(function()
	if overlay.Visible then
		return
	end
	backpackWasEnabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	overlay.Visible = true
	send("open")
end)
local function closeDispatch()
	overlay.Visible = false
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, backpackWasEnabled)
end
close.Activated:Connect(closeDispatch)
for _, backdrop in outside do
	backdrop.Activated:Connect(closeDispatch)
end
dailyTab.Activated:Connect(function()
	selectDaily(true)
end)
rankTab.Activated:Connect(function()
	selectDaily(false)
end)
claim.Activated:Connect(function()
	if reward and not reward.claimed and not waiting then
		send("claim")
	end
end)

selectDaily(true)
send("open")
