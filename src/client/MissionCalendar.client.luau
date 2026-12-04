local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ActionDock = require(script.Parent.ActionDock)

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

local playerGui = player:WaitForChild("PlayerGui")
local launcher, _, badge = ActionDock.add(playerGui, 1, "missions", T("MISSIONS"), cyan)
local backdrop = make("ScreenGui", playerGui, {
	Name = "Dispatch Backdrop", ResetOnSpawn = false, DisplayOrder = 10,
	IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ClipToDeviceSafeArea = false, Enabled = false,
})
local outside = make("TextButton", backdrop, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(4, 8, 19), BackgroundTransparency = 0.24,
	BorderSizePixel = 0, Text = "", AutoButtonColor = false, Selectable = false,
})
local screen = make("ScreenGui", playerGui, {
	Name = "Lunar Dispatch", ResetOnSpawn = false, DisplayOrder = 11,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false,
})
local layout = make("Frame", screen, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local card = make("Frame", layout, {
	Size = UDim2.fromOffset(372, 302), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = navy, BorderSizePixel = 0,
})
rounded(card, 16)
make("UIStroke", card, { Color = rgb(78, 114, 143), Thickness = 1.5 })
make("UIGradient", card, { Color = ColorSequence.new(pale, rgb(164, 195, 228)), Rotation = 58 })
local scale = make("UIScale", card, { Scale = 1 })
local function fit()
	local view = layout.AbsoluteSize
	scale.Scale = math.clamp(math.min((view.X - 20) / 372, (view.Y - 20) / 302), 0.25, 1)
end
layout:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

label(card, 16, 9, 266, 20, T("LUNAR OUTPOST / MISSION CONTROL"), 11, cyan, true)
label(card, 16, 28, 266, 32, T("Lunar Dispatch"), 25, pale, true)
local close = button(card, 306, 12, 52, 48, "×")
close.TextSize = 24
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
	label(ranking, 16, y, 32, 24, tostring(i), 12, if i == 1 then gold else cyan, true)
	local name = label(ranking, 52, y, 201, 24, "—", 13, pale, false)
	name:SetAttribute("LocalizationSkip", true) -- Player names are never translated.
	local dust = label(ranking, 256, y, 100, 24, "", 13, pale, true)
	dust.TextXAlignment = Enum.TextXAlignment.Right
	rows[i] = { name = name, dust = dust }
end
local lifetime = label(ranking, 16, 275, 340, 22, T("Ranks refresh about once a minute"), 11, muted, false)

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
	badge.Visible = available == true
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

local function openDispatch()
	if screen.Enabled then
		return
	end
	backpackWasEnabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	backdrop.Enabled, screen.Enabled = true, true
	card.Position = UDim2.new(0.5, 0, 0.5, 7)
	TweenService:Create(card, TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.5),
	}):Play()
	send("open")
end
launcher.Activated:Connect(openDispatch)
ProximityPromptService.PromptTriggered:Connect(function(prompt, owner)
	if owner == player and prompt:GetAttribute("StationMenu") == "dispatch" then
		openDispatch()
	end
end)
local function closeDispatch()
	backdrop.Enabled, screen.Enabled = false, false
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, backpackWasEnabled)
end
close.Activated:Connect(closeDispatch)
outside.Activated:Connect(closeDispatch)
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
