--!strict
local Factory = if script then require(script.Parent.Factory) else require("./Factory")
local Rules = {}

Rules.TileSize = 8
Rules.SweepInterval = 0.3
Rules.RebirthBonus = 0.5
Rules.DepotAutoSellRadius = 8
Rules.PlayableGroundY = 2
Rules.DustKgPerUnit = 0.1
Rules.MetresPerStud = 0.28
Rules.EarlyLoop = table.freeze({ tileSnapPercent = 95, tileBonus = 4, freePackLevel = 2 })

function Rules.finishTile(remaining: number, original: number): number
	return if (original - remaining) * 100 >= original * Rules.EarlyLoop.tileSnapPercent then 0 else remaining
end

function Rules.tilePercent(remaining: number, original: number): number
	return math.floor((original - remaining) * 100 / original)
end

function Rules.freePackUpgrade(toolLevel: number, packLevel: number, rebirths: number, skipped: boolean?): boolean
	return not skipped and rebirths == 0 and toolLevel > 1 and packLevel + 1 == Rules.EarlyLoop.freePackLevel
end

function Rules.zoneCompletionReward(zone: { dustValue: number }): number
	return 10 * zone.dustValue
end

Rules.Tools = {
	{ name = "Toothbrush", cost = 0, tiles = 1, reach = 9 },
	{ name = "Dust Broom", cost = 40, tiles = 3, reach = 13, pattern = "Fan", spread = 0.5 },
	{ name = "Lunar Vacuum", cost = 180, tiles = 7, reach = 19, pattern = "Pull" },
	{ name = "Magnet Rake", cost = 650, tiles = 10, reach = 23 },
	{ name = "Plasma Broom", cost = 1250, tiles = 13, reach = 27 },
	{ name = "Sweeper Cart", cost = 2100, tiles = 17, reach = 31, pattern = "Strip", spread = 9, speedBonus = 6 },
	{ name = "Ion Sweeper", cost = 3200, tiles = 22, reach = 36 },
}

Rules.Packs = {
	{ capacity = 22, cost = 0 },
	{ capacity = 40, cost = 60 },
	{ capacity = 90, cost = 180 },
	{ capacity = 145, cost = 520 },
	{ capacity = 220, cost = 980 },
	{ capacity = 310, cost = 1650 },
	{ capacity = 420, cost = 2650 },
}

Rules.Zones = {
	{
		name = "Outpost Field", dustName = "Lunar dust", requiredTool = 1, dustValue = 2,
		centerX = 0, firstRowZ = 6, columns = 19, rows = 78, gateX = 0,
		accent = { 173, 158, 143 }, material = "Sand",
	},
	{
		name = "Glacier Rift", dustName = "Frost dust", requiredTool = 3, dustValue = 3,
		centerX = -245, firstRowZ = 14, columns = 13, rows = 96, gateX = -68,
		accent = { 103, 203, 255 }, material = "Ice",
	},
	{
		name = "Ember Basin", dustName = "Ember dust", requiredTool = 5, dustValue = 5,
		centerX = 245, firstRowZ = 14, columns = 15, rows = 90, gateX = 68,
		accent = { 255, 139, 90 }, material = "Sandstone",
	},
}

function Rules.canEnterZone(toolLevel: number, zone: { requiredTool: number }): boolean
	return toolLevel >= zone.requiredTool
end

Rules.Buildables = {
	Sweeper = { name = "Auto-Sweeper", price = 24, capacity = 8, reach = 20 },
	Catcher = { name = "Capsule Catcher", price = 14, capacity = 32, reach = 0 },
}
Rules.BuildOrder = { "Sweeper", "Catcher" }
Rules.BuildLimit = 12
Rules.BuildReach = 24
Rules.CapsuleReach = 48

export type Build = { kind: string, zone: number, column: number, row: number, rotation: number }

