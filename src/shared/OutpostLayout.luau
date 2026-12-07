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
	local laneX = if x < 0 then -5.5 else 5.5
	local crossAisleZ = -25.5
	local tolerance = 0.25
	local distanceFromLane = math.abs(x - laneX)
	if z >= Layout.entryZ then
		if math.abs(x) > 4 then return 0, z end
		return 0, Layout.depotApproachZ
	end
	if Layout.atAutomaticDepot(x, z) then
		return 0, Layout.depotApproachZ
	end
	if math.abs(x) < 7 and z >= Layout.depotApproachZ - tolerance then return 0, z end

	local roomSlot = math.round(x / Layout.roomSpacing)
	local roomX = roomSlot * Layout.roomSpacing
	local roomOffset = math.abs(x - roomX)
	if roomOffset <= StationLayout.halfWidth then
		local rearDoorZ = Layout.roomZ + StationLayout.halfDepth + 0.75
		local frontDoorZ = Layout.depotZ - StationLayout.halfDepth - 0.75
		local rearWing = roomSlot ~= 0 and roomSlot ~= -3 and math.abs(roomSlot) <= 4
		local frontWing = roomSlot == -2 or roomSlot == -1 or roomSlot == 2
		if (rearWing and z >= Layout.roomZ - StationLayout.halfDepth and z < rearDoorZ)
			or (frontWing and z > frontDoorZ and z <= Layout.depotZ + StationLayout.halfDepth) then
			if roomOffset > tolerance then return roomX, z end
			return x, crossAisleZ
		end
	end

	if distanceFromLane <= tolerance then return x, Layout.depotApproachZ end
	local lateralDistance = math.abs(x)
	if lateralDistance <= 6.5
		or (lateralDistance <= 11 and z <= -29)
		or (lateralDistance <= 15.25 and z >= -20.1) then
		return laneX, z
	end
	if math.abs(z - crossAisleZ) > tolerance then return x, crossAisleZ end
	return laneX, z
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
