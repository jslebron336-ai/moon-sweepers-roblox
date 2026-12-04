local StationVisuals = {}

StationVisuals.locations = {
	depot = { -34, -19 },
	tools = { -17, -19 },
	storage = { 0, -19 },
	rebirth = { 17, -19 },
	drone = { 34, -19 },
	outfits = { -8.5, -44 },
	dispatch = { 8.5, -44 },
}

local function rect(parent, color, x, y, w, h)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(w, h)
	frame.Parent = parent
	return frame
end

local function label(parent, text, color, x, y, w, h, font)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Position = UDim2.fromScale(x, y)
	item.Size = UDim2.fromScale(w, h)
	item.Text = text
	item.TextColor3 = color
	item.Font = font or Enum.Font.GothamBold
	item.TextScaled = true
	item.Parent = parent
	return item
end

local function display(board, face, width, height)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.CanvasSize = Vector2.new(width, height)
	gui.LightInfluence = 0
	gui.MaxDistance = 95
	gui.Parent = board
	return gui
end

local function equipment(id, part, accent, shell, grip, metal, neon)
	local vec = Vector3.new
	if id == "depot" then
		for _, x in { -2.7, 0, 2.7 } do
			local tank = part("Sample drum", vec(1.55, 1.7, 1.25), vec(x, 3.98, -2), grip, metal)
			tank.Shape = Enum.PartType.Cylinder
			tank.Orientation = vec(0, 0, 90)
			part("Cargo seal", vec(1.25, .18, .12), vec(x, 4.13, -1.32), accent)
		end
	elseif id == "tools" then
		for index = -1, 1 do
			local x = index * 2.45
			local handle = part("Sweeper handle", vec(.19, 1.62, .19), vec(x, 4.27, -2.33), shell)
			handle.Orientation = vec(0, 0, -30)
			local head = part("Sweeper head", vec(1.05, .32, .4), vec(x - .37, 3.63, -2.33), accent)
			head.Orientation = handle.Orientation
		end
	elseif id == "storage" then
		for _, x in { -2.25, 0, 2.25 } do
			part("Cargo cell", vec(1.78, 1.5, .72), vec(x, 4.04, -2.2), shell, metal)
			part("Cell latch", vec(.44, .22, .11), vec(x, 4.29, -1.8), accent)
		end
	elseif id == "rebirth" then
		local core = part("Rebirth core", vec(1.63, 1.63, 1.08), vec(0, 4.05, -2), accent, neon)
		core.Shape = Enum.PartType.Ball
		for _, side in { -1, 1 } do
			local brace = part("Core brace", vec(.32, 1.52, .45), vec(side * 1.5, 4.05, -2.16), shell, metal)
			brace.Orientation = vec(0, 0, side * 24)
		end
	elseif id == "drone" then
		part("Drone fuselage", vec(1.8, .88, 1.15), vec(0, 4.05, -2), shell, metal)
		part("Drone wing", vec(4.5, .25, .45), vec(0, 4.18, -2), shell, metal)
		for _, x in { -2.25, 2.25 } do
			part("Drone nacelle", vec(.72, .6, .88), vec(x, 4.08, -2), accent, metal)
		end
	elseif id == "outfits" then
		part("Suit display", vec(1.76, 1.22, .67), vec(0, 3.86, -2.1), shell)
		part("Helmet display", vec(.84, .63, .75), vec(0, 4.7, -2.1), shell).Shape = Enum.PartType.Ball
		part("Suit visor", vec(.63, .19, .16), vec(0, 4.72, -1.76), accent)
		for _, x in { -1.06, 1.06 } do
			part("Suit sleeve", vec(.31, 1.09, .56), vec(x, 3.92, -2.15), accent)
		end
	elseif id == "dispatch" then
		for index = -1, 1 do
			local height = 1.24 + index * .37
			part("Status meter", vec(.95, height, .18), vec(index * 1.42, 3.19 + height / 2, -2.5), accent)
		end
	end
end

