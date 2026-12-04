local Lighting = game:GetService("Lighting")

local outpost = workspace:WaitForChild("Lunar Outpost 07")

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
