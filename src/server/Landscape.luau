local Lighting = game:GetService("Lighting")
local terrain = workspace.Terrain

local Landscape = {}
local rgb = Color3.fromRGB
local vec = Vector3.new
local resolution = 4
local rockMaterial = Enum.Material.Basalt
local soilMaterial = Enum.Material.Ground
local slateMaterial = Enum.Material.Slate

function Landscape.light()
	Lighting.ClockTime = 7.1
	Lighting.GeographicLatitude = 0
	Lighting.Brightness = 2.6
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.24
	Lighting.Ambient = rgb(83, 81, 86)
	Lighting.OutdoorAmbient = rgb(101, 103, 115)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.55

	local sky = Instance.new("Sky")
	for _, face in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
		sky["Skybox" .. face] = ""
	end
	sky.StarCount = 3000
	sky.SunAngularSize = 2
	sky.MoonAngularSize = 0
	sky.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.11
	atmosphere.Offset = 0.15
	atmosphere.Color = rgb(111, 116, 132)
	atmosphere.Decay = rgb(60, 64, 79)
	atmosphere.Glare = 0.06
	atmosphere.Haze = 0.08
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.13
	bloom.Size = 24
	bloom.Threshold = 1.4
	bloom.Parent = Lighting

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast = 0.08
	grade.Saturation = -0.13
	grade.TintColor = rgb(247, 248, 255)
	grade.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.035
	rays.Spread = 0.65
	rays.Parent = Lighting
end

