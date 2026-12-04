--!strict
local Rules = {}

Rules.TileSize = 8
Rules.SweepInterval = 0.3
Rules.RebirthBonus = 0.5

Rules.Tools = {
	{ name = "Toothbrush", cost = 0, tiles = 1, reach = 9 },
	{ name = "Dust Broom", cost = 40, tiles = 3, reach = 13 },
	{ name = "Lunar Vacuum", cost = 180, tiles = 7, reach = 19 },
	{ name = "Magnet Rake", cost = 650, tiles = 10, reach = 23 },
	{ name = "Plasma Broom", cost = 1250, tiles = 13, reach = 27 },
	{ name = "Quake Roller", cost = 2100, tiles = 17, reach = 31 },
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
		centerX = 0, firstRowZ = 6, columns = 19, rows = 12, gateX = 0,
		accent = { 173, 158, 143 }, material = "Sand",
	},
	{
		name = "Glacier Rift", dustName = "Frost dust", requiredTool = 3, dustValue = 3,
		centerX = -245, firstRowZ = 14, columns = 13, rows = 9, gateX = -42,
		accent = { 103, 203, 255 }, material = "Ice",
	},
	{
		name = "Ember Basin", dustName = "Ember dust", requiredTool = 5, dustValue = 5,
		centerX = 245, firstRowZ = 14, columns = 15, rows = 10, gateX = 42,
		accent = { 255, 139, 90 }, material = "Sandstone",
	},
}

function Rules.canEnterZone(toolLevel: number, zone: { requiredTool: number }): boolean
	return toolLevel >= zone.requiredTool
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

function Rules.salePayout(cargoValue: number, rebirths: number, friendCount: number): number
	return math.floor(cargoValue * Rules.rebirthMultiplier(rebirths) * (100 + Rules.friendBonusPercent(friendCount)) / 100)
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
