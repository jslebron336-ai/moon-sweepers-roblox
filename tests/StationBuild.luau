local Rules = require("../src/shared/Rules")
local Stations = require("../src/shared/StationPresentation")
local Visuals = require("../src/server/StationVisuals")

local function value(...)
	return { ... }
end

local components = {
	__add = function(a, b)
		return setmetatable({ X = a.X + b.X, Y = a.Y + b.Y, Z = a.Z + b.Z }, getmetatable(a))
	end,
}
local function vec(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, components)
end

local function instance(class)
	return setmetatable({ ClassName = class, children = {} }, {
		__newindex = function(object, property, assigned)
			if property == "Parent" then
				table.insert(assigned.children, object)
			end
			rawset(object, property, assigned)
		end,
	})
end

local enum = setmetatable({}, {
	__index = function()
		return setmetatable({}, { __index = function(_, item) return item end })
	end,
})
local env = getfenv(Visuals.build)
env.Vector3, env.Vector2 = { new = vec }, { new = value }
env.Color3, env.UDim2 = { fromRGB = value }, { fromScale = value }
env.Instance, env.Enum = { new = instance }, enum

local function parts(model, name)
	local matches = {}
	for _, child in model.children do
		if child.ClassName == "Part" and child.Name == name then
			table.insert(matches, child)
		end
	end
	return matches
end

local function boundary(part, axis, side)
	return part.Position[axis] + side * part.Size[axis] / 2
end

local folder = instance("Folder")
local visited, floors = {}, {}
local mainStationX = { depot = -34, tools = -17, storage = 0, rebirth = 17, drone = 34 }
local doorAttributes = { depot = "GuideSellDoor", tools = "GuideUpgradeDoor", storage = "GuideBackpackDoor" }
local bayCount = 0
for id, spec in Stations.byId do
	bayCount += 1
	local x, z = table.unpack(Visuals.locations[id])
	local top = 0.3
	local detail = spec.detail or string.format("MAX TOOL REQUIRED  /  +%d%% BASE SALES", Rules.RebirthBonus * 100)
	local anchor, door = Visuals.build(folder, vec(x, top, z), id, spec, detail, function() end)
	local bay = anchor.Parent
	assert(bay.ClassName == "Model" and bay.Name == spec.title and not visited[bay], "missing/duplicate bay: " .. id)
	visited[bay] = true
	assert(anchor.Position.X == x and anchor.Position.Y == 1.8 and anchor.Position.Z == z and not anchor.CanCollide, id)
	assert(not mainStationX[id] or (x == mainStationX[id] and z == -19), id .. " moved main's guide target")

	local floor = assert(parts(bay, "Low-profile deck")[1], id)
	local header = assert(parts(bay, "Door header")[1], id)
	local rear = assert(parts(bay, "Rear bulkhead")[1], id)
	local cabinet = assert(parts(bay, "Console cabinet")[1], id)
	local pad = assert(parts(bay, "Interaction zone")[1], id)
	local jambs = parts(bay, "Door jamb")
	assert(#jambs == 2 and floor.CanCollide and rear.CanCollide and cabinet.CanCollide, id)
	table.sort(jambs, function(a, b) return a.Position.X < b.Position.X end)
	assert(boundary(jambs[2], "X", -1) - boundary(jambs[1], "X", 1) >= 12, id .. " doorway too narrow")
	assert(boundary(header, "Y", -1) - boundary(floor, "Y", 1) >= 12, id .. " doorway too low")
	assert(boundary(header, "Z", -1) - boundary(cabinet, "Z", 1) >= 16, id .. " clear interior too shallow")
	assert(boundary(cabinet, "Z", 1) < z and z < boundary(header, "Z", -1), id .. " prompt not inside bay")
	assert(boundary(floor, "Y", 1) - top <= .15 and pad.Position.Z < boundary(header, "Z", -1), id .. " threshold or pad")
	assert(#parts(bay, "Marquee") == 1 and #parts(bay, spec.title) == 1 and anchor.Transparency == 1, id .. " extra sign")
	local floorTop = boundary(floor, "Y", 1)
	assert(door.Name == "GuideDoor" and door.ClassName == "Attachment" and door.Parent == floor and #floor.children == 1, id)
	local doorPosition = floor.Position + door.Position
	assert(doorPosition.X == x and math.abs(doorPosition.Y - floorTop - 3) < .001, id .. " doorway anchor alignment")
	assert(doorPosition.Z > boundary(floor, "Z", 1) and doorPosition.Z < boundary(floor, "Z", 1) + 1, id .. " door anchor outside approach")
	assert(Visuals.guideDoorAttributes[id] == doorAttributes[id], id .. " guide attribute mismatch")
	assert(boundary(rear, "Y", 1) - floorTop <= 2, id .. " rear wall blocks sightlines")
	local walls = parts(bay, "Pressure wall")
	assert(#walls == 2, id .. " missing side boundaries")
	for _, wall in walls do
		assert(wall.CanCollide and boundary(wall, "Y", 1) - floorTop < 1.6, id .. " side wall blocks sightlines")
	end
	for _, name in { "Entry canopy", "Door header", "Door jamb", "Marquee" } do
		local panels = parts(bay, name)
		assert(#panels > 0, id .. " missing " .. name)
		for _, panel in panels do
			assert(not panel.CanCollide and not panel.CanQuery, id .. " entrance frame obstructs camera")
		end
	end
	table.insert(floors, floor)
end
assert(bayCount == 7 and #folder.children == 7)
for _, model in folder.children do
	assert(visited[model], "orphan station slab: " .. model.Name)
end
for index, a in floors do
	for other = index + 1, #floors do
		local b = floors[other]
		local gapX = math.abs(a.Position.X - b.Position.X) - (a.Size.X + b.Size.X) / 2
		local gapZ = math.abs(a.Position.Z - b.Position.Z) - (a.Size.Z + b.Size.Z) / 2
		assert(math.max(gapX, gapZ) >= 3, "station approach blocked")
	end
end
print("Moon Sweepers seven walk-in bays: all assertions passed")
print("Moon Sweepers station door anchors and sightlines: all assertions passed")
return true
