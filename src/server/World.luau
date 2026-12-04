local CollectionService = game:GetService("CollectionService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers")
local Strings = require(shared.Strings)
local Rules = require(shared.Rules)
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

local function stationModule(parent, x, z, title, accent, glyph, console)
	local module = Instance.new("Model")
	module.Name = title .. " module"
	module.Parent = parent
	local function panel(name, sx, sy, sz, dx, y, dz, color, material)
		local p = part(module, name, Vector3.new(sx, sy, sz), Vector3.new(x + dx, y, z + dz), color, material or Enum.Material.Metal)
		p.CanCollide, p.CanTouch = false, false
		p:AddTag("MoonCameraObstruction")
		return p
	end
	local black = Color3.fromRGB(31, 35, 44)
	panel("Landing deck", 14, 0.25, 9.6, 0, 2.06, -0.15, metal, Enum.Material.DiamondPlate)
	panel("Pressurized rear wall", 12.6, 5.2, 0.48, 0, 4.55, -4.25, paintedMetal)
	panel("Ceiling", 13.5, 0.42, 7.8, 0, 7.18, -0.7, paintedMetal)
	panel("Roof warning band", 13.4, 0.23, 0.16, 0, 7.04, 3.24, safetyOrange)
	for _, side in { -1, 1 } do
		panel("Pressure wall", 0.46, 5, 7.1, side * 6.1, 4.5, -0.7, paintedMetal)
		panel("Facade wall", 3.7, 4.85, 0.48, side * 4.42, 4.59, 2.6, paintedMetal)
		panel("Door jamb", 0.24, 4.1, 0.38, side * 2.42, 4.3, 2.86, safetyOrange)
		panel("Doorway light", 0.07, 2.65, 0.1, side * 2.42, 4.27, 3.095, accent, Enum.Material.Neon)
		panel("Window frame", 2.65, 1.55, 0.19, side * 4.48, 4.81, 2.9, black)
		panel("Observation window", 2.37, 1.24, 0.08, side * 4.48, 4.81, 3.025, accent:Lerp(black, 0.62), Enum.Material.Glass)
		panel("Window reflection", 2.22, 0.025, 0.022, side * 4.48, 5.11, 3.085, accent, Enum.Material.Neon)
		panel("Landing beacon", 0.44, 0.13, 0.44, side * 6, 2.26, 4.28, accent, Enum.Material.Neon)
	end
	panel("Threshold", 4.8, 0.12, 0.5, 0, 2.22, 3.49, safetyOrange)
	for i = -5, 5 do
		local stripe = panel("Threshold hazard stripe", 0.18, 0.03, 0.39, i * 0.39, 2.296, 3.49, black)
		stripe.CFrame *= CFrame.Angles(0, math.rad(30), 0)
	end
	local header = panel("Integrated facade signage", 11.55, 0.97, 0.14, 0, 6.38, 2.98, black)
	local display = Instance.new("SurfaceGui")
	display.Face = Enum.NormalId.Back
	display.CanvasSize = Vector2.new(750, 75)
	display.LightInfluence = 0
	display.Parent = header
	signLabel(display, title, accent:Lerp(Color3.new(1, 1, 1), 0.28), 0.13, 0.74, Enum.Font.SourceSansSemibold)
	panel("Console pedestal", 2.25, 1.57, 1.22, 0, 2.98, 0.2, paintedMetal)
	panel("Console accent", 2.18, 0.19, 0.12, 0, 3.36, 0.88, safetyOrange)
	local screen = panel("Kiosk screen", 1.65, 0.88, 0.14, 0, 3.97, 0.62, accent:Lerp(black, 0.8), Enum.Material.Neon)
	local ui = Instance.new("SurfaceGui")
	ui.Face = Enum.NormalId.Back
	ui.LightInfluence = 0
	ui.Parent = screen
	local icon = Instance.new("TextLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(1, 1)
	icon.Font = Enum.Font.SourceSansSemibold
	icon.TextColor3 = accent
	icon.TextScaled = true
	icon.Text = glyph
	icon.Parent = ui
	panel("Comms mast", 0.14, 1.81, 0.14, 4.95, 8.27, -2, metal)
	panel("Comms crossbar", 1.75, 0.11, 0.13, 4.95, 8.84, -2, metal)
	panel("Mast beacon", 0.25, 0.23, 0.25, 4.95, 9.27, -2, accent, Enum.Material.Neon)
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = accent, 0.9, 8
	lamp.Parent = screen
	if glyph == "↓" then
		panel("Dust intake chamber", 2.75, 1.9, 2.15, -4.65, 8.34, -1.87, safetyOrange)
		panel("Dust hopper opening", 2.84, 0.13, 2.23, -4.65, 9.31, -1.87, black)
		for _, side in { -1, 1 } do
			local lip = panel("Sloped intake hopper", 0.18, 1.42, 2.5, -4.65 + side * 1.48, 8.86, -1.87, safetyOrange)
			lip.CFrame *= CFrame.Angles(0, 0, math.rad(-side * 26))
		end
		panel("Intake status light", 1.53, 0.11, 0.1, -4.65, 8.18, -0.75, accent, Enum.Material.Neon)
	end
	console.Transparency = 1
	console.CanQuery = false
end

local function station(parent, x, title, action, accent, key, options)
	local z = -19
	part(parent, title .. " platform", Vector3.new(13, 0.55, 10), Vector3.new(x, 0.24, z), metal, Enum.Material.DiamondPlate)
	local guide = part(parent, "Guide light", Vector3.new(12, 0.05, 0.12), Vector3.new(x, 0.54, z + 4.8),
		accent:Lerp(paintedMetal, 0.35), Enum.Material.Neon)
	guide.CanCollide = false
	local console = part(parent, title, Vector3.new(5.5, 2.6, 3), Vector3.new(x, 1.8, z), paintedMetal, Enum.Material.Metal)
	local icons = { ["01  DEPOT"] = "↓", ["02  TOOLS"] = "⚒", ["03  BACKPACK"] = "▣" }
	local glyph = icons[title]
	if glyph then
		stationModule(parent, x, z, title, accent, glyph, console)
	else
		local fascia = part(parent, "Console fascia", Vector3.new(5.12, 1.27, 0.16),
			Vector3.new(x, 2.34, z + 1.52), metal, Enum.Material.DiamondPlate)
		fascia.CanCollide = false
		local trim = part(parent, "Console light", Vector3.new(4.9, 0.08, 0.05),
			Vector3.new(x, 2.86, z + 1.62), accent:Lerp(Color3.new(1, 1, 1), 0.38), Enum.Material.Neon)
		trim.CanCollide = false
		local light = Instance.new("SurfaceLight")
		light.Face = Enum.NormalId.Back
		light.Brightness = 0.75
		light.Range = 9
		light.Angle = 130
		light.Color = trim.Color
		light.Parent = trim
		if options then
			local panel = part(parent, "Rebirth console badge", Vector3.new(3.1, 0.32, 0.06),
				Vector3.new(x, 1.9, z + 1.63), accent:Lerp(metal, 0.55), Enum.Material.Metal)
			panel.CanCollide = false
		end
		sign(parent, title, accent, Vector3.new(x, 5.4, z), Vector3.new(options and 15 or 11, options and 3 or 2.2, 0.3),
			nil, options and options.subtitle, options and options.chinese)
	end
	local prompt = Instance.new("ProximityPrompt")
	localizePrompt(prompt, action, title)
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = key == Enum.KeyCode.E and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 9
	prompt.HoldDuration = options and options.holdDuration or 0.3
	prompt.Parent = console
	return prompt
end

local function airlock(parent, x, z, title, action, accent, face, subtitle, chinese)
	local threshold = part(parent, "Airlock threshold", Vector3.new(8, 0.12, 3.6), Vector3.new(x, 0.26, z), dark, Enum.Material.DiamondPlate)
	threshold.CanCollide = false
	for _, side in { -1, 1 } do
		part(parent, "Airlock pillar", Vector3.new(0.8, 6, 1.2), Vector3.new(x + side * 3, 2.9, z), metal, Enum.Material.Metal)
		local guide = part(parent, "Airlock guide light", Vector3.new(0.22, 0.1, 3.6),
			Vector3.new(x + side * 3.72, 0.36, z), accent, Enum.Material.Neon)
		guide.CanCollide = false
	end
	part(parent, "Airlock lintel", Vector3.new(6.8, 0.55, 1.2), Vector3.new(x, 5.9, z), metal, Enum.Material.Metal)
	local barrier = part(parent, title, Vector3.new(5.2, 5.6, 0.35), Vector3.new(x, 2.7, z), accent, Enum.Material.Glass)
	barrier.Transparency = 0.76
	sign(parent, title, accent, Vector3.new(x, 7.55, z), Vector3.new(17, 2.7, 0.3), face, subtitle, chinese)

	local prompt = Instance.new("ProximityPrompt")
	localizePrompt(prompt, action, title, chinese and chinese.action)
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 8
	prompt.HoldDuration = 0.3
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = barrier
	return prompt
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
		zone.entry = airlock(moon, definition.gateX, -3, definition.name:upper(),
			string.format("Enter (Tool Lv %d)", definition.requiredTool), accent, Enum.NormalId.Front, entryDetails, {
				action = Z("Enter (Tool Lv %d)", definition.requiredTool),
				subtitle = Z("TOOL LV %d  /  %d CR PER UNIT", definition.requiredTool, definition.dustValue),
			})
		zone.exit = airlock(field, centerX, firstRowZ - 16, "OUTPOST 07", "Return to depot", accent,
			Enum.NormalId.Back, "RETURN AIRLOCK  /  DEPOT & UPGRADES")
		zone.arrival = landing(centerX, firstRowZ - 10, 1)
		zone.returnPoint = landing(definition.gateX, -9, -1)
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

	local sell = station(moon, -34, "01  DEPOT", "Sell lunar dust", ice, Enum.KeyCode.E)
	local tool = station(moon, -17, "02  TOOLS", "Upgrade sweeper", amber, Enum.KeyCode.F)
	local pack = station(moon, 0, "03  BACKPACK", "Upgrade backpack", lilac, Enum.KeyCode.E)
	local rebirth = station(moon, 17, "04  REBIRTH", "Reset credits, gear & cargo", lime, Enum.KeyCode.E, {
		subtitle = string.format("MAX TOOL REQUIRED  /  +%d%% BASE SALES", rebirthBonus * 100),
		chinese = { subtitle = Z("MAX TOOL REQUIRED  /  +%d%% BASE SALES", rebirthBonus * 100) },
		holdDuration = 1.5,
	})
	local drone = station(moon, 34, "05  DRONES", "Open drone bay", Color3.fromRGB(130, 227, 255), Enum.KeyCode.R)
	drone.GamepadKeyCode = Enum.KeyCode.ButtonL1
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
