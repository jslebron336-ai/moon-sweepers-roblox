local Lighting = game:GetService("Lighting")

local World = {}
local rng = Random.new(40721)

local dark = Color3.fromRGB(33, 39, 56)
local metal = Color3.fromRGB(63, 78, 94)
local ice = Color3.fromRGB(92, 238, 227)
local amber = Color3.fromRGB(255, 200, 102)
local lilac = Color3.fromRGB(190, 162, 255)
local lime = Color3.fromRGB(195, 249, 120)
local clean = Color3.fromRGB(81, 104, 130)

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

local function signLabel(surface, text, color, y, height, font)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.92, height)
	label.Position = UDim2.fromScale(0.04, y)
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.Parent = surface
end

local function sign(parent, title, accent, position, size, face, subtitle)
	local board = part(parent, title, size, position, dark)
	board.CanCollide = false
	local surface = Instance.new("SurfaceGui")
	surface.Face = face or Enum.NormalId.Back
	surface.CanvasSize = subtitle and Vector2.new(640, 160) or Vector2.new(480, 112)
	surface.LightInfluence = 0
	surface.Parent = board
	signLabel(surface, title, accent, 0.075, subtitle and 0.5 or 0.85, Enum.Font.GothamBold)
	if subtitle then
		signLabel(surface, subtitle, Color3.fromRGB(222, 234, 246), 0.62, 0.27, Enum.Font.GothamMedium)
	end
end

local function station(parent, x, title, action, accent, key, options)
	local z = -19
	part(parent, title .. " platform", Vector3.new(13, 0.55, 10), Vector3.new(x, 0.24, z), metal, Enum.Material.DiamondPlate)
	part(parent, "Guide light", Vector3.new(13, 0.12, 0.35), Vector3.new(x, 0.57, z + 4.8), accent, Enum.Material.Neon)
	local console = part(parent, title, Vector3.new(5.5, 2.6, 3), Vector3.new(x, 1.8, z), dark, Enum.Material.Metal)
	part(parent, "Console light", Vector3.new(5.55, 0.2, 3.05), Vector3.new(x, 2.75, z), accent, Enum.Material.Neon)
	if options then
		local panel = part(parent, "Rebirth console badge", Vector3.new(3.1, 0.32, 0.2), Vector3.new(x, 1.9, z + 1.52), accent, Enum.Material.Neon)
		panel.CanCollide = false
	end
	sign(parent, title, accent, Vector3.new(x, 5.4, z), Vector3.new(options and 15 or 11, options and 3 or 2.2, 0.3),
		nil, options and options.subtitle)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = title
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = key == Enum.KeyCode.E and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 9
	prompt.HoldDuration = options and options.holdDuration or 0.3
	prompt.Parent = console
	return prompt
end

local function airlock(parent, x, z, title, action, accent, face, subtitle)
	local threshold = part(parent, "Airlock threshold", Vector3.new(8, 0.12, 3.6), Vector3.new(x, 0.26, z), dark, Enum.Material.DiamondPlate)
	threshold.CanCollide = false
	for _, side in { -1, 1 } do
		part(parent, "Airlock pillar", Vector3.new(0.8, 6, 1.2), Vector3.new(x + side * 3, 2.9, z), metal, Enum.Material.Metal)
		local guide = part(parent, "Airlock guide light", Vector3.new(0.22, 0.1, 3.6),
			Vector3.new(x + side * 3.72, 0.36, z), accent, Enum.Material.Neon)
		guide.CanCollide = false
	end
	part(parent, "Airlock lintel", Vector3.new(6.8, 0.55, 1.2), Vector3.new(x, 5.9, z), metal, Enum.Material.Metal)
	local barrier = part(parent, title, Vector3.new(5.2, 5.6, 0.35), Vector3.new(x, 2.7, z), accent, Enum.Material.Neon)
	barrier.Transparency = 0.7
	sign(parent, title, accent, Vector3.new(x, 7.55, z), Vector3.new(17, 2.7, 0.3), face, subtitle)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = title
	prompt.ActionText = action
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

local function buildZone(moon, definition, tileSize)
	local field = Instance.new("Folder")
	field.Name = definition.name
	field.Parent = moon
	local starter = definition.requiredTool == 1
	local accent = Color3.fromRGB(table.unpack(definition.accent))
	local material = Enum.Material[definition.material]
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
	}

	if not starter then
		part(field, "Bedrock", Vector3.new(halfWidth * 2, 7, maxZ - minZ),
			Vector3.new(centerX, -3.6, (minZ + maxZ) / 2), accent:Lerp(dark, 0.8), Enum.Material.Slate)
		local entryDetails = string.format("TOOL LV %d  /  %d CR PER UNIT", definition.requiredTool, definition.dustValue)
		zone.entry = airlock(moon, definition.gateX, -3, definition.name:upper(),
			string.format("Enter (Tool Lv %d)", definition.requiredTool), accent, Enum.NormalId.Front, entryDetails)
		zone.exit = airlock(field, centerX, firstRowZ - 16, "OUTPOST 07", "Return to depot", accent,
			Enum.NormalId.Back, "RETURN AIRLOCK  /  DEPOT & UPGRADES")
		zone.arrival = landing(centerX, firstRowZ - 10, 1)
		zone.returnPoint = landing(definition.gateX, -9, -1)
		sign(field, string.format("%s  /  %d CR PER UNIT", definition.dustName:upper(), definition.dustValue),
			accent, Vector3.new(centerX, 4.3, firstRowZ - 1), Vector3.new(21, 1.6, 0.3), Enum.NormalId.Front)
	end

	for row = 0, definition.rows - 1 do
		for column = 1, definition.columns do
			local x = centerX + (column - (definition.columns + 1) / 2) * tileSize
			local position = Vector3.new(x, 0.06, firstRowZ + row * tileSize)
			local color = accent:Lerp(dark, rng:NextNumber(0, 0.27))
			local quantity = rng:NextInteger(2, 4)
			local p = part(field, definition.dustName, Vector3.new(tileSize - 0.13, 0.32, tileSize - 0.13), position, color, material)
			p.CanCollide = false
			table.insert(zone.tiles, { part = p, remaining = quantity, original = quantity, dustyColor = color, dustyMaterial = material })
		end
	end
	return zone
