local Rules = require("../src/shared/Rules")
local MissionLedger = require("../src/server/MissionLedger")
local SaveData = require("../src/server/SaveData")
local CosmeticsConfig = require("../src/shared/CosmeticsConfig")
local CosmeticsReceipts = require("../src/server/CosmeticsReceipts")
local DroneConfig = require("../src/shared/DroneConfig")
local FriendCache = require("../src/server/FriendCache")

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
	assert(dust == 22)
	assert(Rules.collect(dust, capacity, tile) == 0)
	credits += Rules.sale(dust)
	dust = 0
end

assert(Rules.collect(17, 18, 4) == 1, "Partial collection leaves dust on a tile")
assert(Rules.collect(5, 18, 2) == 2, "Collection cannot exceed a tile's dust")
local level, balance, reason = Rules.purchase(tool, 36, Rules.Tools)
assert(level == 1 and balance == 36 and reason == "NEED 4 MORE CR")

firstTrip()
assert(credits == 44, "A single full starter load buys the first upgraded tool")
local droneBalance, droneReason = DroneConfig.purchase(credits, false)
assert(droneBalance == credits - DroneConfig.Price and droneReason == nil, "One full starter cargo funds a drone")
droneBalance, droneReason = DroneConfig.purchase(DroneConfig.Price - 1, false)
assert(droneBalance == DroneConfig.Price - 1 and droneReason == "NEED 1 MORE CR")
droneBalance, droneReason = DroneConfig.purchase(credits, true)
assert(droneBalance == credits and droneReason == "DRONE ALREADY DEPLOYED", "Never charge twice")
tool, credits, reason = Rules.purchase(tool, credits, Rules.Tools)
assert(tool == 2 and credits == 4 and reason == nil)
assert(Rules.Tools[tool].tiles > Rules.Tools[1].tiles and Rules.Tools[tool].reach > Rules.Tools[1].reach)

firstTrip()
firstTrip()
pack, credits, reason = Rules.purchase(pack, credits, Rules.Packs)
assert(pack == 2 and credits == 32 and reason == nil)
assert(Rules.Packs[pack].capacity == 40)