local function scenicBall(parent, name, size, frame, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = size
	p.CFrame = frame
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = parent
	return p
end

function Landscape.earth(parent)
	local center, radius = vec(26, 145, 665), 61
	local model = Instance.new("Model")
	model.Name = "Earth"
	model.Parent = parent
	scenicBall(model, "Ocean", vec(1, 1, 1) * (2 * radius), CFrame.new(center),
		rgb(59, 112, 171), Enum.Material.SmoothPlastic)

	local rng = Random.new(792)
	local function patch(name, longitude, latitude, width, height, color)
		local lon, lat = math.rad(longitude), math.rad(latitude)
		local outward = vec(math.sin(lon) * math.cos(lat), math.sin(lat), -math.cos(lon) * math.cos(lat))
		local position = center + outward * (radius - 1.8)
		local frame = CFrame.lookAt(position, position - outward) * CFrame.Angles(0, 0, rng:NextNumber(-0.45, 0.45))
		scenicBall(model, name, vec(width, height, 4.5), frame, color, Enum.Material.SmoothPlastic)
	end

	for _, land in {
		{ -45, 36, 48, 36 }, { -55, 22, 33, 22 }, { -30, 10, 17, 12 },
		{ -18, -12, 27, 36 }, { -10, -28, 15, 28 }, { -12, 64, 19, 21 },
		{ 36, 38, 34, 21 }, { 50, 1, 33, 38 }, { 63, -15, 19, 29 },
		{ 70, 37, 52, 31 }, { 103, 23, 28, 22 }, { 118, -26, 27, 18 },
	} do
		patch("Land", land[1], land[2], land[3], land[4], rgb(99, 124, 87):Lerp(rgb(163, 146, 107), rng:NextNumber()))
	end
	for _, band in { { -62, -31 }, { 5, 18 }, { 65, -43 }, { 40, 51 }, { -32, 64 } } do
		for i = 0, 4 do
			patch("Cloud", band[1] + i * 6, band[2] + math.sin(i) * 4,
				rng:NextNumber(13, 24), rng:NextNumber(4, 9), rgb(206, 218, 228))
		end
	end
end

function Landscape.ground(parent, zone, tileSize)
	terrain:SetMaterialColor(rockMaterial, rgb(79, 77, 78))
	terrain:SetMaterialColor(slateMaterial, rgb(106, 104, 104))
	terrain:SetMaterialColor(soilMaterial, rgb(134, 129, 124))

	local definition = zone.definition
	local centerX = definition.centerX
	local flatX = definition.columns * tileSize / 2 + 5
	local flatMinZ = zone.minZ
	local flatMaxZ = definition.firstRowZ + (definition.rows - 0.5) * tileSize + 6
	local skirt = 20
	local rng = Random.new(583 + centerX)
	local craters = {}
	for i = 1, 7 do
		local side = i % 2 == 0 and -1 or 1
		table.insert(craters, {
			x = centerX + side * (flatX + rng:NextNumber(8, 18)),
			z = rng:NextNumber(zone.minZ + 10, zone.maxZ - 4),
			radius = rng:NextNumber(8, 17),
		})
	end

	local function surface(x, z)
		local distance = math.max(math.abs(x - centerX) - flatX, flatMinZ - z, z - flatMaxZ)
		local blend = math.clamp(distance / 9, 0, 1)
		local height = math.noise(x / 29, z / 29, 0.61) * 12 + math.noise(x / 10, z / 10, 1.28) * 3
		for _, crater in craters do
			local dx, dz = x - crater.x, z - crater.z
			local t = math.sqrt(dx * dx + dz * dz) / crater.radius
			if t < 1.35 then
				height += 2.4 * math.exp(-((t - 0.92) / 0.20) ^ 2) - 6.5 * math.max(0, 1 - t * t) ^ 2
			end
		end
		local edge = math.min(x - zone.minX, zone.maxX - x, z - zone.minZ, zone.maxZ - z)
		local deckClearance = 0
		if definition.requiredTool == 1 then
			local deckInset = math.min(49 - math.abs(x - centerX), z + 39, -z)
			deckClearance = math.clamp(deckInset / resolution, 0, 1) * 0.85
		end
		return blend * height - 0.8 * math.clamp(-edge / skirt, 0, 1) - deckClearance
	end

	local region = Region3.new(
		vec(zone.minX - skirt, -16, zone.minZ - skirt),
		vec(zone.maxX + skirt, 12, zone.maxZ + skirt)
	):ExpandToGrid(resolution)
	local origin = region.CFrame.Position - region.Size / 2
	local count = region.Size / resolution
	local materials, occupancy = {}, {}
	for i = 1, count.X do
		materials[i], occupancy[i] = {}, {}
		for j = 1, count.Y do
			materials[i][j], occupancy[i][j] = {}, {}
		end
		for k = 1, count.Z do
			local x, z = origin.X + (i - 0.5) * resolution, origin.Z + (k - 0.5) * resolution
			local height = surface(x, z) - resolution / 2
			local shade = math.noise(x / 19, z / 19, 2.21)
			local inField = math.abs(x - centerX) <= flatX and z >= flatMinZ and z <= flatMaxZ
			local material = inField and soilMaterial
				or (shade < -0.26 and rockMaterial or (shade > 0.21 and slateMaterial or soilMaterial))
			for j = 1, count.Y do
				local fill = math.clamp((height - origin.Y) / resolution - (j - 1), 0, 1)
				materials[i][j][k] = fill > 0 and material or Enum.Material.Air
				occupancy[i][j][k] = fill
			end
		end
	end
	terrain:WriteVoxels(region, resolution, materials, occupancy)

	for i = 1, 34 do
		local side = i % 2 == 0 and -1 or 1
		local x = centerX + side * (flatX + rng:NextNumber(4, 24))
		local z = rng:NextNumber(zone.minZ, zone.maxZ)
		local size = vec(rng:NextNumber(1, 7), rng:NextNumber(0.8, 4), rng:NextNumber(1, 8))
		local frame = CFrame.new(x, surface(x, z) - resolution / 2 + size.Y * 0.15, z)
			* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, math.pi), rng:NextNumber(-0.4, 0.4))
		scenicBall(parent, "Basalt", size, frame, rgb(87, 84, 82):Lerp(rgb(131, 126, 119), rng:NextNumber()), rockMaterial)
	end
end

return Landscape
