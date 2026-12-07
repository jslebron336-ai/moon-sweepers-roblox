local Tree = {}

local tiers = { { cost = 0 }, { cost = 60 }, { cost = 180 }, { cost = 520 }, { cost = 980 } }
Tree.specialties = {
	{ id = "width", name = "Head width", step = 10, art = 3, stat = "Sweep width bonus  +%d%% → +%d%%" },
	{ id = "power", name = "Head power", step = 1, art = 4, stat = "Extra tiles per sweep  +%d → +%d" },
	{ id = "speed", name = "Walk speed", step = 5, art = 2, stat = "Walk speed bonus  +%d%% → +%d%%" },
	{ id = "tileBonus", name = "Tile bonus", step = 1, art = 6, stat = "Extra CR per tile  +%d → +%d" },
	{ id = "payout", name = "Payout", step = 5, art = 1, stat = "Shipment bonus  +%d%% → +%d%%" },
}
Tree.byId = {}
for _, branch in Tree.specialties do
	branch.tiers = tiers
	Tree.byId[branch.id] = branch
end

function Tree.levels(raw)
	local levels = {}
	for _, branch in Tree.specialties do
		local value = if type(raw) == "table" then raw[branch.id] else nil
		levels[branch.id] = if type(value) == "number" and value % 1 == 0 and value >= 1 and value <= #tiers then value else 1
	end
	return levels
end

function Tree.same(a, b)
	for _, branch in Tree.specialties do
		if a[branch.id] ~= b[branch.id] then return false end
	end
	return true
end

function Tree.bonus(id, level)
	return ((level or 1) - 1) * Tree.byId[id].step
end

function Tree.purchase(id, level, expected, credits)
	local branch = Tree.byId[id]
	local tier = branch and level == expected and branch.tiers[level + 1]
	if not tier or credits < tier.cost then return nil end
	return level + 1, credits - tier.cost, tier.cost
end

function Tree.state(level, tier)
	if tier <= level then return "Owned" end
	if tier == level + 1 then return "Available" end
	return "Locked"
end

function Tree.price(tier, level, cost, freeLevel, canClaim)
	if canClaim and tier == freeLevel and tier == level + 1 then
		return 0
	end
	return cost
end

function Tree.comparison(rules, branch, tier, previewBox)
	local specialty = Tree.byId[branch]
	if specialty then
		return { { specialty.stat, Tree.bonus(branch, tier - 1), Tree.bonus(branch, tier) } }
	end
	local tiers = if branch == "tools" then rules.Tools else rules.Packs
	local before, after = tiers[tier - 1], tiers[tier]
	if branch == "storage" then
		return { { "Capacity  %.2f → %.2f KG", before.capacity * rules.DustKgPerUnit, after.capacity * rules.DustKgPerUnit } }
	end
	local widthBefore = previewBox(before.pattern, before.reach, before.spread, before.tiles, rules.TileSize)
	local widthAfter = previewBox(after.pattern, after.reach, after.spread, after.tiles, rules.TileSize)
	return {
		{ "Reach  %g → %g studs", before.reach, after.reach },
		{ "Tiles per sweep  %d → %d", before.tiles, after.tiles },
		{ "Walk speed bonus  %+g → %+g", before.speedBonus or 0, after.speedBonus or 0 },
		{ "Sweep width  %.1f → %.1f studs", widthBefore, widthAfter },
	}
end

function Tree.walkSpeedFactor(level, metaBonus, passFactor)
	return (1 + (metaBonus + Tree.bonus("speed", level)) / 100) * passFactor
end

function Tree.openSelection(rows, step, routedRow, routedTier)
	if routedRow then return routedRow, routedTier end
	local row = rows[if step == "Backpack" then "storage" else "tools"]
	return row, math.min(row.level.Value + 1, #row.tiers)
end

return Tree
