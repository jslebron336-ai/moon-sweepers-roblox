--!strict
local Navigation = {}

function Navigation.bearing(x: number, z: number): number
	return math.deg(math.atan2(x, -z))
end

function Navigation.turn(heading: number, bearing: number): number
	return (bearing - heading + 180) % 360 - 180
end

return Navigation
