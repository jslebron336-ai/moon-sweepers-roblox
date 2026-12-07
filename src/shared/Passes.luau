local Passes = {}

Passes.groupId = 0
Passes.order = {
	{ key = "infinite", name = "Infinite Canister", description = "Unlimited handheld dust storage on every moon.", price = 99, id = 2108937095 },
	{ key = "moon", name = "This Moon Only", description = "Unlimited storage on your saved moon until you start a fresh one.", price = 29, id = 3741013425, product = true },
	{ key = "autoSell", name = "Sell As You Sweep", description = "Sell handheld dust as you collect it. Includes Infinite Canister.", price = 249, id = 2111165899 },
	{ key = "cash", name = "2× Cash", description = "Double the credits you earn.", price = 249, id = 2109368859 },
	{ key = "headStart", name = "Head Start", description = "Unlock a personal Pathfinder on every moon.", price = 199, id = 2108188045 },
	{ key = "vehicles", name = "Fast Vehicles", description = "Drive sweepers 30% faster.", price = 149, id = 2109153047 },
	{ key = "legs", name = "Fast Legs", description = "Walk 50% faster.", price = 149, id = 2110156364 },
	{ key = "everything", name = "Everything", description = "Includes Infinite Canister, Sell As You Sweep, 2× Cash, Head Start, Fast Vehicles and Fast Legs. Excludes This Moon Only and Robot Dock.", price = 649, id = 2110250029 },
}
Passes.byKey = {}
for _, item in Passes.order do Passes.byKey[item.key] = item end
local included = { infinite = true, autoSell = true, cash = true, headStart = true, vehicles = true, legs = true }

function Passes.owns(owned, key)
	local item = Passes.byKey[key]
	if not item or item.product then return false end
	return owned[key] == true or (included[key] == true and owned.everything == true)
		or (key == "infinite" and owned.autoSell == true)
end

function Passes.offer(seen, full, infinite, price)
	return not seen and full and not infinite and type(price) == "number" and price > 0
end

function Passes.multiplier(key)
	if key == "cash" then return 2 end
	if key == "vehicles" then return 1.3 end
	if key == "legs" then return 1.5 end
	return 1
end

return Passes
