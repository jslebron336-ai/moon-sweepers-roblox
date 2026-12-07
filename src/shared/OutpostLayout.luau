local StationLayout = if script then require(script.Parent.StationLayout) else require("./StationLayout")

local Layout = {
	entryZ = -4,
	roomZ = -39,
	roomSpacing = 17,
	depotZ = -12,
	depotApproachZ = -8,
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

function Layout.depotWaypoint(x: number, z: number): (number, number)
	if z < Layout.depotApproachZ - 0.5 and not Layout.atAutomaticDepot(x, z) then
		local side = if x < 0 then -1 else 1
		if math.abs(x) >= 16 then return side * 17, Layout.depotApproachZ end
		local laneX = side * 5.5
		if math.abs(x) < 4.75 and z < Layout.depotZ then return laneX, z end
		return laneX, Layout.depotApproachZ
	end
	return 0, Layout.depotApproachZ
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
