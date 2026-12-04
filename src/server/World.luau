local CollectionService = game:GetService("CollectionService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers")
local Strings = require(shared.Strings)
local Rules = require(shared.Rules)
local StationLayout = require(script.Parent.StationLayout)
local translations = shared:WaitForChild("MoonTranslations")
local Z = Strings.forLocale("zh-cn")
local Landscape = require(script.Parent.Landscape)
local LunarSky = require(script.Parent.LunarSky)
local RegolithTrail = require(script.Parent.RegolithTrail)

local World = {}
local rng = Random.new(40721)

local dark = Color3.fromRGB(67, 70, 73)
local metal = Color3.fromRGB(147, 150, 151)
local paintedMetal = Color3.fromRGB(232, 232, 235)
local safetyOrange = Color3.fromRGB(226, 105, 39)
local ice = Color3.fromRGB(92, 238, 227)
local amber = Color3.fromRGB(255, 200, 102)
local lilac = Color3.fromRGB(190, 162, 255)
local lime = Color3.fromRGB(195, 249, 120)
local dustColor = Color3.fromRGB(79, 72, 82)
local trailColor = Color3.fromRGB(252, 249, 247)
local pixelsPerStud = 6

local function part(parent, name, size, position, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function signLabel(surface, text, color, y, height, font, chinese)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.92, height)
	label.Position = UDim2.fromScale(0.04, y)
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.RootLocalizationTable = translations
	label:SetAttribute("MoonFormattedText", chinese ~= nil)
	label:SetAttribute("MoonChineseText", chinese or Z(text))
	CollectionService:AddTag(label, "MoonLocalized")
	label.Parent = surface
end

local function signPanel(surface, x, y, width, height, color)
	local panel = Instance.new("Frame")
	panel.Position = UDim2.fromScale(x, y)
	panel.Size = UDim2.fromScale(width, height)
	panel.BackgroundColor3 = color
	panel.BorderSizePixel = 0
	panel.Parent = surface
	return panel
end

local function sign(parent, title, accent, position, size, face, subtitle, chinese)
	local board = part(parent, title, size, position, metal, Enum.Material.Metal)
	board.CanCollide = false
	local surface = Instance.new("SurfaceGui")
	surface.Face = face or Enum.NormalId.Back
	surface.CanvasSize = subtitle and Vector2.new(640, 160) or Vector2.new(480, 112)
	surface.LightInfluence = 0
	surface.Parent = board
	local display = signPanel(surface, 0, 0, 1, 1, dark)
	signLabel(display, title, accent, 0.075, subtitle and 0.5 or 0.85, Enum.Font.GothamBold, chinese and chinese.title)
	if subtitle then
		signLabel(display, subtitle, Color3.fromRGB(222, 234, 246), 0.62, 0.27, Enum.Font.GothamMedium, chinese and chinese.subtitle)
	end

	local backing = Instance.new("SurfaceGui")
	backing.Name = "Metal backing"
	backing.Face = surface.Face == Enum.NormalId.Back and Enum.NormalId.Front or Enum.NormalId.Back
	backing.LightInfluence = 0.18
	backing.Parent = board
	local rearPlate = signPanel(backing, 0, 0, 1, 1, metal)
	local panels = math.max(1, math.floor(size.X / 4.5))
	for index = 0, panels - 1 do
		signPanel(rearPlate, (index + 0.025) / panels, 0.13, 0.95 / panels, 0.74, paintedMetal)
	end
	signPanel(rearPlate, 0.015, 0.07, 0.97, 0.035, accent:Lerp(paintedMetal, 0.68))
end

local function localizePrompt(prompt, action, title, chineseAction)
	prompt.ActionText = action
	prompt.ObjectText = title
	prompt.RootLocalizationTable = translations
	prompt:SetAttribute("MoonFormattedText", chineseAction ~= nil)
	prompt:SetAttribute("MoonChineseAction", chineseAction or Z(action))
	prompt:SetAttribute("MoonChineseText", Z(title))
	CollectionService:AddTag(prompt, "MoonLocalized")
