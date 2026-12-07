local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local rules = require(shared.Rules)
local grid = require(shared.TileGrid)
local trail = require(shared.RegolithTrail)
local map = require(shared.MoonMapData)
local progress = shared:WaitForChild("ZoneProgress")

local chunkSize, renderDistance, pixelsPerStud = 8, 64, 6
local size = rules.TileSize
local dustColor = Color3.fromRGB(79, 72, 82)
local trailColor = Color3.fromRGB(252, 249, 247)
local visible = {}
local visuals = Instance.new("Folder")
visuals.Name = "Local regolith"
visuals.Parent = workspace

local function makeChunk(zone, c, r, accent)
	local right, bottom = math.min(c + chunkSize - 1, zone.columns), math.min(r + chunkSize - 1, zone.rows)
	local firstX, firstZ = map.cellPosition(zone, size, (r - 1) * zone.columns + c)
	local lastX, lastZ = map.cellPosition(zone, size, (bottom - 1) * zone.columns + right)
	local surface = Instance.new("Part")
	surface.Name = "Regolith"
	surface.Size = Vector3.new((right - c + 1) * size, 0.02, (bottom - r + 1) * size)
	surface.Position = Vector3.new((firstX + lastX) / 2, rules.PlayableGroundY + 0.05, (firstZ + lastZ) / 2)
	surface.Anchored, surface.Transparency, surface.CastShadow = true, 1, false
	surface.CanCollide, surface.CanTouch, surface.CanQuery = false, false, false
	local canvas = Instance.new("SurfaceGui")
	canvas.Face = Enum.NormalId.Top
	canvas.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	canvas.PixelsPerStud, canvas.LightInfluence = pixelsPerStud, 1
	canvas.Parent = surface
	local cells = {}
	for row = r, bottom do
		for column = c, right do
			local id = (row - 1) * zone.columns + column
			local x, z = map.cellPosition(zone, size, id)
			local u, v = trail.topOffset(x - surface.Position.X, z - surface.Position.Z, pixelsPerStud)
			local dust = Instance.new("Frame")
			dust.BorderSizePixel, dust.ZIndex = 0, 1
			dust.AnchorPoint, dust.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, u, 0.5, v)
			dust.Size = UDim2.fromOffset(size * pixelsPerStud, size * pixelsPerStud)
			local variation = (id * 37 % 101) / 1000
			dust.BackgroundColor3 = dustColor:Lerp(accent, 0.2 + variation)
			dust.Parent = canvas
			local stamp = Instance.new("ImageLabel")
			stamp.AnchorPoint, stamp.Position = dust.AnchorPoint, dust.Position
			stamp.ZIndex, stamp.BackgroundTransparency = 2, 1
			stamp.Image, stamp.ImageColor3 = "rbxasset://textures/glow.png", trailColor:Lerp(accent, 0.09)
			stamp.Parent = canvas
			cells[id] = { dust = dust, stamp = stamp, variation = variation }
		end
	end
	surface.Parent = visuals
	return { surface = surface, cells = cells }
end

local function paint(chunk, encoded)
	if chunk.encoded == encoded then return end
	chunk.encoded = encoded
	for id, cell in chunk.cells do
		local state = string.byte(encoded, id)
		if cell.state == state then continue end
		cell.state = state
		local remaining = if state == 50 then 0 elseif state == 49 then 2 else 4
		cell.dust.BackgroundTransparency = trail.dustTransparency(remaining, 4)
		cell.stamp.Visible = remaining < 4
		if remaining < 4 then
			local width, depth, transparency = trail.style(remaining, 4, size, cell.variation)
			cell.stamp.Size = UDim2.fromOffset(depth * pixelsPerStud, width * pixelsPerStud)
			cell.stamp.ImageTransparency = transparency
		end
	end
end

local function firstChunk(i)
	return math.floor((i - 1) / chunkSize) * chunkSize + 1
end

while visuals.Parent do
	local camera = workspace.CurrentCamera
	if camera then
		local position = camera.CFrame.Position
		local needed = {}
		for index, zone in rules.Zones do
			local value = progress:FindFirstChild(tostring(index))
			local encoded = value and value:GetAttribute("MapCells")
			if not encoded then continue end
			local l, r, t, b = grid.window(zone, size, position.X, position.Z, renderDistance)
			if l > r or t > b then continue end
			local accent = Color3.fromRGB(table.unpack(zone.accent))
			for row = firstChunk(t), firstChunk(b), chunkSize do
				for column = firstChunk(l), firstChunk(r), chunkSize do
					local id = rules.buildKey(index, column, row)
					needed[id] = true
					if not visible[id] then visible[id] = makeChunk(zone, column, row, accent) end
					paint(visible[id], encoded)
				end
			end
		end
		for id, chunk in visible do
			if not needed[id] then
				chunk.surface:Destroy()
				visible[id] = nil
			end
		end
	end
	task.wait(0.25)
end
