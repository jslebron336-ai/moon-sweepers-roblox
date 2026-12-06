local CollectionService = game:GetService("CollectionService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers")
local Strings = require(shared.Strings)
local Rules = require(shared.Rules)
local StationLayout = require(shared.StationLayout)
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

local function station(parent, x, z, direction, title, action, accent, glyph, key, options)
	local module = Instance.new("Model")
	module.Name = title .. " module"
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

	local black = Color3.fromRGB(31, 35, 44)
	local halfWidth, halfDepth = StationLayout.halfWidth, StationLayout.halfDepth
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
	local header = panel("Facade display", 12.7, 1.46, 0.12, 0, 7.72, halfDepth + 0.56, black)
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
	lamp.Parent = panel("Hall light", 2.4, 0.1, 0.45, 0, 8.53, 0, paintedMetal, Enum.Material.Neon)
	panel("Comms mast", 0.17, 2, 0.17, 5.6, 10.1, -3, metal)
	panel("Mast beacon", 0.36, 0.3, 0.36, 5.6, 11.25, -3, accent, Enum.Material.Neon)
	if glyph == "↓" then
		panel("Dust intake chamber", 3.25, 1.9, 2.65, -4.6, 10.05, -2.7, safetyOrange)
		panel("Dust hopper opening", 3.55, 0.16, 2.9, -4.6, 11.06, -2.7, black)
	end

	local prompt = Instance.new("ProximityPrompt")
	localizePrompt(prompt, action, title, options and options.chineseAction)
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = StationLayout.activationDistance
	prompt.HoldDuration = options and options.holdDuration or 0.3
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = key == Enum.KeyCode.E and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY
	prompt.Parent = screen
	module.Parent = parent
	return prompt
end

function World.nearTerminal(prompt, position, radius)
	local terminal = prompt.Parent
	local offset = terminal.CFrame:PointToObjectSpace(position)
	return StationLayout.inReach(offset.X, offset.Y, offset.Z, radius)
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
		local signX, signZ = centerX + 17, firstRowZ - 5
		for _, offset in { -7, 7 } do
			part(field, "Dust sign post", Vector3.new(0.24, 4, 0.24),
				Vector3.new(signX + offset, 2, signZ), metal, Enum.Material.Metal)
		end
		sign(field, string.format("%s  /  %d CR PER UNIT", definition.dustName:upper(), definition.dustValue),
			accent, Vector3.new(signX, 4.3, signZ), Vector3.new(17, 1.6, 0.3), Enum.NormalId.Back,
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

function World.build(tileSize, zoneDefinitions, rebirthBonus, metaEnabled)
	LunarSky.configureLighting()
	Landscape.light()

	local moon = Instance.new("Folder")
	moon.Name = "Lunar Outpost 07"
	moon.Parent = workspace
	LunarSky.buildBackdrop(moon)

	part(moon, "Outpost deck", Vector3.new(90, 0.4, 31), Vector3.new(0, 0.1, -19), metal, Enum.Material.DiamondPlate)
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
	sign(moon, "LUNAR OUTPOST  /  07", ice, Vector3.new(0, 9, -32), Vector3.new(27, 3.1, 0.35))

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

	local sell = station(moon, -34, -22, 1, "01  DEPOT", "Sell lunar dust", ice, "↓", Enum.KeyCode.E)
	local tool = station(moon, -17, -22, 1, "02  TOOLS", "Upgrade sweeper", amber, "⚒", Enum.KeyCode.T)
	local pack = station(moon, 0, -22, 1, "03  BACKPACK", "Upgrade backpack", lilac, "▣", Enum.KeyCode.E)
	local rebirth = station(moon, 17, -22, 1, "04  REBIRTH", "Reset credits, gear & cargo", lime, "+", Enum.KeyCode.E, {
		subtitle = string.format("MAX TOOL REQUIRED  /  +%d%% BASE SALES", rebirthBonus * 100),
		chineseSubtitle = Z("MAX TOOL REQUIRED  /  +%d%% BASE SALES", rebirthBonus * 100),
		holdDuration = 1.5,
	})
	local drone = station(moon, 34, -22, 1, "05  DRONES", "Open drone bay", Color3.fromRGB(130, 227, 255), "✦", Enum.KeyCode.G)
	drone.GamepadKeyCode = Enum.KeyCode.ButtonL1
	local outfits = station(moon, 51, -22, 1, "06  OUTFITS", "Open outfit shop", Color3.fromRGB(255, 165, 208), "◇", Enum.KeyCode.E)
	outfits:SetAttribute("MoonOutfitTerminal", true)
	local metaStation
	if metaEnabled then
		metaStation = station(moon, -51, -22, 1, "07  LUNAR ARCHIVE", "Open Lunar Archive", lime, "◇", Enum.KeyCode.E)
	end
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

	return zones, sell, tool, pack, rebirth, spawn, drone, metaStation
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
