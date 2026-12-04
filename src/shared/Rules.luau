--!strict
local Rules = {}

Rules.TileSize = 8
Rules.SweepInterval = 0.3
Rules.SaleRate = 2

Rules.Tools = {
	{ name = "Toothbrush", cost = 0, tiles = 1, reach = 9 },
	{ name = "Dust Broom", cost = 40, tiles = 3, reach = 13 },
	{ name = "Lunar Vacuum", cost = 180, tiles = 7, reach = 19 },
}

Rules.Packs = {
	{ capacity = 18, cost = 0 },
	{ capacity = 40, cost = 60 },
	{ capacity = 90, cost = 180 },
}

function Rules.collect(dust: number, capacity: number, tileDust: number): number
	return math.max(0, math.min(tileDust, capacity - dust))
end

function Rules.sale(dust: number): number
	return dust * Rules.SaleRate
end

function Rules.purchase(level: number, credits: number, upgrades: {{ cost: number }}): (number, number, string?)
	local nextUpgrade = upgrades[level + 1]
	if not nextUpgrade then
		return level, credits, "MAX LEVEL"
	end
	if credits < nextUpgrade.cost then
		return level, credits, string.format("NEED %d MORE CR", nextUpgrade.cost - credits)
	end
	return level + 1, credits - nextUpgrade.cost, nil
end

return Rules
