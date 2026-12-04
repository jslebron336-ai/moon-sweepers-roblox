local Lighting = game:GetService("Lighting")

local LunarSky = {}
local rgb = Color3.fromRGB
local vec = Vector3.new

function LunarSky.configureLighting()
	local sky = Instance.new("Sky")
	sky.Name = "Lunar sky"
	for _, face in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
		sky["Skybox" .. face] = "rbxasset://textures/blackBkg_square.png"
	end
	sky.StarCount = 0
	sky.SunAngularSize = 0
	sky.MoonAngularSize = 0

	local function removeCompetingSky(child)
		if child ~= sky and (child:IsA("Sky") or child:IsA("Atmosphere")) then
			child:Destroy()
		end
	end
	Lighting.ChildAdded:Connect(removeCompetingSky)
	for _, child in Lighting:GetChildren() do
		removeCompetingSky(child)
	end
	sky.Parent = Lighting
end

local function rectangle(parent, x, y, width, height, color)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = color
	frame.Parent = parent
end

local continents = {
	{ {-93, 63}, {-70, 61}, {-55, 48}, {-68, 43}, {-79, 30}, {-82, 24}, {-90, 28}, {-96, 20}, {-108, 28} },
	{ {-77, 11}, {-61, 7}, {-50, 1}, {-35, -6}, {-40, -19}, {-54, -31}, {-65, -51}, {-72, -48}, {-75, -29}, {-83, -13} },
	{ {-73, 80}, {-22, 82}, {-20, 69}, {-43, 60}, {-55, 65} },
	{ {-16, 35}, {5, 36}, {22, 32}, {34, 30}, {43, 12}, {51, 10}, {41, -9}, {33, -23}, {22, -35}, {14, -32}, {8, -15},
		{9, 4}, {-5, 5}, {-17, 13} },
	{ {-11, 37}, {-10, 46}, {5, 51}, {12, 58}, {19, 71}, {47, 70}, {95, 73}, {103, 34}, {66, 35}, {54, 26},
		{35, 35}, {24, 42}, {12, 44}, {7, 39} },
}

local function onLand(lon, lat)
	for _, polygon in continents do
		local inside = false
		local previous = polygon[#polygon]
		for _, point in polygon do
			if (point[2] > lat) ~= (previous[2] > lat)
				and lon < (previous[1] - point[1]) * (lat - point[2]) / (previous[2] - point[2]) + point[1] then
				inside = not inside
			end
			previous = point
		end
		if inside then
			return true
		end
	end
	return false
end

local dayDirection = vec(-0.77, 0.38, 0.49).Unit
local function earthColor(x, y)
	local r2 = x * x + y * y
	if r2 > 1 then
		return nil
	end

	local z = math.sqrt(1 - r2)
	local day = math.clamp(vec(x, y, z):Dot(dayDirection) * 2.5, 0, 1)
	local lon = math.deg(math.atan2(x, z)) - 19 + math.noise(x * 25, y * 25, z * 25) * 7
	local lat = math.deg(math.asin(y)) + 8 + math.noise(y * 18, z * 18, x * 18) * 7
	local variation = math.clamp(0.5 + math.noise(8 * x, 8 * y, 8 * z), 0, 1)
	local color = rgb(17, 53, 110):Lerp(rgb(47, 109, 158), variation)
	if onLand(lon, lat) then
		local desert = math.clamp(1 - math.abs(lat - 26) / 18, 0, 1)
		color = rgb(63, 95, 67):Lerp(rgb(168, 142, 89), desert * 0.75 + variation * 0.25)
	end
	if math.abs(lat) > 72 then
		color = color:Lerp(rgb(213, 229, 237), math.clamp((math.abs(lat) - 72) / 13, 0, 1))
	end
	local bend = math.noise(x * 4, y * 4, z * 4)
	local cloud = math.noise(x * 7 + bend, y * 15 + bend * 3, z * 8)
		+ 0.35 * math.noise(x * 24, y * 24, z * 24)
	color = color:Lerp(rgb(238, 245, 245), math.clamp((cloud - 0.02) * 2.7, 0, 0.8))
	color = rgb(5, 9, 18):Lerp(color, day)
	return color:Lerp(rgb(96, 168, 239), (1 - z) ^ 9 * (0.12 + day * 0.70))
end

local function backdropPart(name, parent)
	local anchor = Instance.new("Part")
	anchor.Name = name
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Parent = parent
	return anchor
end

local function buildEarth(parent)
	local anchor = backdropPart("Earth", parent)
	anchor.Size = vec(88, 88, 1)
	anchor.CFrame = CFrame.lookAt(vec(32, 158, 850), vec(0, 4, -10))
	anchor.Transparency = 1
	local globe = Instance.new("SurfaceGui")
	globe.Face = Enum.NormalId.Front
	globe.LightInfluence = 0
	globe.MaxDistance = 3000
	globe.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize

	local globeSize = 96
	globe.CanvasSize = Vector2.new(globeSize, globeSize)
	for row = 0, globeSize - 1 do
		local y = 1 - (row + 0.5) / globeSize * 2
		local run, previous = 0, nil
		for column = 0, globeSize do
			local color = column < globeSize and earthColor((column + 0.5) / globeSize * 2 - 1, y) or nil
			if color then
				color = rgb(math.round(color.R * 31) * 8, math.round(color.G * 31) * 8, math.round(color.B * 31) * 8)
			end
			if color ~= previous then
				if previous then
					rectangle(globe, run, row, column - run, 1, previous)
				end
				run, previous = column, color
			end
		end
	end
	globe.Parent = anchor
end

function LunarSky.buildBackdrop(parent)
	local backdrop = Instance.new("Model")
	backdrop.Name = "Lunar backdrop"
	backdrop.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	buildEarth(backdrop)

	local rng = Random.new(40721)
	for _ = 1, 240 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local y = rng:NextNumber(0, 1)
		local horizon = math.sqrt(1 - y * y)
		local bright = rng:NextNumber() ^ 3
		local star = backdropPart("Star", backdrop)
		star.Shape = Enum.PartType.Ball
		star.Size = Vector3.one * (1.5 + 3.5 * bright)
		star.Position = vec(math.sin(angle) * horizon, y, math.cos(angle) * horizon) * 1650
		star.Material = Enum.Material.Neon
		star.Color = rgb(72, 78, 93):Lerp(rgb(218, 226, 243), bright)
	end
	backdrop.Parent = parent
end

return LunarSky
