local StationLayout = if script then require(script.Parent.StationLayout) else require("./StationLayout")

local Layout = {
	entryZ = -4,
	roomZ = -39,
	roomSpacing = 17,
	depotZ = -12,
	spawnZ = -7,
	fleetX = 55,
	fleetZ = 0,
	factoryX = 0,
	factoryZ = -51,
	minZ = -100,
	rearZ = -47,
}

function Layout.atAutomaticDepot(x: number, z: number): boolean
	return math.abs(x) <= 3.25 and z > Layout.depotZ and z < Layout.entryZ
end

function Layout.airlockWaypoint(x: number, z: number, gateX: number, gateZ: number): (number, number)
	local roomFront = Layout.roomZ + StationLayout.halfDepth
	local aisleZ = roomFront + 1.5
	local roomX = math.round(x / Layout.roomSpacing) * Layout.roomSpacing
	if z >= Layout.roomZ - StationLayout.halfDepth and z < aisleZ
		and math.abs(roomX) <= Layout.roomSpacing * 4 and math.abs(x - roomX) < StationLayout.halfWidth then
		if roomX == gateX and z < roomFront - 1 then return gateX, gateZ end
		if roomX ~= gateX then
			if math.abs(x - roomX) > 2.5 then return roomX, z end
			return roomX, aisleZ
		end
	end
	if math.abs(x - gateX) > 2.5 then return gateX, aisleZ end
	return gateX, gateZ
end

return Layout
