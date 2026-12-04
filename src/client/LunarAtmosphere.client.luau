local Lighting = game:GetService("Lighting")

local outpost = workspace:WaitForChild("Lunar Outpost 07")
local legacyPlanet = outpost:WaitForChild("Blue planet", 5)
if not legacyPlanet then
	return
end

Lighting.ClockTime = 7.35
Lighting.GeographicLatitude = 12
Lighting.Brightness = 2.7
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.17
Lighting.Ambient = Color3.fromRGB(86, 83, 81)
Lighting.OutdoorAmbient = Color3.fromRGB(117, 116, 114)
Lighting.EnvironmentDiffuseScale = 0.25
Lighting.EnvironmentSpecularScale = 0.45

local sky = Lighting:FindFirstChildOfClass("Sky")
if sky then
	for _, face in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
		sky["Skybox" .. face] = "rbxasset://textures/blackBkg_square.png"
	end
	sky.StarCount = 0
	sky.SunAngularSize = 1
end

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "Lunar regolith grade"
grade.Contrast = 0.08
grade.Saturation = -0.19
grade.TintColor = Color3.fromRGB(253, 251, 250)
grade.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "Lunar highlights"
bloom.Intensity = 0.12
bloom.Size = 20
bloom.Threshold = 1.65
bloom.Parent = Lighting

local earth = Instance.new("Model")
earth.Name = "Local Earth"
local center = legacyPlanet.Position + Vector3.new(0, -13, 36)
local radius = legacyPlanet.Size.X * 0.43
local function scenery(parent, name, frame, size, color, material, rounded)
	local part = Instance.new("Part")
	part.Name = name
	if rounded then
		part.Size = Vector3.one
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = size
		mesh.Parent = part
	else
		part.Size = size
	end
	part.CFrame = frame
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = material
	part.Color = color
	part.Parent = parent
end

scenery(earth, "Ocean", CFrame.new(center), Vector3.one * radius * 2,
	Color3.fromRGB(48, 105, 171), Enum.Material.SmoothPlastic, true)
local function patch(name, longitude, latitude, width, height, rotation, color)
	local lon, lat = math.rad(longitude), math.rad(latitude)
	local outward = Vector3.new(math.sin(lon) * math.cos(lat), math.sin(lat), -math.cos(lon) * math.cos(lat))
	local position = center + outward * (radius - 0.15)
	local frame = CFrame.lookAt(position, center) * CFrame.Angles(0, 0, math.rad(rotation))
	scenery(earth, name, frame, Vector3.new(width, height, 3), color, Enum.Material.SmoothPlastic, true)
end

local green = Color3.fromRGB(95, 135, 90)
local dry = Color3.fromRGB(167, 145, 109)
local ice = Color3.fromRGB(213, 225, 236)
for _, shape in {
	{ -45, 46, 31, 20, 20, green }, { -38, 33, 21, 17, -24, green },
	{ -23, 20, 15, 8, 35, dry }, { -14, 3, 19, 13, -20, green },
	{ -9, -13, 14, 21, 23, green }, { -4, -27, 10, 15, 19, dry },
	{ -17, 65, 13, 17, -14, ice }, { 36, 40, 22, 15, -12, green },
	{ 43, 20, 22, 18, 10, dry }, { 48, 5, 17, 24, -15, green },
	{ 72, 41, 31, 22, 12, green }, { 83, 25, 23, 12, -28, dry },
} do
	patch("Land and ice", table.unpack(shape))
end

local cloud = Color3.fromRGB(188, 204, 224)
for _, strand in {
	{ -72, 20, 23, 5, 28 }, { -61, 28, 17, 4, 28 },
	{ -26, 37, 16, 5, -19 }, { -13, 37, 19, 4, 8 },
	{ -34, -24, 21, 5, 21 }, { -22, -20, 14, 4, 14 },
	{ 18, -35, 20, 5, -18 }, { 33, -34, 18, 4, 18 },
	{ 39, 55, 23, 6, 12 }, { 54, 57, 20, 4, 1 },
} do
	patch("Cloud", strand[1], strand[2], strand[3], strand[4], strand[5], cloud)
end

legacyPlanet.LocalTransparencyModifier = 1
earth.Parent = outpost

local stars = Instance.new("Folder")
stars.Name = "Local starfield"
local random = Random.new(748)
for _ = 1, 190 do
	local angle = random:NextNumber(0, 2 * math.pi)
	local y = random:NextNumber(0.025, 1)
	local rim = math.sqrt(1 - y * y)
	local direction = Vector3.new(math.cos(angle) * rim, y, math.sin(angle) * rim)
	local radiusScale = random:NextNumber()
	local size = Vector3.one * (1.8 + 3 * radiusScale ^ 3)
	local tint = Color3.fromRGB(128, 137, 157):Lerp(Color3.fromRGB(215, 207, 196), radiusScale)
	scenery(stars, "Star", CFrame.new(direction * 1700), size, tint, Enum.Material.Neon, false)
end
stars.Parent = outpost
