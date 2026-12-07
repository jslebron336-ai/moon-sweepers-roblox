local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
while shared:GetAttribute("MoonFleetEnabled") == nil do shared:GetAttributeChangedSignal("MoonFleetEnabled"):Wait() end
if not shared:GetAttribute("MoonFleetEnabled") then return end
local fleet = workspace:WaitForChild("Lunar Fleet")
local remote = shared:WaitForChild("FleetDrive")
local balance = require(shared:WaitForChild("Fleet")).Balance
local rules = require(shared:WaitForChild("Rules"))
local T = require(shared:WaitForChild("PlayerLocale"))(player)
local Style = require(script.Parent.ButtonStyle)
local View = require(script.Parent.FleetView)
local make = Style.make
local personal = shared:WaitForChild("RequestPersonalPathfinder")
local depot = fleet:WaitForChild("Fleet unloading pad")
local request = make("ProximityPrompt", depot, {
	ActionText = T("Drive personal Pathfinder"), ObjectText = T("Head Start"), MaxActivationDistance = balance.unloadRadius,
	KeyboardKeyCode = Enum.KeyCode.G, GamepadKeyCode = Enum.KeyCode.ButtonX, RequiresLineOfSight = false,
})
request.Triggered:Connect(function() personal:FireServer() end)
local function refreshPersonal()
	request.Enabled = player:GetAttribute("MoonPass_headStart") == true and not player:GetAttribute("MoonFleetVehicle")
end
player:GetAttributeChangedSignal("MoonPass_headStart"):Connect(refreshPersonal)
player:GetAttributeChangedSignal("MoonFleetVehicle"):Connect(refreshPersonal)
refreshPersonal()
local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "Fleet Driving", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	Enabled = false,
})
local touch = UserInputService.TouchEnabled
local card = make("Frame", gui, {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, if touch then -130 else -22),
	Size = UDim2.fromOffset(if touch then 170 else 250, if touch then 153 else 76), BackgroundColor3 = Style.ink,
	BorderSizePixel = 0,
})
make("UICorner", card, { CornerRadius = UDim.new(0, 10) })
local name = View.label(card, "", 16)
local cargo = View.label(card, "", 16)
cargo.Position = UDim2.fromOffset(0, 22)
local keys = View.label(card, T("WASD Drive · X Park · F Unload"), 14)
keys.Position, keys.Visible = UDim2.fromOffset(0, 47), not touch

local function button(text, x, y, width)
	local item = make("TextButton", card, {
		Text = text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, 46), Visible = touch,
		Font = Enum.Font.SourceSansBold, TextColor3 = Color3.fromRGB(15, 34, 51), TextSize = 20,
		BackgroundColor3 = Color3.fromRGB(121, 230, 222), BorderSizePixel = 0,
	})
	make("UICorner", item, { CornerRadius = UDim.new(0, 8) })
	return item
end

local held, fingers = {}, {}
local actions = {
	{ "Forward", "▲", 59, 50, Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.DPadUp },
	{ "Reverse", "▼", 59, 101, Enum.KeyCode.S, Enum.KeyCode.Down, Enum.KeyCode.DPadDown },
	{ "Left", "◀", 8, 101, Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft },
	{ "Right", "▶", 110, 101, Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight },
}
local function axis(positive, negative)
	return (if held[positive] or fingers[positive] then 1 else 0) - (if held[negative] or fingers[negative] then 1 else 0)
end
local function send()
	if gui.Enabled then remote:FireServer(axis("Forward", "Reverse"), axis("Right", "Left")) end
end
for _, row in actions do
	local id = row[1]
	button(row[2], row[3], row[4], 46).InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then fingers[id] = input send() end
	end)
end
UserInputService.InputEnded:Connect(function(input)
	for id, finger in fingers do
		if finger == input then fingers[id] = nil send() end
	end
end)
button(T("Park"), 110, 50, 54).Activated:Connect(function() remote:FireServer("exit") end)

local function reset()
	table.clear(held)
	table.clear(fingers)
	send()
end
UserInputService.WindowFocusReleased:Connect(reset)
local function refresh()
	local mounted = player:GetAttribute("MoonFleetVehicle")
	gui.Enabled = mounted ~= nil
	reset()
	for _, row in actions do
		local id = row[1]
		ContextActionService:UnbindAction("Fleet" .. id)
		if mounted then
			ContextActionService:BindActionAtPriority("Fleet" .. id, function(_, state)
				held[id] = state == Enum.UserInputState.Begin or (state ~= Enum.UserInputState.End and state ~= Enum.UserInputState.Cancel and held[id])
				send()
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value, row[5], row[6], row[7])
		end
	end
	ContextActionService:UnbindAction("FleetPark")
	if mounted then
		ContextActionService:BindActionAtPriority("FleetPark", function(_, state)
			if state == Enum.UserInputState.Begin then remote:FireServer("exit") end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.X, Enum.KeyCode.ButtonB)
	end
end
player:GetAttributeChangedSignal("MoonFleetVehicle"):Connect(refresh)
refresh()

local function funding(bay, spec)
	local pad = bay:WaitForChild("Parking bay")
	local sign = make("BillboardGui", pad, { Name = "Fleet Funding", Size = UDim2.fromOffset(166, 65),
		StudsOffsetWorldSpace = Vector3.new(0, 4.3, 0), MaxDistance = 30, AlwaysOnTop = true })
	local body = make("Frame", sign, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.ink, BackgroundTransparency = 0.13 })
	make("UICorner", body, { CornerRadius = UDim.new(0, 8) })
	local caption = View.label(body, T(spec.name), 15)
	local progress = View.label(body, "", 16)
	progress.Position = UDim2.fromOffset(0, 19)
	local barSlot = make("Frame", body, { BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 46), Size = UDim2.new(1, -18, 0, 8) })
	local function redraw()
		local total = bay:GetAttribute("Funded") or 0
		progress.Text = T("%d / %d CR funded", total, spec.price)
		sign.Enabled = total < spec.price
		barSlot:ClearAllChildren()
		View.bar(barSlot, bay, spec)
	end
	bay:GetAttributeChangedSignal("Funded"):Connect(redraw)
	redraw()
end

for _, spec in balance.vehicles do task.spawn(funding, fleet:WaitForChild(spec.id), spec) end
while gui.Parent do
	if gui.Enabled then
		local id = player:GetAttribute("MoonFleetVehicle")
		for _, spec in balance.vehicles do
			if spec.id == id then
				name.Text = T(spec.name)
				local bay = if player:GetAttribute("MoonFleetPersonal") then fleet:FindFirstChild("PersonalPathfinder_" .. player.UserId)
					else fleet:FindFirstChild(spec.id)
				cargo.Text = T("Hopper %.2f / %.2f kg", (bay and bay:GetAttribute("Hopper") or 0) * rules.DustKgPerUnit,
					spec.hopper * rules.DustKgPerUnit)
				break
			end
		end
		if next(fingers) or axis("Forward", "Reverse") ~= 0 or axis("Right", "Left") ~= 0 then send() end
	end
	task.wait(balance.tick)
end
