local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local Dock = require(script.Parent.ActionDock)
local Style = require(script.Parent.ButtonStyle)
local FleetView = require(script.Parent.FleetView)
local Navigation = require(script.Parent.Navigation)
local Art = require(script.Parent.MenuArt)

local Map = {}
local make, rgb = Style.make, Color3.fromRGB
local cyan, paper, ink = rgb(112, 245, 223), rgb(232, 243, 253), rgb(12, 22, 41)
local dirty, partial, clean = rgb(91, 70, 56), rgb(226, 171, 93), rgb(48, 173, 153)
local crew, automation, drone, depot = rgb(132, 194, 255), rgb(255, 190, 102), rgb(222, 174, 255), paper

local function round(object, radius)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius) })
end

local function label(parent, class, caption, position, size, textSize, color)
	return make(class, parent, {
		Position = position, Size = size, BackgroundTransparency = 1, BorderSizePixel = 0,
		Text = caption, TextSize = textSize, TextColor3 = color or paper, Font = Enum.Font.SourceSansBold,
	})
end

function Map.mount(player, playerGui, shared, rules, T)
	local data = require(shared:WaitForChild("MoonMapData"))
	local moon = require(shared:WaitForChild("PersistentMoon"))
	local freshMoon = shared:WaitForChild("FreshMoon")
	local cleaned = shared:WaitForChild("CleanedTiles")
	local total = shared:WaitForChild("TotalTiles")
	while shared:GetAttribute("MoonFleetEnabled") == nil do shared:GetAttributeChangedSignal("MoonFleetEnabled"):Wait() end
	local fleet = if shared:GetAttribute("MoonFleetEnabled") then workspace:WaitForChild("Lunar Fleet") else nil
	local vehicles = fleet and require(shared:WaitForChild("Fleet"))
	local progress = shared:WaitForChild("ZoneProgress")
	local screen = make("ScreenGui", playerGui, {
		Name = "Lunar Survey Map", ResetOnSpawn = false, DisplayOrder = 9, Enabled = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local shade = make("Frame", screen, {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = ink, BackgroundTransparency = 0.4, Active = true,
	})
	local card = make("Frame", shade, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -16, 1, -14), BackgroundColor3 = Style.ink, BorderSizePixel = 0,
	})
	round(card, 14)
	make("UISizeConstraint", card, { MaxSize = Vector2.new(690, 470) })
	make("UIStroke", card, { Color = cyan, Transparency = 0.45 })
	local title = label(card, "TextLabel", T("Lunar Survey"), UDim2.fromOffset(13, 6), UDim2.new(1, -65, 0, 34), 25)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local gate = label(card, "TextLabel", "", UDim2.new(0.49, 0, 0, 7), UDim2.new(0.51, -50, 0, 32), 15, cyan)
	gate.TextScaled, gate.TextXAlignment = true, Enum.TextXAlignment.Right
	make("UITextSizeConstraint", gate, { MaxTextSize = 15 })
	local close = label(card, "TextButton", "×", UDim2.new(1, -46, 0, 4), UDim2.fromOffset(40, 36), 28)
	close.Modal = true

	local scroller = make("ScrollingFrame", card, {
		Position = UDim2.fromOffset(10, 89), Size = UDim2.new(1, -20, 1, -152),
		BackgroundColor3 = ink, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 4, ScrollBarImageColor3 = cyan, ClipsDescendants = true,
	})
	round(scroller, 8)
	local canvas = make("Frame", scroller, { BackgroundTransparency = 1 })
	local field = make("Frame", canvas, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = rgb(30, 47, 69), BorderSizePixel = 0,
	})
	make("UIStroke", field, { Color = rgb(78, 105, 130), Transparency = 0.25 })

	local legends = {}
	for i, legend in {
		{ "■", "Dusty", dirty:Lerp(paper, 0.28) }, { "■", "Partial", partial }, { "■", "Clean", clean },
		{ "▲", "You", cyan }, { "●", "Crew", crew }, { "■", "Machines", automation },
		{ "◆", "Drones", drone }, { "+", "Depot / Exit", depot },
	} do
		local column, row = (i - 1) % 4, math.floor((i - 1) / 4)
		local item = label(card, "TextLabel", legend[1] .. " " .. T(legend[2]), UDim2.new(column / 4, 8, 1, -58 + row * 23),
			UDim2.new(0.25, -10, 0, 22), 16, legend[3])
		item.TextScaled = true
		make("UITextSizeConstraint", item, { MaxTextSize = 16 })
		legends[i] = item
	end

	local selected, zoom = 1, 1
	local fleetSelected, fleetButton, fleetPanel = false, nil, nil
	local fleetRows = {}
	local min, max
	local tabs, cells, markers = {}, {}, {}
	local function zoomTo(value, center)
		local old = scroller.CanvasSize
		local window = scroller.AbsoluteWindowSize
		local origin = scroller.CanvasPosition
		zoom = math.clamp(value, 1, 4)
		if not min or not max or window.X <= 0 or window.Y <= 0 then return end
		local span = max - min
		local factor = data.scale(window.X, window.Y, span.X, span.Y, rules.TileSize, 1) * zoom
		local w, h = span.X * factor, span.Y * factor
		local width, height = math.max(window.X, w + 14), math.max(window.Y, h + 14)
		field.Size = UDim2.fromOffset(w, h)
		canvas.Size = UDim2.fromOffset(width, height)
		scroller.CanvasSize = canvas.Size
		scroller.CanvasPosition = if center and old.X.Offset > 0 and old.Y.Offset > 0
			then Vector2.new((origin.X + window.X / 2) / old.X.Offset * width - window.X / 2,
				(origin.Y + window.Y / 2) / old.Y.Offset * height - window.Y / 2)
			else Vector2.new((width - window.X) / 2, (height - window.Y) / 2)
	end

	local function zoomButton(caption, x, multiplier, tip)
		local button = label(card, "TextButton", caption, UDim2.new(1, x, 0, 96), UDim2.fromOffset(36, 35), 26, ink)
		button.Name = T(tip)
		button.BackgroundColor3, button.BackgroundTransparency, button.ZIndex = cyan, 0, 4
		round(button, 7)
		button.Activated:Connect(function() zoomTo(zoom * multiplier, true) end)
	end
	zoomButton("−", -91, 1 / 1.5, "Zoom out")
	zoomButton("+", -49, 1.5, "Zoom in")
	local reset = label(card, "TextButton", T("Start fresh moon"), UDim2.new(0, 17, 0, 96),
		UDim2.fromOffset(138, 36), 16, ink)
	reset.BackgroundColor3, reset.BackgroundTransparency, reset.ZIndex = cyan, 0, 4
	reset.Visible = false
	round(reset, 7)
	local confirmUntil = 0
	reset.Activated:Connect(function()
		if os.clock() < confirmUntil then
			confirmUntil = 0
			freshMoon:FireServer()
		else
			confirmUntil = os.clock() + 4
		end
	end)
	local function fitHeight()
		local compact = card.AbsoluteSize.Y < 240
		local footer = if fleetSelected then math.floor(card.AbsoluteSize.Y * 0.38) + 100 elseif compact then 119 else 152
		scroller.Size = UDim2.new(1, -20, 1, -footer)
		if fleetPanel then
			fleetPanel.Size = UDim2.new(1, -20, 0, footer - 100)
		end
		for i, item in legends do
			local column, row = if compact then i - 1 else (i - 1) % 4, if compact then 0 else math.floor((i - 1) / 4)
			local columns = if compact then 8 else 4
			item.Position = UDim2.new(column / columns, 8, 1, (if compact then -26 else -58) + row * 23)
			item.Size = UDim2.new(1 / columns, -10, 0, 22)
			item.Visible = not fleetSelected
		end
	end
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHeight)
	fitHeight()
	scroller:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function() zoomTo(zoom, true) end)
	local dragStart, cartStart
	scroller.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragStart, cartStart = UserInputService:GetMouseLocation(), scroller.CanvasPosition
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragStart and input.UserInputType == Enum.UserInputType.MouseMovement then
			scroller.CanvasPosition = cartStart + dragStart - UserInputService:GetMouseLocation()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then dragStart = nil end
	end)

	local function plot(key, position, symbol, color, zIndex)
		if not position or not min or not max then return end
		local u, v = data.project(position.X, position.Z, min.X, min.Y, max.X, max.Y)
		if not u then return end
		local marker = markers[key]
		if not marker then
			marker = label(field, "TextLabel", symbol, UDim2.fromScale(u, v), UDim2.fromOffset(18, 18), 17, color)
			marker.AnchorPoint, marker.ZIndex = Vector2.new(0.5, 0.5), zIndex
			marker.TextStrokeTransparency = 0.2
			markers[key] = marker
		end
		marker.Position, marker.Visible = UDim2.fromScale(u, v), true
	end

	local function updateMarkers()
		for key, marker in markers do
			if typeof(key) == "Instance" and not key:IsDescendantOf(game) then
				marker:Destroy()
				markers[key] = nil
			else
				marker.Visible = false
			end
		end
		plot("depot", tabs[selected].progress:GetAttribute("MapDepot"), "+", depot, 2)
		local unlocked = Navigation.unlockedZone(player)
		if selected == 1 and not fleetSelected then
			for index = 2, #rules.Zones do
				plot(tabs[index].progress, tabs[index].progress:GetAttribute("EntryGate"), "↗", if unlocked == index then automation else cyan, 6)
			end
			local yard = workspace:FindFirstChild("Lunar Factory")
			if yard then plot("factory", yard:GetAttribute("GridOrigin"), "■", automation, 3) end
		end
		if fleetSelected then
			local unload = fleet:FindFirstChild("Fleet unloading pad")
			if unload then plot("unload", unload.Position, "↓", depot, 3) end
			for i, spec in vehicles.Balance.vehicles do
				local bay = fleet:FindFirstChild(spec.id)
				if bay then
					plot(bay, bay:GetAttribute("Position"), tostring(i), if i == 1 then cyan else automation, 5)
				end
			end
			return
		end
		local code = player:GetAttribute("MoonPartyCode")
		for _, member in Players:GetPlayers() do
			local root = member.Character and member.Character:FindFirstChild("HumanoidRootPart")
			local me = member == player
			if root and (me or data.sameCrew(code, member:GetAttribute("MoonPartyCode"))) then
				plot(member, root.Position, if me then "▲" else "●", if me then cyan else crew, if me then 4 else 3)
			end
		end
		for _, folderName in { "Build Sockets", "Survey Drones" } do
			local folder = workspace:FindFirstChild(folderName)
			if folder then
				local flying = folderName == "Survey Drones"
				for _, model in folder:GetChildren() do
					if model:IsA("Model") and model.PrimaryPart then
						plot(model, model:GetPivot().Position, if flying then "◆" else "■", if flying then drone else automation, 3)
					end
				end
			end
		end
	end

	local function updateCells(index)
		local tab = tabs[index]
		local encoded = tab.progress:GetAttribute("MapCells")
		if not encoded then return end
		local complete, inProgress, untouched = data.counts(encoded)
		tab.count.Text = T("%d clean · %d dusty", complete, inProgress + untouched)
		if index == selected then
			for i, cell in cells do
				local state = string.sub(encoded, i, i)
				cell.BackgroundColor3 = if state == "2" then clean elseif state == "1" then partial else dirty
			end
		end
	end

	local function selectZone(index, showFleet)
		selected = index
		fleetSelected = showFleet == true
		if fleetPanel then
			fleetPanel.Visible = fleetSelected
			fleetButton.BackgroundColor3 = if fleetSelected then rgb(45, 93, 111) else rgb(30, 47, 69)
		end
		fitHeight()
		local tab = tabs[index]
		min, max = tab.progress:GetAttribute("MapMin"), tab.progress:GetAttribute("MapMax")
		if not min or not max then return end
		local zone = rules.Zones[index]
		local span = max - min
		for i = 1, zone.columns * zone.rows do
			local x, z = data.cellPosition(zone, rules.TileSize, i)
			local u, v = data.project(x, z, min.X, min.Y, max.X, max.Y)
			local cell = cells[i]
			if not cell then
				cell = make("Frame", field, { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0 })
				cells[i] = cell
			end
			cell.Position = UDim2.fromScale(u, v)
			cell.Size = UDim2.fromScale(rules.TileSize / span.X, rules.TileSize / span.Y)
			cell.Visible = true
		end
		for i = zone.columns * zone.rows + 1, #cells do
			cells[i].Visible = false
		end
		for id, row in tabs do
			row.button.BackgroundColor3 = if not fleetSelected and id == index then rgb(45, 93, 111) else rgb(30, 47, 69)
		end
		updateCells(index)
		updateMarkers()
		zoomTo(1, false)
	end

	for column, index in { 2, 1, 3 } do
		local zone = rules.Zones[index]
		local columns = if fleet then 4 else 3
		local button = label(card, "TextButton", "", UDim2.new((column - 1) / columns, 10, 0, 42), UDim2.new(1 / columns, -10, 0, 40), 16)
		button.BackgroundTransparency = 0
		round(button, 7)
		Art.image(button, Art.zones[index], UDim2.fromOffset(2, 6), UDim2.fromOffset(28, 28))
		local name = label(button, "TextLabel", T(zone.name), UDim2.fromOffset(31, 0), UDim2.new(1, -33, 0, 21), 16)
		local count = label(button, "TextLabel", "", UDim2.fromOffset(31, 20), UDim2.new(1, -33, 0, 16), 13)
		for _, item in { name, count } do
			item.TextScaled = true
			make("UITextSizeConstraint", item, { MaxTextSize = item.TextSize })
		end
		local value = progress:WaitForChild(tostring(index))
		local flash = make("UIStroke", button, {
			Color = automation, Thickness = 3, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
		tabs[index] = { button = button, count = count, progress = value, flash = flash }
		value:GetAttributeChangedSignal("MapCells"):Connect(function()
			if screen.Enabled then updateCells(index) end
		end)
		button.Activated:Connect(function() selectZone(index) end)
	end
	if fleet then
		fleetButton = label(card, "TextButton", T("Fleet"), UDim2.new(0.75, 10, 0, 42), UDim2.new(0.25, -10, 0, 40), 16)
		fleetButton.BackgroundTransparency = 0
		round(fleetButton, 7)
		fleetButton.Activated:Connect(function() selectZone(1, true) end)
		fleetPanel = make("ScrollingFrame", card, {
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8),
			BackgroundTransparency = 1, ScrollBarThickness = 4, BorderSizePixel = 0, Visible = false,
			CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		})
		make("UIListLayout", fleetPanel, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
		for i, spec in vehicles.Balance.vehicles do
			local row = make("Frame", fleetPanel, {
				LayoutOrder = i, Size = UDim2.new(1, -7, 0, 66), BackgroundColor3 = rgb(30, 47, 69), BorderSizePixel = 0,
			})
			round(row, 6)
			Art.image(row, Art.fleet[i], UDim2.fromOffset(4, 1), UDim2.fromOffset(44, 44))
			local heading = FleetView.label(row, tostring(i) .. "   " .. T(spec.name), 17)
			heading.Position, heading.Size = UDim2.fromOffset(48, 0), UDim2.new(1, -53, 0, 22)
			heading.TextColor3 = if i == 1 then cyan else automation
			local state = FleetView.label(row, "", 15)
			state.Position, state.Size = UDim2.fromOffset(48, 22), UDim2.new(1, -53, 0, 20)
			local detail = make("Frame", row, { Position = UDim2.fromOffset(9, 44), Size = UDim2.new(1, -18, 0, 9), BackgroundTransparency = 1 })
			fleetRows[i] = { row = row, state = state, detail = detail }
		end
	end

	local function updateFleet()
		for i, spec in vehicles.Balance.vehicles do
			local bay = fleet:FindFirstChild(spec.id)
			if not bay then continue end
			local funded, driver = bay:GetAttribute("Funded") or 0, bay:GetAttribute("Driver")
			local row = fleetRows[i]
			local status = vehicles.status(funded, spec.price, driver)
			row.state.Text = if status == "Funding" then T("%d / %d CR funded", funded, spec.price)
				elseif status == "Driving" then T("Driving: %s", driver) else T("Parked")
			local entries = bay:FindFirstChild("Contributors")
			if entries and (row.funded ~= funded or row.entryCount ~= #entries:GetChildren()) then
				row.funded, row.entryCount = funded, #entries:GetChildren()
				row.detail:ClearAllChildren()
				local _, names = FleetView.bar(row.detail, bay, spec, T)
				for index, entry in names do entry.Position = UDim2.fromOffset(0, 9 + (index - 1) * 19) end
				row.row.Size = UDim2.new(1, -7, 0, 58 + #names * 19)
			end
		end
	end
	local function open(enabled)
		screen.Enabled = enabled
		confirmUntil = 0
		dragStart = nil
		if enabled then
			selectZone(Navigation.unlockedZone(player) or player:GetAttribute("MoonZoneIndex") or 1)
			for index in tabs do updateCells(index) end
		end
	end
	ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
		if who == player and fleet and prompt:GetAttribute("MoonFleetTerminal") then
			open(true)
			selectZone(1, true)
		end
	end)
	Dock.add(playerGui, 0, "map", T("Map"), cyan, "M").Activated:Connect(function() open(not screen.Enabled) end)
	close.Activated:Connect(function() open(false) end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.M then
			open(not screen.Enabled)
		elseif input.KeyCode == Enum.KeyCode.K and not UserInputService.TouchEnabled and screen.Enabled then
			open(false)
		end
	end)
	player.CharacterAdded:Connect(function() open(false) end)
	task.spawn(function()
		while screen.Parent do
			if screen.Enabled then
				local unlocked = Navigation.unlockedZone(player)
				for index, tab in tabs do
					tab.flash.Enabled = index == unlocked
					if tab.flash.Enabled then tab.flash.Transparency = 0.25 + 0.25 * math.sin(os.clock() * 6) end
				end
				title.Text = T("Moon clean: %d%%", moon.percent(cleaned.Value, total.Value))
				local persistent = shared:GetAttribute("PersistentMoon")
				local ready = shared:GetAttribute("MoonReady")
				reset.Visible = not fleetSelected and ready and cleaned.Value == total.Value
					and (not persistent or shared:GetAttribute("MoonHost") == player.UserId)
				reset.Text = T(if os.clock() < confirmUntil then "Reset dust only?" else "Start fresh moon")
				gate.Text = if fleetSelected then T("Fleet") elseif not ready then T("Host moon unavailable")
					elseif selected == unlocked then
					T(if rules.Zones[selected].gateX < 0 then "West airlock" else "East airlock")
					elseif selected == (player:GetAttribute("MoonZoneIndex") or 1) then
						T(if persistent then "CURRENT ZONE" else "Public practice")
					else T("Requires tool level %d", rules.Zones[selected].requiredTool)
				updateMarkers()
				if fleetSelected then updateFleet() end
			end
			task.wait(0.15)
		end
	end)
end

return Map