end

function World.build(tileSize, zoneDefinitions, rebirthBonus)
	Lighting.ClockTime = 0
	Lighting.Brightness = 1.8
	Lighting.Ambient = Color3.fromRGB(102, 111, 142)
	Lighting.OutdoorAmbient = Color3.fromRGB(142, 151, 186)

	local sky = Instance.new("Sky")
	for _, face in {"Bk", "Dn", "Ft", "Lf", "Rt", "Up"} do
		sky["Skybox" .. face] = ""
	end
	sky.StarCount = 5000
	sky.SunAngularSize = 0
	sky.MoonAngularSize = 0
	sky.Parent = Lighting

	local moon = Instance.new("Folder")
	moon.Name = "Lunar Outpost 07"
	moon.Parent = workspace

	part(moon, "Bedrock", Vector3.new(208, 5, 166), Vector3.new(0, -2.6, 29), Color3.fromRGB(64, 68, 86), Enum.Material.Slate)
	part(moon, "Outpost deck", Vector3.new(90, 0.4, 31), Vector3.new(0, 0.1, -19), dark, Enum.Material.Metal)
	part(moon, "Runway stripe", Vector3.new(86, 0.12, 0.3), Vector3.new(0, 0.34, -4), ice, Enum.Material.Neon)
	sign(moon, "LUNAR OUTPOST  /  07", ice, Vector3.new(0, 9, -32), Vector3.new(27, 3.1, 0.35))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Arrival"
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.4, -9), Vector3.new(0, 0.4, 12))
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Material = Enum.Material.Metal
	spawn.Color = Color3.fromRGB(68, 94, 110)
	spawn.Parent = moon

	local sell = station(moon, -34, "01  DEPOT", "Sell lunar dust", ice, Enum.KeyCode.E)
	local tool = station(moon, -17, "02  TOOLS", "Upgrade sweeper", amber, Enum.KeyCode.F)
	local pack = station(moon, 0, "03  STORAGE", "Upgrade backpack", lilac, Enum.KeyCode.E)
	local rebirth = station(moon, 17, "04  REBIRTH", "Reset credits, gear & cargo", lime, Enum.KeyCode.E, {
		subtitle = string.format("MAX TOOL REQUIRED  /  +%d%% BASE SALES", rebirthBonus * 100),
		holdDuration = 1.5,
	})
	local drone = station(moon, 34, "05  DRONES", "Open drone bay", Color3.fromRGB(130, 227, 255), Enum.KeyCode.R)
	drone.GamepadKeyCode = Enum.KeyCode.ButtonL1
	for id, prompt in { depot = sell, tools = tool, storage = pack, drone = drone } do
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt:SetAttribute("MissionStation", id)
	end

	local planet = part(moon, "Blue planet", Vector3.one * 99, Vector3.new(130, 106, 440), Color3.fromRGB(62, 119, 212), Enum.Material.Neon)
	planet.Shape = Enum.PartType.Ball
	planet.CanCollide = false
	planet.CanQuery = false
	for i = 1, 65 do
		local rock = part(moon, "Basalt", Vector3.new(rng:NextNumber(2, 9), rng:NextNumber(1, 6), rng:NextNumber(3, 11)),
			Vector3.new((i % 2 == 0 and -1 or 1) * rng:NextNumber(83, 106), 0.1, rng:NextNumber(-49, 111)),
			Color3.fromRGB(76, 81, 100), Enum.Material.Slate)
		rock.Orientation = Vector3.new(rng:NextNumber(-40, 40), rng:NextNumber(0, 180), rng:NextNumber(-40, 40))
		rock.CanCollide = false
	end
	for x = -76, 76, 8 do
		part(moon, "Field marker", Vector3.new(1, 0.15, 0.65), Vector3.new(x, 0.18, 1), amber, Enum.Material.Neon)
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
	if tile.remaining == 0 then
		tile.part.Color = clean
		tile.part.Material = Enum.Material.Slate
	else
		tile.part.Color = tile.dustyColor:Lerp(clean, (1 - tile.remaining / tile.original) * 0.5)
		tile.part.Material = tile.dustyMaterial
	end
end

return World
