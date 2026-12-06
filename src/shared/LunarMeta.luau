local Meta = {}

Meta.Balance = table.freeze({
	drop = { tiles = 1, shards = 1 },
	requestInterval = 2,
	upgrades = {
		{ stat = "payout", name = "Shipment payout", format = "Shipment payout +%d%%", step = 5, costs = { 40, 80, 120, 160 } },
		{ stat = "speed", name = "Stride speed", format = "Walk speed +%d%%", step = 3, costs = { 30, 60, 90, 120 } },
		{ stat = "reach", name = "Sweep reach", format = "Sweep reach +%d%%", step = 5, costs = { 30, 60, 90, 120 } },
		{ stat = "tiles", name = "Sweep power", format = "Tiles per sweep +%d", step = 1, costs = { 50, 100, 150, 200 } },
		{ stat = "capacity", name = "Backpack capacity", format = "Backpack capacity +%d%%", step = 10, costs = { 30, 60, 90, 120 } },
		{ stat = "tileBonus", name = "Tile bounty", format = "Tile bounty +%d CR", step = 1, costs = { 60, 120, 180, 240 } },
		{ stat = "drone", name = "Drone reach", format = "Drone reach +%d%%", step = 10, costs = { 40, 80, 120, 160 } },
		{ stat = "machine", name = "Machine reach", format = "Auto-Sweeper reach +%d%%", step = 10, costs = { 40, 80, 120, 160 } },
	},
	classes = {
		{ title = "Dust Cadet", stat = "capacity", bonus = 5, cost = 12 },
		{ title = "Ridge Scout", stat = "speed", bonus = 5, cost = 24 },
		{ title = "Dune Cartographer", stat = "reach", bonus = 10, cost = 36 },
		{ title = "Cargo Pilot", stat = "capacity", bonus = 15, cost = 48 },
		{ title = "Signal Wrangler", stat = "drone", bonus = 20, cost = 60 },
		{ title = "Habitat Engineer", stat = "machine", bonus = 20, cost = 72 },
		{ title = "Regolith Specialist", stat = "tiles", bonus = 2, cost = 84 },
		{ title = "Crater Warden", stat = "tileBonus", bonus = 2, cost = 96 },
		{ title = "Orbit Broker", stat = "payout", bonus = 15, cost = 108 },
		{ title = "Eclipse Commander", stat = "payout", bonus = 20, cost = 120 },
	},
})

local byStat = {}
for _, item in Meta.Balance.upgrades do
	byStat[item.stat] = item
end

function Meta.effectText(T, stat, amount)
	return T(byStat[stat].format, amount)
end

function Meta.effect(profile, stat)
	local item = byStat[stat]
	local class = Meta.Balance.classes[profile.equipped]
	return (profile.levels[stat] or 0) * item.step + (if class and class.stat == stat then class.bonus else 0)
end

function Meta.factor(percent)
	return 1 + (percent or 0) / 100
end

function Meta.capacity(base, percent)
	return base + math.floor(base * (percent or 0) / 100)
end

function Meta.tool(base, reachPercent, tiles)
	if (not reachPercent or reachPercent == 0) and (not tiles or tiles == 0) then return base end
	local spec = table.clone(base)
	local factor = Meta.factor(reachPercent)
	spec.reach = base.reach * factor
	spec.tiles = base.tiles + (tiles or 0)
	if base.pattern == "Strip" then spec.spread = base.spread * factor end
	return spec
end

function Meta.normalize(profile)
	profile = profile or {}
	profile.shards = profile.shards or 0
	profile.tiles = profile.tiles or 0
	profile.levels = profile.levels or {}
	profile.unlocked = profile.unlocked or 0
	profile.equipped = profile.equipped or 0
	profile.sessions = profile.sessions or {}
	return profile
end

function Meta.credit(profile, session, cumulative)
	local previous = profile.sessions[session] or 0
	if cumulative <= previous then return end
	local added = cumulative - previous
	profile.shards += Meta.shardsFor(profile.tiles, added)
	profile.tiles += added
	profile.sessions[session] = cumulative
end

function Meta.shardsFor(previous, added)
	local drop = Meta.Balance.drop
	return (math.floor((previous + added) / drop.tiles) - math.floor(previous / drop.tiles)) * drop.shards
end

function Meta.actionCost(profile, action, key, target)
	if action == "upgrade" then
		local item = byStat[key]
		local level = profile.levels[key] or 0
		if item and target == level + 1 then return item.costs[target] end
	elseif action == "unlock" then
		local class = Meta.Balance.classes[target]
		if class and target == profile.unlocked + 1 then return class.cost end
	elseif action == "equip" and target >= 0 and target <= profile.unlocked and target ~= profile.equipped then
		return 0
	end
	return nil
end

function Meta.transact(profile, action, key, target)
	local cost = Meta.actionCost(profile, action, key, target)
	if not cost or profile.shards < cost then return end
	profile.shards -= cost
	if action == "upgrade" then
		profile.levels[key] = target
	elseif action == "unlock" then
		profile.unlocked = target
		profile.equipped = target
	else
		profile.equipped = target
	end
end

return Meta