end

local function stationExhibit(panel, glyph, accent)
	if glyph == "↓" then
		for x = -2.6, 2.6, 2.6 do
			local drum = panel("Cargo drum", 1.5, 1.2, 1.2, x, 0.75, -9.1, accent)
			drum.Shape = Enum.PartType.Cylinder
			drum.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		end
	elseif glyph == "⚒" then
		for x = -2.6, 2.6, 2.6 do
			panel("Sweeper head", 1.2, 0.36, 0.58, x, 0.26, -9.1, accent)
			local handle = panel("Sweeper handle", 0.2, 2.45, 0.2, x + 0.35, 1.54, -9.1, paintedMetal)
			handle.CFrame *= CFrame.Angles(0, 0, -0.29)
		end
	elseif glyph == "▣" then
		for x = -2.6, 2.6, 2.6 do
			panel("Cargo cell", 1.8, 1.65, 1.35, x, 0.825, -9.1, paintedMetal)
			panel("Cargo cell latch", 0.65, 0.19, 0.12, x, 0.89, -8.39, accent)
		end
	elseif glyph == "↻" then
		panel("Core housing", 3.3, 1, 2.4, 0, 0.5, -9.1, metal)
		local core = panel("Rebirth core", 2, 2, 2, 0, 1.9, -9.1, accent, Enum.Material.Neon)
		core.Shape = Enum.PartType.Ball
	elseif glyph == "✦" then
		panel("Drone fuselage", 1.65, 0.9, 1.55, 0, 1.55, -9.1, paintedMetal)
		panel("Drone wing", 4.6, 0.27, 0.6, 0, 1.6, -9.1, accent)
		for _, x in { -2.1, 2.1 } do
			panel("Drone nacelle", 0.73, 0.7, 1.37, x, 1.5, -9.1, metal)
		end
	elseif glyph == "◇" then
		panel("Suit display", 2, 1.5, 0.75, 0, 1.4, -9.1, paintedMetal)
		local helmet = panel("Helmet display", 1, 0.85, 0.95, 0, 2.5, -9.1, paintedMetal)
		helmet.Shape = Enum.PartType.Ball
		panel("Suit visor", 0.75, 0.22, 0.1, 0, 2.52, -8.66, accent)
	elseif glyph == "≡" then
		for index = -1, 1 do
			local height = 1.7 + index * 0.55
			panel("Dispatch status meter", 0.95, height, 0.22, index * 1.5, height / 2 + 0.28, -9.1, accent, Enum.Material.Neon)
		end
	end
end