local function integerIn(value: unknown, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max and value % 1 == 0
end

function Rules.buildPosition(zoneIndex: number, column: number, row: number): (number?, number?)
	local zone = Rules.Zones[zoneIndex]
	if not zone or not integerIn(column, 1, zone.columns) or not integerIn(row, 0, zone.rows) then
		return nil, nil
	end
	return zone.centerX + (column - (zone.columns + 1) / 2) * Rules.TileSize, zone.firstRowZ + (row - 1) * Rules.TileSize
end

function Rules.buildKey(zone: number, column: number, row: number): string
	return string.format("%d:%d:%d", zone, column, row)
end

Rules.BuildPads = {} :: { [string]: { zone: number, column: number, row: number } }
for index, zone in Rules.Zones do
	local center = math.ceil(zone.columns / 2)
	for _, row in { 0, 2, 5, 8 } do
		for _, offset in { -3, 3 } do
			local column = center + offset
			Rules.BuildPads[Rules.buildKey(index, column, row)] = { zone = index, column = column, row = row }
		end
	end
end

function Rules.validBuild(build: any): boolean
	return type(build) == "table" and type(build.kind) == "string" and Rules.Buildables[build.kind] ~= nil
		and integerIn(build.zone, 1, #Rules.Zones) and integerIn(build.column, 1, Rules.Zones[build.zone].columns)
		and integerIn(build.row, 0, Rules.Zones[build.zone].rows) and integerIn(build.rotation, 0, 3)
		and Rules.BuildPads[Rules.buildKey(build.zone, build.column, build.row)] ~= nil
end

function Rules.validSavedBuilds(builds: any): boolean
	if type(builds) ~= "table" or #builds > Rules.BuildLimit + Factory.Balance.limit then
		return false
	end
	local seen = {}
	local legacy, factory = 0, 0
	for index, build in builds do
		if not integerIn(index, 1, #builds) then
			return false
		end
		if Rules.validBuild(build) then
			legacy += 1
		elseif Factory.validBuild(build) then
			factory += 1
		else
			return false
		end
		local key = Rules.buildKey(build.zone, build.column, build.row)
		if seen[key] then
			return false
		end
		seen[key] = true
	end
	for index = 1, #builds do
		if builds[index] == nil then
			return false
		end
	end
	return legacy <= Rules.BuildLimit and factory <= Factory.Balance.limit
end

function Rules.buildCost(build: any, toolLevel: number, credits: number, count: number, occupied: boolean, translate: ((string, ...any) -> string)?): (number?, string?)
	local function message(source)
		return if translate then translate(source) else source
	end
	if not Rules.validBuild(build) then
		return nil, message("Invalid build cell or rotation.")
	elseif not Rules.canEnterZone(toolLevel, Rules.Zones[build.zone]) then
		return nil, message("Unlock this zone before building.")
	elseif occupied then
		return nil, message("This cell already has a machine.")
	elseif count >= Rules.BuildLimit then
		return nil, message("Machine limit reached.")
	end
	local price = Rules.Buildables[build.kind].price
	if credits < price then
		return nil, (translate or string.format)("You need %d CR.", price)
	end
	return price, nil
end

function Rules.transferDust(source: number, target: number, capacity: number): (number, number, number)
	local moved = math.min(source, math.max(0, capacity - target))
	return source - moved, target + moved, moved
end

function Rules.collect(dust: number, capacity: number, tileDust: number): number
	return math.max(0, math.min(tileDust, capacity - dust))
end

function Rules.sale(dust: number, valuePerUnit: number?): number
	return dust * (valuePerUnit or Rules.Zones[1].dustValue)
end

function Rules.rebirthMultiplier(rebirths: number): number
	return 1 + rebirths * Rules.RebirthBonus
end

function Rules.friendBonusPercent(friendCount: number): number
	return math.clamp(friendCount, 0, 3) * 10
end

local function saleStage(hundredths: number, carry: { [string]: number }?, stage: string): number
	if carry then hundredths += carry[stage] or 0 end
	local whole = math.floor(hundredths / 100)
	if carry then carry[stage] = hundredths - whole * 100 end
	return whole
end

function Rules.salePayout(cargoValue: number, rebirths: number, friendCount: number, dailyBonus: number?,
	payoutBonus: number?, carry: { [string]: number }?): number
	local income = saleStage(cargoValue * Rules.rebirthMultiplier(rebirths) * (100 + Rules.friendBonusPercent(friendCount)), carry, "base")
	income += saleStage(income * (dailyBonus or 0), carry, "daily")
	return income + saleStage(income * (payoutBonus or 0), carry, "payout")
end

type RebirthReset = {
	credits: number,
	dust: number,
	cargoValue: number,
	toolLevel: number,
	packLevel: number,
	rebirths: number,
}

function Rules.rebirth(toolLevel: number, rebirths: number): RebirthReset?
	if toolLevel ~= #Rules.Tools then
		return nil
	end
	return { credits = 0, dust = 0, cargoValue = 0, toolLevel = 1, packLevel = 1, rebirths = rebirths + 1 }
end

function Rules.purchase(level: number, credits: number, upgrades: {{ cost: number }}, format: ((string, ...any) -> string)?): (number, number, string?)
	local nextUpgrade = upgrades[level + 1]
	if not nextUpgrade then
		return level, credits, if format then format("MAX LEVEL") else "MAX LEVEL"
	end
	if credits < nextUpgrade.cost then
		return level, credits, (format or string.format)("NEED %d MORE CR", nextUpgrade.cost - credits)
	end
	return level + 1, credits - nextUpgrade.cost, nil
end

return Rules
