local Lighting = game:GetService("Lighting")

local outpost = workspace:WaitForChild("Lunar Outpost 07")

Lighting.ClockTime = 7.35
Lighting.GeographicLatitude = 12
Lighting.Brightness = 2.7
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.17
Lighting.Ambient = Color3.fromRGB(86, 83, 81)
Lighting.OutdoorAmbient = Color3.fromRGB(117, 116, 114)
Lighting.EnvironmentDiffuseScale = 0.25
Lighting.EnvironmentSpecularScale = 0.45

for _, effect in Lighting:GetChildren() do
	if effect:IsA("Atmosphere") then
		effect:Destroy()
	end
end

local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
for _, face in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
	sky["Skybox" .. face] = "rbxasset://textures/blackBkg_square.png"
end
sky.StarCount = 0
sky.SunAngularSize = 1
sky.MoonAngularSize = 0
sky.Parent = Lighting

local grade = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
grade.Name = "Lunar regolith grade"
grade.Contrast = 0.08
grade.Saturation = -0.19
grade.TintColor = Color3.fromRGB(253, 251, 250)
grade.Parent = Lighting

local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
bloom.Name = "Lunar highlights"
bloom.Intensity = 0.12
bloom.Size = 20
bloom.Threshold = 1.65
bloom.Parent = Lighting

local stars = Instance.new("Folder")
stars.Name = "Local starfield"
local random = Random.new(748)
for _ = 1, 190 do
	local angle = random:NextNumber(0, 2 * math.pi)
	local y = random:NextNumber(0.025, 1)
	local rim = math.sqrt(1 - y * y)
	local direction = Vector3.new(math.cos(angle) * rim, y, math.sin(angle) * rim)
	local radiusScale = random:NextNumber()
	local star = Instance.new("Part")
	star.Name = "Star"
	star.Position = direction * 1700
	star.Size = Vector3.one * (1.8 + 3 * radiusScale ^ 3)
	star.Color = Color3.fromRGB(128, 137, 157):Lerp(Color3.fromRGB(215, 207, 196), radiusScale)
	star.Anchored = true
	star.CanCollide = false
	star.CanTouch = false
	star.CanQuery = false
	star.CastShadow = false
	star.Material = Enum.Material.Neon
	star.Parent = stars
end
stars.Parent = outpost
