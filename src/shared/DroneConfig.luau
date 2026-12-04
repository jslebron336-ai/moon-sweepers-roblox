--!strict
local DroneConfig = {
	Price = 36,
	SweepInterval = 1.4,
	reach = 9,
	tiles = 1,
}

function DroneConfig.purchase(credits: number, deployed: boolean): (number, string?)
	if deployed then
		return credits, "DRONE ALREADY DEPLOYED"
	end
	if credits < DroneConfig.Price then
		return credits, ("NEED %d MORE CR"):format(DroneConfig.Price - credits)
	end
	return credits - DroneConfig.Price, nil
end

return DroneConfig
