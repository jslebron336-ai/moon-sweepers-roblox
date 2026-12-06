local Fleet = {}

Fleet.Balance = {
	contribution = 50,
	hold = 1,
	promptRange = 9,
	tick = 0.1,
	inputTimeout = 0.45,
	turnSpeed = 110,
	reverseFactor = 0.5,
	unloadRadius = 7,
	cameraDistance = 11,
	vehicles = {
		{ id = "Pathfinder", name = "Pathfinder Push Sweeper", price = 400, hopper = 160, width = 28, depth = 10, speed = 19 },
		{ id = "Mare", name = "Mare Sweeper Rover", price = 950, hopper = 360, width = 40, depth = 14, speed = 27 },
	},
}

function Fleet.contribution(credits, funded, price)
	return math.max(0, math.min(credits, price - funded, Fleet.Balance.contribution))
end

function Fleet.containsTile(width, depth, side, forward)
	return math.abs(side) <= width / 2 and math.abs(forward) <= depth / 2
end

function Fleet.status(funded, price, driver)
	return if funded < price then "Funding" elseif driver then "Driving" else "Parked"
end

function Fleet.inputs(throttle, steer)
	if (throttle ~= -1 and throttle ~= 0 and throttle ~= 1) or (steer ~= -1 and steer ~= 0 and steer ~= 1) then
		return nil
	end
	return throttle, steer
end

return Fleet