local function station(parent, x, z, direction, title, action, accent, glyph, key, options)
	local module = Instance.new("Model")
	module.Name = title .. " module"
	local bay = options and options.outpost and StationLayout.outpost
	local floor = Rules.PlayableGroundY + 0.22
	local origin = CFrame.lookAt(Vector3.new(x, floor, z), Vector3.new(x, floor, z - direction))
	local function panel(name, sx, sy, sz, dx, dy, dz, color, material, solid)
		local p = part(module, name, Vector3.new(sx, sy, sz), Vector3.zero, color, material or Enum.Material.Metal)
		p.CFrame = origin * CFrame.new(dx, dy, dz)
		p.CanCollide, p.CanTouch = solid == true, false
		p.CanQuery = solid == true
		if solid and name ~= "Landing deck" then
			p:AddTag("MoonCameraObstruction")
		end
		return p
	end
	local function occluder(p)
		p:AddTag("MoonStationOccluder")
		return p
	end

	local black = Color3.fromRGB(31, 35, 44)
	local halfWidth, halfDepth = StationLayout.halfWidth, StationLayout.halfDepth
	local signY, signZ = 7.72, halfDepth + 0.56
	local door
	if bay then
		local width, height, depth = bay.width, bay.wallHeight, bay.front + bay.rear
		local centerZ = (bay.front - bay.rear) / 2
		local pier = (width - bay.openingWidth) / 2
		local raisedEnd = bay.front - bay.rampRun
		local deckCenterZ = (raisedEnd - bay.rear) / 2
		local deck = panel("Landing deck", width, 0.3, raisedEnd + bay.rear, 0, -0.15, deckCenterZ,
			metal, Enum.Material.DiamondPlate, true)
		module.PrimaryPart = deck
		module:SetAttribute("MoonStationCeiling", height)
		module:SetAttribute("MoonStationFrontEdge", bay.front - deckCenterZ)
		local rise = floor - bay.deckTop
		local ramp = panel("Entry ramp", width - 0.8, 0.3, math.sqrt(bay.rampRun ^ 2 + rise ^ 2),
			0, -rise / 2, bay.front - bay.rampRun / 2, metal, Enum.Material.DiamondPlate, true)
		ramp.CFrame *= CFrame.Angles(math.atan2(rise, bay.rampRun), 0, 0) * CFrame.new(0, -0.15, 0)
		door = Instance.new("Attachment")
		door.Name = "GuideDoor"
		door.Position = Vector3.new(0, bay.deckTop + 3 - floor + 0.15, bay.front + bay.doorOffset - deckCenterZ)
		door.Parent = deck
		signY, signZ = bay.openingHeight + 0.95, bay.front + 0.37

		occluder(panel("Pressure bulkhead", width, height, 0.45, 0, height / 2, -bay.rear, paintedMetal, nil, true))
		occluder(panel("Roof", width + 0.15, 0.42, depth + 0.8, 0, height + 0.21, centerZ + 0.3, paintedMetal, nil, true))
		occluder(panel("Front lintel", width, height - bay.openingHeight, 0.5, 0,
			(bay.openingHeight + height) / 2, bay.front, safetyOrange, nil, true))
		for _, side in { -1, 1 } do
			local wallX = side * (width / 2 - 0.22)
			occluder(panel("Pressure wall base", 0.44, 3, depth, wallX, 1.5, centerZ, paintedMetal, nil, true))
			occluder(panel("Observation wall", 0.44, 6.7, depth, wallX, 6.35, centerZ,
				Color3.fromRGB(111, 155, 180), Enum.Material.Glass, true)).Transparency = 0.45
			occluder(panel("Pressure wall crown", 0.44, height - 9.7, depth, wallX,
				(height + 9.7) / 2, centerZ, paintedMetal, nil, true))
			occluder(panel("Portal pier", pier, bay.openingHeight, 0.5, side * (width - pier) / 2,
				bay.openingHeight / 2, bay.front, paintedMetal, nil, true))
			occluder(panel("Door jamb", 0.18, bay.openingHeight, 0.12, side * (bay.openingWidth / 2 + 0.09),
				bay.openingHeight / 2, bay.front + 0.31, safetyOrange))
			occluder(panel("Sill band", 0.1, 0.55, depth, side * (width / 2 + 0.01), 0.5, centerZ, black))
			panel("Approach light", 0.18, 0.04, 4.25, side * 4.35, 0.03, 0.25, accent, Enum.Material.Neon)
		end
		panel("Interaction zone", 5.2, 0.045, 2.1, 0, 0.03, -1.05, black)
		for _, side in { -1, 1 } do
			panel("Interaction zone light", 4.8, 0.02, 0.08, 0, 0.064, -1.05 + side * 0.88, accent, Enum.Material.Neon)
		end
		panel("Threshold", bay.openingWidth, 0.035, 0.24, 0, -rise + 0.03, bay.front + 0.13, safetyOrange)
		stationExhibit(panel, glyph, accent)
	else
		panel("Landing deck", 15.4, 0.3, 16, 0, -0.15, 0.35, metal, Enum.Material.DiamondPlate, true)
		panel("Pressure bulkhead", 14.6, 8.6, 0.5, 0, 4.3, -halfDepth - 0.25, paintedMetal, nil, true)
		panel("Roof", 15.2, 0.5, 15.2, 0, StationLayout.ceiling + 0.25, 0, paintedMetal, nil, true)
		panel("Front lintel", 14.6, 1.7, 0.5, 0, 7.75, halfDepth + 0.25, safetyOrange, nil, true)
		for _, side in { -1, 1 } do
			panel("Pressure wall", 0.5, 8.6, 15, side * (halfWidth + 0.25), 4.3, 0, paintedMetal, nil, true)
			panel("Facade wall", 3.2, 6.9, 0.5, side * 5.7, 3.45, halfDepth + 0.25, paintedMetal, nil, true)
			panel("Door jamb", 0.26, 6.9, 0.23, side * 4.03, 3.45, halfDepth + 0.59, safetyOrange)
			panel("Doorway light", 0.1, 5.7, 0.1, side * 4.03, 3.45, halfDepth + 0.75, accent, Enum.Material.Neon)
			panel("Observation window", 2.32, 1.5, 0.12, side * 5.7, 4.2, halfDepth + 0.56, accent:Lerp(black, 0.74), Enum.Material.Glass)
			panel("Interior wall band", 0.08, 0.32, 13.9, side * (halfWidth - 0.05), 2.4, 0, safetyOrange)
			panel("Ceiling light strip", 0.2, 0.1, 11.8, side * 4.6, 8.52, 0, accent, Enum.Material.Neon)
			panel("Landing beacon", 0.45, 0.1, 0.45, side * 6.5, 0.05, 7.85, accent, Enum.Material.Neon)
		end
		panel("Threshold", 8, 0.04, 0.75, 0, 0.025, halfDepth, safetyOrange)
		for i = -6, 6 do
			local stripe = panel("Hazard stripe", 0.24, 0.02, 0.6, i * 0.58, 0.06, halfDepth, black)
			stripe.CFrame *= CFrame.Angles(0, math.rad(32), 0)
		end
	end

	local function display(board, width, height)
		local ui = Instance.new("SurfaceGui")
		ui.Face = Enum.NormalId.Back
		ui.CanvasSize = Vector2.new(width, height)
		ui.LightInfluence = 0
		ui.MaxDistance = 110
		ui.Parent = board
		return ui
	end

	local subtitle = options and options.subtitle
	local header = panel("Facade display", 12.7, 1.46, 0.12, 0, signY, signZ, black)
	if bay then
		occluder(header)
	end
	local facade = display(header, 840, 108)
	signLabel(facade, title, accent, 0.07, subtitle and 0.52 or 0.86, Enum.Font.SourceSansBold)
	if subtitle then
		signLabel(facade, subtitle, paintedMetal, 0.62, 0.3, Enum.Font.SourceSansSemibold, options.chineseSubtitle)
	end

	local terminalZ = StationLayout.terminalZ
	panel("Console plinth", 4.1, 2.4, 1.8, 0, 1.2, terminalZ - 1.05, paintedMetal, nil, true)
	panel("Console trim", 4.15, 0.18, 0.09, 0, 2.05, terminalZ - 0.09, safetyOrange)
	local screen = panel("Indoor terminal", 3.65, 1.55, 0.2, 0, StationLayout.terminalHeight, terminalZ, black, nil, true)
	local terminal = display(screen, 360, 150)
	signLabel(terminal, glyph, accent, 0.06, 0.43, Enum.Font.SourceSansBold)
	signLabel(terminal, title, paintedMetal, 0.53, 0.38, Enum.Font.SourceSansSemibold)

	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = Color3.fromRGB(223, 238, 255), 1.5, 18
	local roofHeight = if bay then bay.wallHeight else StationLayout.ceiling
	lamp.Parent = panel("Hall light", 2.4, 0.1, 0.45, 0, roofHeight - 0.07, 0, paintedMetal, Enum.Material.Neon)
	panel("Comms mast", 0.17, 2, 0.17, 5.6, roofHeight + 1.5, -3, metal)
	panel("Mast beacon", 0.36, 0.3, 0.36, 5.6, roofHeight + 2.65, -3, accent, Enum.Material.Neon)
	if glyph == "↓" then
		panel("Dust intake chamber", 3.25, 1.9, 2.65, -4.6, roofHeight + 1.45, -2.7, safetyOrange)
		panel("Dust hopper opening", 3.55, 0.16, 2.9, -4.6, roofHeight + 2.46, -2.7, black)
	end

	local prompt = Instance.new("ProximityPrompt")
	localizePrompt(prompt, action, title, options and options.chineseAction)
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 8
	prompt.HoldDuration = options and options.holdDuration or 0.3
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = key == Enum.KeyCode.E and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY
	prompt.Parent = screen
	module.Parent = parent
	if bay and options.guideDoor then
		shared:SetAttribute(options.guideDoor, door.WorldPosition)
	end
	return prompt
