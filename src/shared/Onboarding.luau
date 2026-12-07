--!strict
local Onboarding = {}
Onboarding.BuiltSweeper = 1
Onboarding.DeployedDrone = 2
Onboarding.ReachedGlacier = 4
Onboarding.CleanedTile = 512
Onboarding.SoldDust = 1024

function Onboarding.step(toolLevel: number, rebirths: number, credits: number, dust: number, firstUpgradeCost: number,
	packLevel: number?, builtSweeper: boolean?, droneDeployed: boolean?, reachedGlacier: boolean?, cleanedTile: boolean?, soldDust: boolean?): string
	if rebirths > 0 then
		return "Done"
	elseif toolLevel > 1 then
		if (packLevel or 1) < 2 then
			return "Backpack"
		elseif cleanedTile == false and not builtSweeper and not droneDeployed and not reachedGlacier then
			return "Tile"
		elseif not builtSweeper then
			return "Build"
		elseif not droneDeployed then
			return "Drone"
		end
		return if reachedGlacier then "Done" else "Glacier"
	elseif soldDust ~= false and credits >= firstUpgradeCost then
		return "Upgrade"
	elseif dust > 0 then
		return "Sell"
	end
	return "Sweep"
end

function Onboarding.objective(step: unknown, equipped: boolean, full: boolean): (number?, string?)
	if step == "Sweep" then
		return 1, if equipped then "Hold to collect moon dust" else "Equip your sweeper"
	elseif step == "Sell" then
		return 2, if full then "Walk to 01 Depot to sell" else "Fill your pack, then go to 01 Depot"
	elseif step == "Upgrade" then
		return 3, "Upgrade at 02 Tools"
	elseif step == "Backpack" then
		return 4, "Claim your free upgrade at 03 Backpack"
	elseif step == "Tile" then
		return 5, "Clean a whole tile: +%d CR · %d%%"
	elseif step == "Build" then
		return 6, "Equip your hammer and build an Auto-Sweeper"
	elseif step == "Drone" then
		return 7, "Deploy a drone at 05 Drones"
	elseif step == "Glacier" then
		return 8, "Get a Level 3 sweeper and enter Glacier Rift"
	elseif step == "Archive" then
		return 9, "Spend Shards at 07 Archive"
	elseif step == "Rebirth" then
		return 10, "Rebirth available at 04"
	end
	return nil, nil
end

function Onboarding.waypointStep(step: string?, full: boolean?, shopTarget: string?, hasReturnAirlock: boolean?, ignoreShop: boolean?): string?
	if ignoreShop then shopTarget = nil end
	if hasReturnAirlock and (shopTarget or full or step == "Backpack" or step == "Tile" or step == "Archive" or step == "Rebirth") then
		return "Return"
	end
	return if full then "Sell" else shopTarget or step
end

type GuideTile = { remaining: number, original: number, position: Vector3 }

function Onboarding.dirtyTile(tiles: {GuideTile}, origin: Vector3): GuideTile?
	local closest, distance = nil, math.huge
	for _, tile in tiles do
		if tile.remaining > 0 then
			local dx, dz = tile.position.X - origin.X, tile.position.Z - origin.Z
			local gap = dx * dx + dz * dz
			if gap < distance then
				closest, distance = tile, gap
			end
		end
	end
	return closest
end

return Onboarding