function StationVisuals.build(parent, origin, id, spec, detail, localize)
	local vec, rgb = Vector3.new, Color3.fromRGB
	local shell, chassis, grip = rgb(237, 232, 220), rgb(53, 53, 53), rgb(81, 80, 77)
	local orange, ink, glass = rgb(237, 131, 48), rgb(33, 32, 31), rgb(73, 115, 139)
	local metal, plate, neon = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Neon
	local booth = Instance.new("Model")
	booth.Name = spec.title
	local accent = rgb(table.unpack(spec.color))
	local function part(name, size, offset, color, material, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Position = origin + offset
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CanQuery = solid == true
		p.CastShadow = solid == true
		p.Parent = booth
		return p
	end

	part("Low-profile deck", vec(13.4, .28, 19.8), vec(0, -.02, .05), grip, plate, true)
	part("Rear bulkhead", vec(13.15, 16, .42), vec(0, 8.12, -9.23), shell, metal, true)
	part("Bulkhead insert", vec(9.4, 3.2, .09), vec(0, 5.36, -8.97), chassis)
	equipment(id, function(name, size, offset, color, material)
		return part(name, size, offset + vec(0, 1.35, -6.3), color, material)
	end, accent, shell, grip, metal, neon)
	part("Rear roof cap", vec(13.4, .42, 3.4), vec(0, 16.27, -7.8), shell, metal)
	part("Entry canopy", vec(13.4, .42, 2.8), vec(0, 16.27, 8.15), shell, metal)
	part("Canopy trim", vec(13.4, .24, .13), vec(0, 16.0, 9.58), orange)
	part("Door header", vec(11.2, .8, .5), vec(0, 13.35, 9.34), shell, metal, true)
	part("Door header trim", vec(11.2, .22, .11), vec(0, 13.09, 9.65), orange)
	for _, side in { -1, 1 } do
		part("Pressure wall", vec(.42, 16, 18.2), vec(side * 6.37, 8.12, .08), shell, metal, true)
		part("Side baseboard", vec(.12, .8, 18.2), vec(side * 6.59, .52, .08), chassis)
		part("Roof rail", vec(1.65, .36, 18.95), vec(side * 5.9, 16.28, .06), shell, metal)
		part("Facade pier", vec(1.4, 16, .42), vec(side * 5.91, 8.12, 9.3), shell, metal, true)
		part("Facade baseboard", vec(1.4, .8, .11), vec(side * 5.91, .52, 9.53), chassis)
		part("Door jamb", vec(.28, 12.83, .5), vec(side * 5.36, 6.535, 9.38), orange, metal, true)
		part("Window casing", vec(.64, 3.9, .16), vec(side * 6.03, 7.25, 9.54), chassis)
		part("Window strip", vec(.42, 3.62, .07), vec(side * 6.03, 7.25, 9.65), glass)
		part("Approach light", vec(.16, .026, 5), vec(side * 4.35, .145, 6.9), accent, neon)
	end
	local deckMark = part("Interaction zone", vec(5.2, .025, 3.6), vec(0, .145, 3.21), chassis)
	local zone = display(deckMark, Enum.NormalId.Top, 416, 288)
	rect(zone, accent, .06, .09, .88, .055)
	rect(zone, accent, .06, .86, .88, .055)
	label(zone, spec.icon, accent, .27, .2, .46, .6).AutoLocalize = false

	local console = part(spec.title, vec(.3, .3, .3), vec(0, 1.8 - origin.Y, 0), shell)
	console.Transparency = 1
	part("Console cabinet", vec(5.6, 2.8, 1.15), vec(0, 1.52, -7.98), shell, metal, true)
	local fascia = part("Terminal face", vec(5.3, 1.38, .08), vec(0, 1.98, -7.36), chassis)
	local terminal = display(fascia, Enum.NormalId.Back, 442, 138)
	rect(terminal, accent, 0, 0, 1, .09)
	label(terminal, spec.icon, accent, .03, .25, .17, .55).AutoLocalize = false
	localize(label(terminal, detail, shell, .22, .25, .73, .52, Enum.Font.GothamMedium), detail)
	local lamp = part("Task light", vec(6.1, .08, .46), vec(0, 9.25, -8.18), shell, neon)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Range = 10
	light.Brightness = 1
	light.Angle = 105
	light.Parent = lamp

	local marquee = part("Marquee", vec(12.8, 2.1, .23), vec(0, 14.8, 9.53), shell)
	local sign = display(marquee, Enum.NormalId.Back, 896, 147)
	rect(sign, chassis, 0, 0, 1, 1)
	rect(sign, accent, 0, 0, .045, 1)
	rect(sign, orange, .048, 0, .14, 1)
	label(sign, spec.icon, ink, .062, .12, .11, .76).AutoLocalize = false
	local title = label(sign, spec.title, shell, .22, .13, .64, .74)
	title.TextXAlignment = Enum.TextXAlignment.Left
	localize(title, spec.title)
	label(sign, "▼", orange, .88, .17, .08, .66).AutoLocalize = false
	booth.Parent = parent
	return console
end

return StationVisuals