end

function World.nearTerminal(prompt, position, radius)
	local terminal = prompt.Parent
	local offset = terminal.CFrame:PointToObjectSpace(position)
	return offset.Magnitude <= radius and StationLayout.inside(offset.X, offset.Y, offset.Z)
end

local function landing(x, z, direction)
	local position = Vector3.new(x, 3.5, z)
	return CFrame.lookAt(position, position + Vector3.new(0, 0, direction))
end

local function dustSurface(parent, definition, tileSize)
	local width = (definition.columns + 1) * tileSize
	local depth = (definition.rows + 1) * tileSize
	local centerZ = definition.firstRowZ + (definition.rows - 1) * tileSize / 2
	local position = Vector3.new(definition.centerX, Rules.PlayableGroundY + 0.05, centerZ)
	local surface = part(parent, "Regolith trail surface", Vector3.new(width, 0.02, depth), position, trailColor)
	surface.Transparency = 1
	surface.CastShadow = false
	surface.CanCollide = false
	surface.CanTouch = false
	surface.CanQuery = false

	local canvas = Instance.new("SurfaceGui")
	canvas.Name = "Exposed regolith"
	canvas.Face = Enum.NormalId.Top
	canvas.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	canvas.PixelsPerStud = pixelsPerStud
	canvas.LightInfluence = 1
	canvas.MaxDistance = 220
	canvas.Parent = surface
	return canvas, position
