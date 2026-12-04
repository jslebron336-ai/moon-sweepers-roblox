local Rules = require("../src/shared/Rules")
local SaveData = require("../src/server/SaveData")

local dust = 0
local credits = 0
local tool = 1
local pack = 1

local function firstTrip()
	local tile = 4
	local capacity = Rules.Packs[pack].capacity
	while dust < capacity do
		local collected = Rules.collect(dust, capacity, tile)
		dust += collected
	end
	assert(dust == 18)
	assert(Rules.collect(dust, capacity, tile) == 0)
	credits += Rules.sale(dust)
	dust = 0
end

assert(Rules.collect(17, 18, 4) == 1, "Partial collection leaves dust on a tile")
assert(Rules.collect(5, 18, 2) == 2, "Collection cannot exceed a tile's dust")
firstTrip()
assert(credits == 36)
local level, balance, reason = Rules.purchase(tool, credits, Rules.Tools)
assert(level == 1 and balance == 36 and reason == "NEED 4 MORE CR")

firstTrip()
tool, credits, reason = Rules.purchase(tool, credits, Rules.Tools)
assert(tool == 2 and credits == 32 and reason == nil)
assert(Rules.Tools[tool].tiles > Rules.Tools[1].tiles and Rules.Tools[tool].reach > Rules.Tools[1].reach)

firstTrip()
pack, credits, reason = Rules.purchase(pack, credits, Rules.Packs)
assert(pack == 2 and credits == 8 and reason == nil)
assert(Rules.Packs[pack].capacity == 40)

level, balance, reason = Rules.purchase(#Rules.Tools, 1_000, Rules.Tools)
assert(level == #Rules.Tools and balance == 1_000 and reason == "MAX LEVEL")
print("Moon Sweepers economy: all assertions passed")

local function decode(raw)
	return SaveData.decode(raw, #Rules.Tools, #Rules.Packs)
end

local defaults = assert(decode(nil), "A missing save should start a new profile")
assert(defaults.version == 1 and defaults.credits == 0 and defaults.toolLevel == 1 and defaults.packLevel == 1)

local snapshot = SaveData.encode(credits, tool, pack, "first-write")
local loaded = assert(decode(snapshot), "A valid progress record should load")
assert(loaded.credits == 8 and loaded.toolLevel == 2 and loaded.packLevel == 2)
assert(loaded.revision == snapshot.revision)

assert(decode(SaveData.encode(-1, 1, 1, "negative")) == nil)
assert(decode(SaveData.encode(0 / 0, 1, 1, "nan")) == nil)
assert(decode(SaveData.encode(10, 1.5, 1, "fractional")) == nil)
assert(decode(SaveData.encode(10, 1, 0, "invalid-pack")) == nil)
assert(decode(SaveData.encode(10, 1, 1, "")) == nil)
assert(decode({ version = 1 }) == nil)
local future = table.clone(snapshot)
future.version = 2
assert(decode(future) == nil, "A newer version must not load or overwrite")

assert(SaveData.acceptsWrite(defaults, defaults, snapshot))
assert(SaveData.acceptsWrite(loaded, defaults, snapshot), "Retry after a prior commit is idempotent")
local newer = assert(decode(SaveData.encode(50, 2, 3, "other-write")))
assert(not SaveData.acceptsWrite(newer, defaults, snapshot), "A stale session must not overwrite progress")
assert(not SaveData.acceptsWrite(decode(future), loaded, snapshot), "An unreadable profile must not be overwritten")
local legacy = assert(decode(SaveData.encode(50, 3, 3, "legacy")))
assert(legacy.credits == 50 and legacy.toolLevel == 3 and legacy.packLevel == 3)
local clamped = assert(decode(SaveData.encode(50, #Rules.Tools + 1, #Rules.Packs + 1, "above-max")))
assert(clamped.credits == 50 and clamped.toolLevel == #Rules.Tools and clamped.packLevel == #Rules.Packs)
print("Moon Sweepers save data: all assertions passed")

assert(#Rules.Tools >= 6 and #Rules.Tools <= 8 and #Rules.Tools == #Rules.Packs)
assert(Rules.Tools[1].cost == 0 and Rules.Packs[1].cost == 0)

local function buyWithDeliveries(upgrades, currentLevel, capacity, available)
	local trips = 0
	while trips <= 6 do
		local nextLevel, remaining = Rules.purchase(currentLevel, available, upgrades)
		if nextLevel > currentLevel then
			return nextLevel, remaining
		end
		available += Rules.sale(capacity)
		trips += 1
	end
	error("Tier is not reachable in six deliveries")
end

local toolTier, packTier, wallet = 1, 1, 0
for tier = 2, #Rules.Tools do
	local previousTool, nextTool = Rules.Tools[tier - 1], Rules.Tools[tier]
	local previousPack, nextPack = Rules.Packs[tier - 1], Rules.Packs[tier]
	assert(nextTool.cost > previousTool.cost and nextTool.tiles > previousTool.tiles and nextTool.reach > previousTool.reach)
	assert(nextPack.cost > previousPack.cost and nextPack.capacity > previousPack.capacity)

	local delivery = Rules.sale(previousPack.capacity)
	assert(math.ceil(nextTool.cost / delivery) >= 2 and math.ceil(nextPack.cost / delivery) >= 2)
	toolTier, wallet = buyWithDeliveries(Rules.Tools, toolTier, previousPack.capacity, wallet)
	packTier, wallet = buyWithDeliveries(Rules.Packs, packTier, previousPack.capacity, wallet)
	assert(toolTier == tier and packTier == tier)
end
print("Moon Sweepers tier progression: all assertions passed")

assert(#Rules.Zones >= 3 and #Rules.Zones <= 4)
assert(Rules.canEnterZone(1, Rules.Zones[1]))
for i = 2, #Rules.Zones do
	local previous, zone = Rules.Zones[i - 1], Rules.Zones[i]
	assert(zone.requiredTool > previous.requiredTool and zone.requiredTool <= #Rules.Tools)
	assert(not Rules.canEnterZone(zone.requiredTool - 1, zone))
	assert(Rules.canEnterZone(zone.requiredTool, zone) and Rules.canEnterZone(#Rules.Tools, zone))
	assert(zone.dustValue > previous.dustValue)
end

local starterDust, frostDust = 10, 6
local emberDust = Rules.collect(starterDust + frostDust, Rules.Packs[1].capacity, 4)
assert(emberDust == 2, "Rare dust still uses normal cargo capacity")
local cargoUnits = starterDust + frostDust + emberDust
local cargoValue = Rules.sale(starterDust, Rules.Zones[1].dustValue)
	+ Rules.sale(frostDust, Rules.Zones[2].dustValue)
	+ Rules.sale(emberDust, Rules.Zones[3].dustValue)
assert(cargoUnits == 18 and cargoValue == 48 and cargoValue > Rules.sale(cargoUnits))
print("Moon Sweepers zone access and mixed cargo: all assertions passed")
