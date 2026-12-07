local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local slots = require(shared:WaitForChild("MoonSlots"))
local Dock = require(script.Parent.ActionDock)
local action = shared:WaitForChild("MoonPartyAction")
local feedback = shared:WaitForChild("MoonPartyFeedback")

local ice = Color3.fromRGB(117, 235, 223)
local navy = Color3.fromRGB(16, 27, 45)
local tile = Color3.fromRGB(36, 57, 78)
local white = Color3.fromRGB(240, 248, 255)
local selected = 1
local slotButtons = {}
local function make(class, parent, props)
	local item = Instance.new(class)
	for key, value in props do item[key] = value end
	item.Parent = parent
	return item
end

local playerGui = player:WaitForChild("PlayerGui")
local launch = Dock.add(playerGui, 4, "moons", T("MOONS"), ice)
local gui = make("ScreenGui", playerGui, {
	Name = "Moon Parties", ResetOnSpawn = false, Enabled = false, DisplayOrder = 12,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
})
local cover = make("Frame", gui, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = navy, BackgroundTransparency = 0.22,
	Active = true, BorderSizePixel = 0,
})
local card = make("Frame", cover, {
	Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(388, 330), BackgroundColor3 = navy, BorderSizePixel = 0, Active = true,
})
local scale = make("UIScale", card, {})
make("UICorner", card, { CornerRadius = UDim.new(0, 14) })
make("UIStroke", card, { Color = ice, Thickness = 1.5 })
local function fit()
	local size = cover.AbsoluteSize
	scale.Scale = math.clamp(math.min((size.X - 14) / 388, (size.Y - 12) / 330), 0.66, 1)
end
cover:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local function control(class, x, y, width, height, value, size, tint)
	local item = make(class, card, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height),
		Text = value, TextSize = size, TextColor3 = white, Font = Enum.Font.SourceSansBold,
		TextWrapped = true, BackgroundColor3 = tint or navy, BorderSizePixel = 0,
		BackgroundTransparency = if tint then 0 else 1,
	})
	if tint then make("UICorner", item, { CornerRadius = UDim.new(0, 9) }) end
	return item
end

local title = control("TextLabel", 16, 8, 290, 31, T("MOON SLOTS & PARTIES"), 24)
title.TextXAlignment = Enum.TextXAlignment.Left
local close = control("TextButton", 329, 8, 44, 44, "×", 24, tile)
close.Modal = true
local current = control("TextLabel", 16, 41, 300, 22, "", 17)
current.TextXAlignment, current.TextColor3 = Enum.TextXAlignment.Left, ice
control("TextLabel", 16, 111, 356, 23, T("Private sessions save the host's cleaned tiles."), 16)
local room = control("TextLabel", 16, 137, 356, 25, "", 17)
room.TextColor3 = ice
local input = control("TextBox", 16, 166, 207, 44, "", 20, tile)
input.PlaceholderText = T("Party code")
input.ClearTextOnFocus = false
local join = control("TextButton", 230, 166, 142, 44, T("JOIN PARTY"), 17, tile)
local create = control("TextButton", 16, 217, 356, 46, T("START PRIVATE MOON"), 19, ice)
create.TextColor3 = navy
local public = control("TextButton", 16, 271, 146, 45, T("Public practice"), 16, tile)
local status = control("TextLabel", 16, 271, 356, 45, "", 16)
status.TextColor3 = ice

local function refresh()
	local active = player:GetAttribute("MoonSlot") or 1
	local code = player:GetAttribute("MoonPartyCode")
	current.Text = if code then T("Playing Moon %d", active) else T("Public practice")
	room.Text = if code then T("Party code: %s · Share it with friends", code) else T("Create a private party for 1–4 friends.")
	public.Visible = code ~= nil
	status.Position = UDim2.fromOffset(if code then 168 else 16, 271)
	status.Size = UDim2.fromOffset(if code then 204 else 356, 45)
	for slot, button in slotButtons do
		button.BackgroundColor3 = if selected == slot then ice else tile
		button.TextColor3 = if selected == slot then navy else white
	end
end
for slot = 1, slots.count do
	local button = control("TextButton", 16 + (slot - 1) * 120, 65, 116, 44, T("Moon %d", slot), 19, tile)
	slotButtons[slot] = button
	button.Activated:Connect(function()
		selected = slot
		refresh()
	end)
end

local lastRequest = -math.huge
local function send(verb)
	if os.clock() - lastRequest < 3.1 then return end
	lastRequest = os.clock()
	status.Text = T("WAITING…")
	action:FireServer(verb, selected, input.Text)
end
join.Activated:Connect(function() send("Join") end)
create.Activated:Connect(function() send("Create") end)
public.Activated:Connect(function() send("Public") end)
feedback.OnClientEvent:Connect(function(message) status.Text = message end)
local backpackWasEnabled
local function setOpen(open)
	if gui.Enabled == open then return end
	if open then
		backpackWasEnabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	else
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, backpackWasEnabled)
	end
	gui.Enabled = open
end
launch.Activated:Connect(function()
	selected = player:GetAttribute("MoonSlot") or 1
	refresh()
	setOpen(true)
	fit()
end)
close.Activated:Connect(function() setOpen(false) end)
player.CharacterAdded:Connect(function() setOpen(false) end)