end

local function buildZone(moon, definition, tileSize)
	local field = Instance.new("Folder")
	field.Name = definition.name
	field.Parent = moon
	local starter = definition.requiredTool == 1
	local accent = Color3.fromRGB(table.unpack(definition.accent))
	local centerX, firstRowZ = definition.centerX, definition.firstRowZ
	local halfWidth = starter and 104 or definition.columns * tileSize / 2 + 8
	local minZ = starter and -54 or firstRowZ - 20
	local maxZ = starter and 112 or firstRowZ + (definition.rows - 1) * tileSize + 8
	local zone = {
		definition = definition,
		minX = centerX - halfWidth, maxX = centerX + halfWidth,
		minZ = minZ, maxZ = maxZ,
		tiles = {},
		cleaned = 0,
		contributors = {},
	}

	Landscape.ground(field, zone, tileSize)
	if not starter then
		local entryDetails = string.format("TOOL LV %d  /  %d CR PER UNIT", definition.requiredTool, definition.dustValue)
		zone.entry = station(moon, definition.gateX, -6.5, -1, definition.name:upper(),
			string.format("Enter (Tool Lv %d)", definition.requiredTool), accent, "↗", Enum.KeyCode.E, {
				chineseAction = Z("Enter (Tool Lv %d)", definition.requiredTool),
				subtitle = entryDetails,
				chineseSubtitle = Z("TOOL LV %d  /  %d CR PER UNIT", definition.requiredTool, definition.dustValue),
			})
		zone.exit = station(field, centerX, firstRowZ - 17, 1, "OUTPOST 07", "Return to depot", accent, "↵",
			Enum.KeyCode.E, { subtitle = "RETURN AIRLOCK  /  DEPOT & UPGRADES" })
		zone.arrival = landing(centerX, firstRowZ - 6, 1)
		zone.returnPoint = landing(definition.gateX, -17.5, -1)
		sign(field, string.format("%s  /  %d CR PER UNIT", definition.dustName:upper(), definition.dustValue),
			accent, Vector3.new(centerX, 4.3, firstRowZ - 1), Vector3.new(21, 1.6, 0.3), Enum.NormalId.Front,
			nil, { title = Z("%s  /  %d CR PER UNIT", Z(definition.dustName:upper()), definition.dustValue) })
	end

	local canvas, origin = dustSurface(field, definition, tileSize)
	for row = 0, definition.rows - 1 do
		for column = 1, definition.columns do
			local x = centerX + (column - (definition.columns + 1) / 2) * tileSize
			local position = Vector3.new(x, 0.06, firstRowZ + row * tileSize)
			local variation = rng:NextNumber(0, 0.1)
			local quantity = rng:NextInteger(2, 4)
			local stamp = Instance.new("ImageLabel")
			stamp.Name = "Brush mark"
			stamp.AnchorPoint = Vector2.new(0.5, 0.5)
			local u, v = RegolithTrail.topOffset(position.X - origin.X, position.Z - origin.Z, pixelsPerStud)
			stamp.Position = UDim2.new(0.5, u, 0.5, v)
			stamp.BackgroundTransparency = 1
			stamp.Image = "rbxasset://textures/glow.png"
			stamp.ImageColor3 = trailColor:Lerp(accent, 0.09)
			stamp.ZIndex = 2
			stamp.Visible = false
			local dust = Instance.new("Frame")
			dust.Name = "Surface dust"
			dust.AnchorPoint = stamp.AnchorPoint
			dust.Position = stamp.Position
			dust.BorderSizePixel = 0
			dust.ZIndex = 1
			dust.Size = UDim2.fromOffset(tileSize * pixelsPerStud, tileSize * pixelsPerStud)
			dust.BackgroundColor3 = dustColor:Lerp(accent, 0.2 + variation)
			dust.BackgroundTransparency = RegolithTrail.dustTransparency(quantity, quantity)
			dust.Parent = canvas
			stamp.Parent = canvas
			local tile = {
				position = position, remaining = quantity, original = quantity,
				tileSize = tileSize, variation = variation, stamp = stamp, dust = dust,
			}
			table.insert(zone.tiles, tile)
		end
	end
	return zone