level, balance, reason = Rules.purchase(#Rules.Tools, 1_000, Rules.Tools)
assert(level == #Rules.Tools and balance == 1_000 and reason == "MAX LEVEL")
print("Moon Sweepers economy: all assertions passed")

local function decode(raw)
	return SaveData.decode(raw, #Rules.Tools, #Rules.Packs)
end

local defaults = assert(decode(nil), "A missing save should start a new profile")
assert(defaults.version == 2 and defaults.credits == 0 and defaults.toolLevel == 1 and defaults.packLevel == 1)
assert(defaults.rebirths == 0)

local snapshot = SaveData.encode(credits, tool, pack, "first-write")
local loaded = assert(decode(snapshot), "A valid progress record should load")
assert(loaded.credits == 32 and loaded.toolLevel == 2 and loaded.packLevel == 2)
assert(loaded.revision == snapshot.revision)

assert(decode(SaveData.encode(-1, 1, 1, "negative")) == nil)
assert(decode(SaveData.encode(0 / 0, 1, 1, "nan")) == nil)
assert(decode(SaveData.encode(10, 1.5, 1, "fractional")) == nil)
assert(decode(SaveData.encode(10, 1, 0, "invalid-pack")) == nil)
assert(decode(SaveData.encode(10, 1, 1, "")) == nil)
assert(decode({ version = 1 }) == nil)
local future = table.clone(snapshot)
future.version = 3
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
	local minimumToolTrips = tier == 2 and 1 or 2
	assert(math.ceil(nextTool.cost / delivery) >= minimumToolTrips and math.ceil(nextPack.cost / delivery) >= 2)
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

local starterDust, frostDust = 14, 6
local emberDust = Rules.collect(starterDust + frostDust, Rules.Packs[1].capacity, 4)
assert(emberDust == 2, "Rare dust still uses normal cargo capacity")
local cargoUnits = starterDust + frostDust + emberDust
local cargoValue = Rules.sale(starterDust, Rules.Zones[1].dustValue)
	+ Rules.sale(frostDust, Rules.Zones[2].dustValue)
	+ Rules.sale(emberDust, Rules.Zones[3].dustValue)
assert(cargoUnits == 22 and cargoValue == 56 and cargoValue > Rules.sale(cargoUnits))
print("Moon Sweepers zone access and mixed cargo: all assertions passed")

assert(Rules.rebirth(#Rules.Tools - 1, 0) == nil, "Rebirth requires the best tool")
local reset = assert(Rules.rebirth(#Rules.Tools, 2))
assert(reset.credits == 0 and reset.dust == 0 and reset.cargoValue == 0)
assert(reset.toolLevel == 1 and reset.packLevel == 1 and reset.rebirths == 3)
assert(Rules.rebirthMultiplier(0) == 1 and Rules.rebirthMultiplier(1) == 1.5 and Rules.rebirthMultiplier(3) == 2.5)
assert(Rules.salePayout(cargoValue, 0, 0) == 56 and Rules.salePayout(cargoValue, 1, 0) == 84)
assert(Rules.salePayout(5, 1, 0) == 7, "Round once when a mixed shipment is sold")

local v1 = { version = 1, credits = 57, toolLevel = 3, packLevel = 2, revision = "v1-write" }
local migrated = assert(decode(v1))
assert(migrated.version == 2 and migrated.rebirths == 0 and migrated.revision == v1.revision)
assert(migrated.credits == 57 and migrated.toolLevel == 3 and migrated.packLevel == 2)
local v2 = SaveData.encode(reset.credits, reset.toolLevel, reset.packLevel, "v2-write", reset.rebirths)
assert(SaveData.acceptsWrite(migrated, migrated, v2))
assert(assert(decode(v2)).rebirths == 3)
assert(decode(SaveData.encode(0, 1, 1, "invalid-rebirths", -1)) == nil)
local missingRebirths = table.clone(v1)
missingRebirths.version = 2
assert(decode(missingRebirths) == nil, "Only v1 profiles may omit the counter")
print("Moon Sweepers rebirth and v1 migration: all assertions passed")

do
	assert(not CosmeticsConfig.configured(0) and not CosmeticsConfig.configured(1.5) and CosmeticsConfig.configured(20))
	local product, duration = 20, 900
	local receipt = { PlayerId = 10, ProductId = product, PurchaseId = "order-1" }
	local ledger, fail = {}, false
	local function save(userId, transform)
		if fail then
			return false
		end
		ledger[userId] = transform(ledger[userId])
		return true, ledger[userId]
	end
	assert(not CosmeticsReceipts.process(receipt, 0, 100, duration, save) and next(ledger) == nil)
	assert(not CosmeticsReceipts.process(receipt, 21, 100, duration, save) and next(ledger) == nil)
	fail = true
	assert(not CosmeticsReceipts.process(receipt, product, 100, duration, save), "An unpersisted receipt must retry")
	fail = false
	local granted, expires = CosmeticsReceipts.process(receipt, product, 100, duration, save)
	assert(granted and expires == 1000)
	granted, expires = CosmeticsReceipts.process(receipt, product, 101, duration, save)
	assert(granted and expires == 1000, "A duplicate receipt never extends the effect")
	receipt.PurchaseId = "order-2"
	granted, expires = CosmeticsReceipts.process(receipt, product, 105, duration, save)
	assert(granted and expires == 1900, "A distinct receipt stacks without replacing remaining time")
	receipt.PurchaseId = "order-3"
	granted, expires = CosmeticsReceipts.process(receipt, product, 2000, duration, save)
	assert(granted and expires == 2900, "An expired effect restarts from the purchase time")
	receipt.PurchaseId = "order-1"
	granted, expires = CosmeticsReceipts.process(receipt, product, 3000, duration, save)
	assert(granted and expires == 2900, "An old receipt remains idempotent after expiry")
end
print("Moon Sweepers cosmetic receipts: all assertions passed")

assert(Rules.friendBonusPercent(0) == 0 and Rules.friendBonusPercent(1) == 10)
assert(Rules.friendBonusPercent(2) == 20 and Rules.friendBonusPercent(3) == 30)
assert(Rules.friendBonusPercent(10) == 30, "Only the first three friends increase sales")
assert(Rules.salePayout(100, 0, 0) == 100 and Rules.salePayout(100, 0, 1) == 110)
assert(Rules.salePayout(100, 1, 4) == 195, "The friend bonus stacks with rebirth")
assert(Rules.salePayout(5, 1, 2) == 9, "Apply both bonuses before rounding")
print("Moon Sweepers first delivery and co-op bonus: all assertions passed")

local day = MissionLedger.day(172799)
assert(day == 1 and MissionLedger.day(172800) == 2, "UTC midnight starts a new reward day")
assert(not MissionLedger.snapshot(nil, day).claimed)
local record = MissionLedger.claim(nil, day)
local first = MissionLedger.snapshot(record, day)
assert(first.claimed and first.streak == 1 and first.bonus == 10)
assert(MissionLedger.claim(record, day).streak == 1, "Duplicate claims never extend a streak")
assert(MissionLedger.snapshot(record, day + 1).bonus == 12)
for nextDay = day + 1, day + 8 do
	record = MissionLedger.claim(record, nextDay)
end
assert(MissionLedger.snapshot(record, day + 8).bonus == 25, "The bonus caps after day seven")
assert(MissionLedger.snapshot(record, day + 10).streak == 0, "A missed day resets eligibility")
assert(MissionLedger.claim(record, day + 10).streak == 1)

record = MissionLedger.addDust(record, "first server", 14, day + 10)
record = MissionLedger.addDust(record, "second server", 8, day + 10)
record = MissionLedger.addDust(record, "first server", 14, day + 10)
assert(record.dust == 22, "A retried flush is not counted twice")
record = MissionLedger.addDust(record, "first server", 16, day + 10)
record = MissionLedger.addDust(record, "first server", 14, day + 10)
assert(record.dust == 24 and record.streak == 1, "Dust flushes keep the daily claim and only add new lifetime dust")
print("Moon Sweepers daily rewards and lifetime dust: all assertions passed")

local now, lookups = 0, 0
local friendList = { [20] = true }
local lookupFailed = false
local cache = FriendCache.new(function()
	return now
end, function()
	lookups += 1
	assert(not lookupFailed)
	return friendList
end)
assert(cache.get(10)[20] and lookups == 1)
friendList = { [30] = true }
now = 59
assert(cache.get(10)[20] and not cache.get(10)[30] and lookups == 1)
now = 60
assert(not cache.get(10)[20] and cache.get(10)[30] and lookups == 2, "Refresh friendships and unfriending")
cache.forget(10)
lookupFailed = true
assert(not cache.get(10)[30] and lookups == 3, "Leave clears cached results; lookup errors remove bonuses")
lookupFailed = false
now = 69
assert(not cache.get(10)[30] and lookups == 3)
now = 70
assert(cache.get(10)[30] and lookups == 4, "Retry after a temporary lookup failure")
print("Moon Sweepers friendship cache: all assertions passed")

local MobileSweep = require("../src/client/MobileSweep")
assert(MobileSweep.canSweep(true, true, true, true, false, false))
assert(not MobileSweep.canSweep(false, true, true, true, false, false))
assert(not MobileSweep.canSweep(true, false, true, true, false, false))
assert(not MobileSweep.canSweep(true, true, false, true, false, false))
assert(not MobileSweep.canSweep(true, true, true, false, false, false))
assert(not MobileSweep.canSweep(true, true, true, true, true, false))
assert(not MobileSweep.canSweep(true, true, true, true, false, true))
print("Moon Sweepers move-to-sweep gates: all assertions passed")

local trialSeconds, trialLevel = DroneConfig.FreeTrialSeconds, DroneConfig.FreeTrialToolLevel
assert(not DroneConfig.canDeployFree(trialSeconds - 1, trialLevel))
assert(not DroneConfig.canDeployFree(trialSeconds, trialLevel - 1))
assert(DroneConfig.canDeployFree(trialSeconds, trialLevel))
print("Moon Sweepers free drone trial: all assertions passed")

local Funnel = require("../src/server/Funnel")
local now = 105
local events = {}
local function clock()
	return now
end
local function emit(name, elapsed)
	table.insert(events, {name, elapsed})
end
local mark = Funnel.new(100, clock, emit)
mark("session_ready")
now = 112
mark("first_clean")
mark("first_clean")
mark("first_robot")
local rejoin = Funnel.new(110, clock, emit)
rejoin("session_ready")
assert(#events == 4)
assert(events[1][1] == "session_ready" and events[1][2] == 5)
assert(events[2][1] == "first_clean" and events[2][2] == 12)
assert(events[3][1] == "first_robot" and events[3][2] == 12)
assert(events[4][1] == "session_ready" and events[4][2] == 2)
print("Moon Sweepers session funnel deduplication: all assertions passed")

local OnboardingSteps = require("../src/shared/OnboardingSteps")
local progress = 0
assert(OnboardingSteps.current(-1) == nil)
assert(OnboardingSteps.current(progress) == 1)
assert(OnboardingSteps.mark(progress, "session_ready") == progress)
progress = OnboardingSteps.mark(progress, "first_clean")
assert(OnboardingSteps.current(progress) == 2)
progress = OnboardingSteps.mark(progress, "first_sell")
progress = OnboardingSteps.mark(progress, "first_upgrade")
assert(OnboardingSteps.current(progress) == 4)
progress = OnboardingSteps.mark(progress, "zone_2_unlocked")
assert(OnboardingSteps.current(progress) == 4)
assert(OnboardingSteps.mark(progress, "zone_2_unlocked") == progress)
progress = OnboardingSteps.mark(progress, "first_robot")
assert(OnboardingSteps.current(progress) == nil)
print("Moon Sweepers onboarding milestone order: all assertions passed")

local OnboardingLayout = require("../src/client/OnboardingLayout")
local DispatchLayout = require("../src/client/DispatchLayout")
for _, size in {{780, 320}, {850, 355}, {390, 740}, {570, 260}, {660, 260}} do
	local top = DispatchLayout.buttonTop(size[1], size[2], true)
	local right = DispatchLayout.onboardingRight(size[1], size[2], true)
	local x, y, width, height, compact, bottom = OnboardingLayout.fit(size[1], size[2], true, right)
	assert(compact and width >= 258 and x >= 8 and x + width <= size[1] - 8)
	assert(bottom and y + height <= bottom and bottom < size[2] - 166)
	local buttonRight = DispatchLayout.buttonRight(size[1], size[2], true)
	assert(y + height <= top or y >= top + DispatchLayout.ButtonHeight or x + width <= size[1] - DispatchLayout.ButtonWidth - buttonRight)
	if size[1] >= 780 then
		assert(y == 8 and x > 9 + 316 * math.clamp(size[2] / 470, 0.71, 1))
	end
	local modalHeight, modalScale = DispatchLayout.panel(size[1], size[2], DispatchLayout.compact(true, size[1], size[2]))
	assert(modalHeight == 260 and modalHeight * modalScale <= size[2] - 24 and 372 * modalScale <= size[1] - 28)
end
assert(DispatchLayout.ButtonHeight >= 44 and DispatchLayout.ButtonWidth >= 44)
local desktopX, desktopY, desktopWidth, desktopHeight, desktopCompact = OnboardingLayout.fit(1280, 720, false, 1152)
assert(desktopX == 478 and desktopY == 12 and desktopWidth == 324 and desktopHeight == 76 and not desktopCompact)
print("Moon Sweepers onboarding layout clears mobile controls: all assertions passed")

local split, statusOffset, statusFits = DispatchLayout.mobileStatus(850, 355, 355 / 470, true, true)
assert(split and statusFits and statusOffset >= 62 + 76 + 8)
local compactSplit, _, compactStatus = DispatchLayout.mobileStatus(570, 260, 0.71, true, true)
assert(compactSplit and not compactStatus)
local narrowSplit, narrowOffset = DispatchLayout.mobileStatus(340, 720, 0.71, true, true)
assert(not narrowSplit and narrowOffset >= 122 + 44 + 8)
print("Moon Sweepers dispatch and mobile status layout: all assertions passed")
