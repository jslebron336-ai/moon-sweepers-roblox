local Tree = {}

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

function Tree.openSelection(rows, step, routedRow, routedTier)
	if routedRow then return routedRow, routedTier end
	local row = rows[if step == "Backpack" then "storage" else "tools"]
	return row, math.min(row.level.Value + 1, #row.tiers)
end

return Tree
