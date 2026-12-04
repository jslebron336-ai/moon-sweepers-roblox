--!strict
local DroneConfig = {
	Price = 36,
	SweepInterval = 1.4,
	FreeTrialEnabled = true,
	FreeTrialSeconds = 180,
	FreeTrialToolLevel = 2,
	reach = 9,
	tiles = 1,
}

function DroneConfig.canDeployFree(seconds: number, toolLevel: number): boolean
	return DroneConfig.FreeTrialEnabled and seconds >= DroneConfig.FreeTrialSeconds
		and toolLevel >= DroneConfig.FreeTrialToolLevel
end

function DroneConfig.purchase(credits: number, deployed: boolean, format: ((string, ...any) -> string)?): (number, string?)
	if deployed then
		return credits, if format then format("DRONE ALREADY DEPLOYED") else "DRONE ALREADY DEPLOYED"
	end
	if credits < DroneConfig.Price then
		return credits, (format or string.format)("NEED %d MORE CR", DroneConfig.Price - credits)
	end
	return credits - DroneConfig.Price, nil
end

return DroneConfig