end

function World.build(tileSize, zoneDefinitions, rebirthBonus)
	LunarSky.configureLighting()
	Landscape.light()

	local moon = Instance.new("Folder")
	moon.Name = "Lunar Outpost 07"
	moon.Parent = workspace
	LunarSky.buildBackdrop(moon)

	part(moon, "Outpost deck", Vector3.new(122, 0.4, 32), Vector3.new(16, 0.1, -19), metal, Enum.Material.DiamondPlate)
	for x = -36, 36, 18 do
		for _, side in { -1, 1 } do
			local inset = part(moon, "Deck inset", Vector3.new(2.8, 0.045, 0.19),
				Vector3.new(x, 0.32, -19 + side * 14.7), paintedMetal, Enum.Material.Metal)
			inset.CanCollide = false
		end
	end
	local stripe = part(moon, "Runway stripe", Vector3.new(86, 0.06, 0.22), Vector3.new(0, 0.33, -4),
		ice:Lerp(metal, 0.65), Enum.Material.Metal)
	stripe.CanCollide = false
	sign(moon, "LUNAR OUTPOST  /  07", ice, Vector3.new(0, 21, -37), Vector3.new(27, 3.1, 0.35))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Arrival"
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.4, -9), Vector3.new(0, 0.4, 12))
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Material = Enum.Material.Metal
	spawn.Color = paintedMetal:Lerp(ice, 0.16)
	spawn.Parent = moon

	local sell = station(moon, -34, -22, 1, "01  DEPOT", "Sell lunar dust", ice, "↓", Enum.KeyCode.E,
		{ outpost = true, guideDoor = "GuideSellDoor" })
	local tool = station(moon, -17, -22, 1, "02  TOOLS", "Upgrade sweeper", amber, "⚒", Enum.KeyCode.F,
		{ outpost = true, guideDoor = "GuideUpgradeDoor" })
	local pack = station(moon, 0, -22, 1, "03  BACKPACK", "Upgrade backpack", lilac, "▣", Enum.KeyCode.E,
		{ outpost = true, guideDoor = "GuideBackpackDoor" })
	local rebirth = station(moon, 17, -22, 1, "04  REBIRTH", "Reset credits, gear & cargo", lime, "↻", Enum.KeyCode.E, {
		outpost = true,
		subtitle = string.format("MAX TOOL REQUIRED  /  +%d%% BASE SALES", rebirthBonus * 100),
		chineseSubtitle = Z("MAX TOOL REQUIRED  /  +%d%% BASE SALES", rebirthBonus * 100),
		holdDuration = 1.5,
	})
	local drone = station(moon, 34, -22, 1, "05  DRONES", "Open drone bay", Color3.fromRGB(130, 227, 255), "✦", Enum.KeyCode.R,
		{ outpost = true })
	drone.GamepadKeyCode = Enum.KeyCode.ButtonL1
	local outfits = station(moon, 51, -22, 1, "06  OUTFITS", "Open outfit shop", Color3.fromRGB(255, 165, 208), "◇", Enum.KeyCode.E,
		{ outpost = true })
	outfits:SetAttribute("MoonOutfitTerminal", true)
	local dispatch = station(moon, 68, -22, 1, "07  DISPATCH", "DISPATCH", Color3.fromRGB(146, 208, 255), "≡", Enum.KeyCode.E,
		{ outpost = true, subtitle = "DAILY REWARDS / GLOBAL RANKS" })
	dispatch:SetAttribute("StationMenu", "dispatch")
	for id, prompt in { depot = sell, tools = tool, storage = pack, drone = drone } do
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt:SetAttribute("MissionStation", id)
	end

	for x = -76, 76, 8 do
		local marker = part(moon, "Field marker", Vector3.new(1, 0.15, 0.65), Vector3.new(x, 0.18, 1),
			amber:Lerp(metal, 0.5), Enum.Material.Metal)
		marker.CanCollide = false
	end

	local zones = {}
	for _, definition in zoneDefinitions do
		table.insert(zones, buildZone(moon, definition, tileSize))
	end

	return zones, sell, tool, pack, rebirth, spawn, drone
end

function World.findZone(zones, position)
	for _, zone in zones do
		if position.X >= zone.minX and position.X <= zone.maxX
			and position.Z >= zone.minZ and position.Z <= zone.maxZ then
			return zone
		end
	end
	return nil
end

function World.paint(tile)
	local stamp = tile.stamp
	tile.dust.BackgroundTransparency = RegolithTrail.dustTransparency(tile.remaining, tile.original)
	if tile.remaining == tile.original then
		stamp.Visible = false
		return
	end
	local width, depth, transparency = RegolithTrail.style(tile.remaining, tile.original, tile.tileSize, tile.variation)
	stamp.Size = UDim2.fromOffset(depth * pixelsPerStud, width * pixelsPerStud)
	stamp.ImageTransparency = transparency
	stamp.Visible = true
end

return World
