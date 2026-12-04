local Rules = require("../src/shared/Rules")
local MissionLedger = require("../src/server/MissionLedger")
local SaveData = require("../src/server/SaveData")
local CameraConfig = require("../src/shared/CameraConfig")
local DepotSale = require("../src/server/DepotSale")
local SweepPattern = require("../src/shared/SweepPattern")
local CosmeticsConfig = require("../src/shared/CosmeticsConfig")
local CosmeticsReceipts = require("../src/server/CosmeticsReceipts")
local DroneConfig = require("../src/shared/DroneConfig")
local FriendCache = require("../src/server/FriendCache")
local RegolithTrail = require("../src/server/RegolithTrail")
local Strings = require("../src/shared/Strings")
local Onboarding = require("../src/shared/Onboarding")
local MoonSlots = require("../src/shared/MoonSlots")
local StationLayout = require("../src/server/StationLayout")
local MobileActionLayout = require("../src/client/MobileActionLayout")
local StationOcclusion = require("../src/client/StationOcclusionGeometry")

do
	assert(StationLayout.inside(0, 0, 4))
	assert(not StationLayout.inside(7.1, 0, 0), "No terminal activation through side walls")
	assert(not StationLayout.inside(0, 0, -3), "No terminal activation through the rear wall")
	assert(not StationLayout.inside(0, 0, 12.2), "No terminal activation outside the entrance")
	assert(not StationLayout.inside(0, 5.6, 0), "No terminal activation from the roof")
	print("Moon Sweepers indoor service boundaries: all assertions passed")
end

do
	local bay = StationLayout.outpost
	assert(bay.wallHeight >= 14 and bay.front + bay.rear >= 19.8 and bay.width >= 13.4)
	assert(bay.openingWidth >= 12 and bay.openingHeight >= 12 and bay.wallHeight > bay.openingHeight)
	assert(bay.doorOffset > 0 and bay.doorOffset < 2 and bay.rampRun >= 4)
	assert((Rules.PlayableGroundY + 0.22 - bay.deckTop) / bay.rampRun < 0.5, "Entry ramp too steep")
	assert(bay.front + bay.doorOffset > StationLayout.halfDepth, "Door waypoint must be outside the service area")

	local function point(x, y, z)
		return { X = x, Y = y, Z = z }
	end
	local panel = point(0.25, 7.75, 10)
	assert(StationOcclusion.crosses(point(-4, 3, 2), point(4, 3, 2), panel))
	assert(not StationOcclusion.crosses(point(-4, 10, 2), point(4, 10, 2), panel))
	assert(not StationOcclusion.crosses(point(-4, 3, 2), point(-2, 3, 2), panel), "Segment stops before wall")
	assert(not StationOcclusion.crosses(point(-4, 3, 12), point(4, 3, 12), panel), "Ray passes open end")
	local deck = point(bay.width, 0.3, bay.front - bay.rampRun + bay.rear)
	local front = deck.Z / 2 + bay.rampRun
	assert(StationOcclusion.insideBay(point(0, 3, front - 0.1), deck, bay.wallHeight, front), "Ramp counts as indoors")
	assert(not StationOcclusion.insideBay(point(0, 3, front + bay.doorOffset), deck, bay.wallHeight, front))
	assert(not StationOcclusion.insideBay(point(0, 20, 0), deck, bay.wallHeight, front))
	print("Moon Sweepers full-size station geometry and camera sightlines: all assertions passed")
end

do
	for _, viewport in {
		{ 568, 280 }, { 800, 350 }, { 850, 365 }, { 1194, 810 }, { 320, 540 },
		{ 375, 600 }, { 430, 850 },
	} do
		local width, height = viewport[1], viewport[2]
		local jumpLeft = width - 163
		local dockLeft = width - MobileActionLayout.dockRightInset - MobileActionLayout.dockWidth
		local sweepRight, bottom, sweepSize, autoRight, autoSize = MobileActionLayout.fit(width, height, jumpLeft)
		assert(sweepRight <= jumpLeft - 12 and sweepRight <= dockLeft - 12)
		assert(sweepRight - sweepSize - autoRight == 32)
		assert(autoRight - autoSize > 0 and math.min(sweepSize, autoSize) >= 42)
		assert(bottom >= 8 + 58 + 8)
		assert(math.round(9 + 316 * MobileActionLayout.statsScale(width, height, 9, 316)) <= dockLeft - 12)
	end
	print("Moon Sweepers mobile control spacing: all assertions passed")
end

do
	local en, zh = Strings.forLocale("en-us"), Strings.forLocale("ZH-CN")
	assert(Strings.language("zh-tw") == "zh-tw")
	assert(Strings.language("fr-fr") == "en")
	assert(Strings.language(nil) == "en")
	for source, translation in Strings.chinese do
		assert(#source > 0 and #translation > 0 and en(source) == source and zh(source) == translation, source)
		local args = {}
		for spec in source:gmatch("%%[%d%.]*([%a])") do
			table.insert(args, if spec == "s" then "test" else 12)
		end
		assert(pcall(zh, source, table.unpack(args)), source)
	end
	for _, tool in Rules.Tools do
		assert(Strings.chinese[tool.name], tool.name)
	end
	for _, zone in Rules.Zones do
		assert(Strings.chinese[zone.name:upper()], zone.name)
	end
	assert(zh("NEED %d MORE CR", 12) == "还需 12 金币")
	assert(en("MISSIONS") == "MISSIONS" and zh("MISSIONS") == "任务")
	print("Moon Sweepers English and Chinese strings: all assertions passed")

	local firstCost = Rules.Tools[2].cost
	assert(Onboarding.step(1, 0, 0, 0, firstCost) == "Sweep")
	assert(Onboarding.step(1, 0, 0, 1, firstCost) == "Sell")
	assert(Onboarding.step(1, 0, 6, 0, firstCost) == "Sweep")
	assert(Onboarding.step(1, 0, 44, 0, firstCost) == "Upgrade")
	assert(Onboarding.step(2, 0, 4, 0, firstCost) == "Done")
	assert(Onboarding.step(1, 1, 0, 0, firstCost) == "Done")
	for _, case in {
		{ "Sweep", false, false, 1, "Equip your sweeper" },
		{ "Sweep", true, false, 1, "Hold to collect moon dust" },
		{ "Sell", true, false, 2, "Fill your pack, then go to 01 Depot" },
		{ "Sell", true, true, 2, "Walk to 01 Depot to sell" },
		{ "Upgrade", true, false, 3, "Upgrade at 02 Tools" },
	} do
		local number, instruction = Onboarding.objective(case[1], case[2], case[3])
		assert(number == case[4] and instruction == case[5] and zh(instruction) ~= instruction)
	end
	assert(Onboarding.objective("Done", true, false) == nil)
	assert(Onboarding.objective(nil, false, false) == nil)
	assert(zh("Cargo %d/%d", 11, 22) == "背包 11/22")
	assert(zh("%s · %d m", zh("Deposit"), 18) == "出售站 · 18 米")
	assert(en("%.1f / %.1f KG", 11 * Rules.DustKgPerUnit, 22 * Rules.DustKgPerUnit) == "1.1 / 2.2 KG")
	assert(zh("Skip") == "跳过")
	local profile = SaveData.encode(0, 1, 1, "skip", nil, nil, nil, true)
	assert(SaveData.decode(profile, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds).onboardingSkipped)
	profile.onboardingSkipped = nil
	assert(not SaveData.decode(profile, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds).onboardingSkipped)
	print("Moon Sweepers onboarding: all assertions passed")
end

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

do
	local broom, vacuum, cart = Rules.Tools[2], Rules.Tools[3], Rules.Tools[6]
	assert(SweepPattern.score(broom.pattern, broom.reach, broom.spread, 6, 6, 0, 1, 0, 8) ~= nil)
	assert(SweepPattern.score(broom.pattern, broom.reach, broom.spread, 8, 1, 0, 1, 0, 8) == nil)
	assert(SweepPattern.score(vacuum.pattern, vacuum.reach, vacuum.spread, 0, -4, 0, 1, 0, 8) == 16)
	assert(SweepPattern.score(vacuum.pattern, vacuum.reach, vacuum.spread, 0, 20, 0, 1, 0, 8) == nil)
	assert(SweepPattern.score(cart.pattern, cart.reach, cart.spread, 8, 12, 0, 1, 0, 8) ~= nil)
	assert(SweepPattern.score(cart.pattern, cart.reach, cart.spread, 10, 12, 0, 1, 0, 8) == nil)
	assert(SweepPattern.score(cart.pattern, cart.reach, cart.spread, 0, -6, 0, 1, 0, 8) == nil)
	assert(cart.speedBonus and cart.speedBonus > 0)
	print("Moon Sweepers broom fan, vacuum pull, and cart strip: all assertions passed")
end

do
	local inRange = true
	local state = { dust = 22, credits = 0 }
	local function eligible()
		return inRange and state.dust > 0
	end
	local function quote()
		coroutine.yield()
		return 0
	end
	local function settle(friends)
		state.credits += Rules.salePayout(Rules.sale(state.dust), 0, friends)
		state.dust = 0
	end
	local leaving = coroutine.create(function()
		assert(not DepotSale.try(state, eligible, quote, settle))
	end)
	assert(coroutine.resume(leaving))
	assert(not DepotSale.try(state, eligible, quote, settle), "A simultaneous prompt cannot open a second sale")
	inRange = false
	assert(coroutine.resume(leaving))
	assert(state.dust == 22 and state.credits == 0 and not state.checkingSale)
	inRange = true
	assert(DepotSale.try(state, eligible, function() return 0 end, settle))
	assert(not DepotSale.try(state, eligible, quote, settle))
	assert(state.dust == 0 and state.credits == 44 and state.credits >= Rules.Tools[2].cost)
	print("Moon Sweepers depot proximity, single settlement, and one-trip upgrade: all assertions passed")
end

local function decode(raw)
	return SaveData.decode(raw, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds, CameraConfig.validMode)
end

do
	assert(CameraConfig.validMode(CameraConfig.DefaultMode) and not CameraConfig.validMode({}))
	local x, z = CameraConfig.clampAim(30, 40, 10)
	assert(x and z and math.abs(x - 6) < 1e-9 and math.abs(z - 8) < 1e-9)
	assert(CameraConfig.clampAim(0 / 0, 0, 10) == nil)
	assert(CameraConfig.clampAim(math.huge, 0, 10) == nil)
	local preference = SaveData.encode(0, 1, 1, "camera", 0, {}, "ThirdPerson")
	assert(assert(decode(preference)).cameraMode == "ThirdPerson")
	preference.cameraMode = "invalid"
	assert(assert(decode(preference)).cameraMode == nil)
	assert(assert(decode(nil)).cameraMode == nil)
	print("Moon Sweepers camera preferences and aim limits: all assertions passed")
end

local defaults = assert(decode(nil), "A missing save should start a new profile")
assert(defaults.version == 3 and defaults.credits == 0 and defaults.toolLevel == 1 and defaults.packLevel == 1)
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
future.version = 4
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
assert(migrated.version == 3 and migrated.rebirths == 0 and migrated.revision == v1.revision)
assert(migrated.credits == 57 and migrated.toolLevel == 3 and migrated.packLevel == 2)
local v2 = { version = 2, credits = 0, toolLevel = 1, packLevel = 1, revision = "v2-write", rebirths = 3 }
local migratedV2 = assert(decode(v2))
assert(SaveData.acceptsWrite(migrated, migrated, migratedV2))
assert(migratedV2.rebirths == 3 and #migratedV2.builds == 0)
assert(decode(SaveData.encode(0, 1, 1, "invalid-rebirths", -1)) == nil)
local missingRebirths = table.clone(v1)
missingRebirths.version = 2
assert(decode(missingRebirths) == nil, "Only v1 profiles may omit the counter")
print("Moon Sweepers rebirth and v1 migration: all assertions passed")

do
	local sweeper = { kind = "Sweeper", zone = 1, column = 7, row = 2, rotation = 1 }
	local catcher = { kind = "Catcher", zone = 1, column = 7, row = 0, rotation = 0 }
	assert(Rules.buildCost(sweeper, 1, 24, 0, false) == 24)
	assert(Rules.buildCost(catcher, 1, 14, 1, false) == 14)
	assert(Rules.buildCost(sweeper, 1, 23, 0, false) == nil)
	local _, localizedCost = Rules.buildCost(sweeper, 1, 23, 0, false, Strings.forLocale("zh-cn"))
	assert(localizedCost == "需要 24 金币。")
	assert(Rules.buildCost(sweeper, 1, 24, 0, true) == nil)
	assert(Rules.buildCost(sweeper, 1, 24, Rules.BuildLimit, false) == nil)
	local tampered = table.clone(sweeper)
	tampered.column = 8
	assert(Rules.buildCost(tampered, 1, 100, 0, false) == nil, "Only preset sockets are valid")
	tampered.column = 4
	tampered.zone = 2
	assert(Rules.buildCost(tampered, 1, 100, 0, false) == nil, "Locked zones reject purchases")
	assert(Rules.buildCost(tampered, 3, 100, 0, false) == 24)
	tampered.rotation = 4
	assert(not Rules.validBuild(tampered))
	assert(not Rules.validSavedBuilds({ sweeper, sweeper }))

	local original = { sweeper, catcher }
	local saved = SaveData.encode(6, 1, 1, "built", 1, original)
	sweeper.rotation = 2
	local loadedBuild = assert(decode(saved))
	assert(loadedBuild.builds[1].rotation == 1 and loadedBuild.credits == 6)
	assert(not SaveData.sameBuilds(loadedBuild.builds, original))
	assert(SaveData.sameBuilds(loadedBuild.builds, saved.builds))
	assert(not decode({ version = 3, credits = 1, toolLevel = 1, packLevel = 1, rebirths = 0, revision = "missing" }))

	local bin, stored, fired = Rules.transferDust(8, 30, 32)
	assert(bin == 6 and stored == 32 and fired == 2)
	local waiting, stillFull, stalled = Rules.transferDust(bin, stored, 32)
	assert(waiting == bin and stillFull == stored and stalled == 0)
	local left, cargo, collected = Rules.transferDust(stored, 20, 22)
	assert(left == 30 and cargo == 22 and Rules.sale(collected, Rules.Zones[2].dustValue) == 6)
	print("Moon Sweepers build pads, v3 saves, and capsule accounting: all assertions passed")
end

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

local MissionLayout = require("../src/client/MissionLayout")
local dockColumns, dockCell, dockContent, dockVisible = MissionLayout.dockGrid(156, true, 5)
assert(dockColumns == 2 and dockCell == 44 and dockContent == 150 and dockVisible == dockContent)
local _, _, _, scrollVisible = MissionLayout.dockGrid(139, true, 5)
assert(scrollVisible == 10 + 2 * 44 + 4)
local desktopColumns, desktopCell, desktopContent, desktopVisible = MissionLayout.dockGrid(400, false, 5)
assert(desktopColumns == 1 and desktopCell == 44 and desktopContent == desktopVisible)
assert(MissionLayout.overlaps(546, 64, 190, 52, 612, 63, 62, 44))
assert(MissionLayout.overlaps(546, 64, 190, 52, 678, 63, 62, 44))
assert(MissionLayout.overlaps(546, 64, 190, 52, 612, 111, 62, 44))
assert(not MissionLayout.overlaps(546, 64, 190, 52, 612, 116, 128, 44))
assert(not MissionLayout.overlaps(546, 64, 190, 52, 612, 63, 128, 0))
assert(MissionLayout.overlaps(1244, 95, 190, 52, 1320, 8, 118, 246))
assert(not MissionLayout.overlaps(1244, 95, 190, 52, 1320, 155, 118, 246))
for _, angle in {-180, -85, 0, 85, 180} do
	local center = MissionLayout.compassCenter(288, 132, angle)
	assert(center - 66 >= 8 and center + 66 <= 280)
end
assert(MissionLayout.compassCenter(288, 132, 0) == 144)
for _, size in {{570, 260}, {677, 280}, {780, 320}, {850, 355}, {390, 740}} do
	local width, height = size[1], size[2]
	for _, jumpSize in {70, 120} do
		local jump = {left = width - 190 - jumpSize / 2, right = width - 190 + jumpSize / 2,
			top = height - jumpSize - 24, bottom = height - 24}
		local right, bottomInset, sweepSize, autoRight, autoSize = MobileActionLayout.fit(width, height, jump.left)
		assert(right <= width - MissionLayout.DockWidth - MissionLayout.DockRight - MissionLayout.Margin)
		assert(autoRight - autoSize >= MissionLayout.Margin - 1 and right - sweepSize - autoRight == 32)
		assert(bottomInset >= 76)
		assert(right <= jump.left - 8)
	end
end
local galaxyX, galaxyBottom, galaxyWidth = MissionLayout.cargoPlacement(677, 280, 75, false, 237, 239, 474)
assert(galaxyWidth == 206 and galaxyX - galaxyWidth / 2 >= 245 and galaxyX + galaxyWidth / 2 <= 466)
assert(galaxyBottom < 280 - 66 and galaxyBottom - 27 >= 105)
print("Moon Sweepers safe dock, jump and cargo layout: all assertions passed")

do
	local function check(x, y, expectedX, expectedY, obstacles)
		local px, py, width, height, caption = MissionLayout.waypointPlacement(x, y, 0, 0, 600, 400, obstacles)
		assert(px == expectedX and py == expectedY and width == 166 and height == 72 and caption)
	end
	check(250, 150, 250, 224, {{200, 100, 100, 80}})
	check(250, 170, 250, 271, {{200, 100, 100, 80}, {200, 200, 100, 27}, {355, 10, 130, 340}})
	check(250, 150, 250, 150, {{200, 100, 0, 80}})
	check(590, 390, 509, 356, {})

	local width, height = 678, 281
	local statsScale = MobileActionLayout.statsScale(width, height, 9, 316)
	local dockWidth, dockRight = MissionLayout.DockWidth, MissionLayout.DockRight
	local _, _, _, dockHeight = MissionLayout.dockGrid(160, true, 5)
	local autoRight, bottomInset, _, _, autoSize = MobileActionLayout.fit(width, height)
	local cardTop = 20 + 62 + 39
	local pillX, pillBottom, pillWidth = MissionLayout.cargoPlacement(width, height, 75, false,
		9 + 316 * statsScale, cardTop + 175 * statsScale, autoRight - autoSize)
	local galaxyHud = {
		{9, cardTop, 316 * statsScale, 175 * statsScale},
		{width / 2 - 144, 5, 288, 39}, {width / 2 - 164, 51, 328, 62},
		{width - dockRight - dockWidth, 8, dockWidth, dockHeight},
		{pillX - pillWidth / 2, pillBottom - 27, pillWidth, 27},
		{width / 2 - 68, height - 66, 66, 58}, {width / 2 + 2, height - 66, 66, 58},
		{autoRight - autoSize, height - bottomInset - autoSize, autoSize, autoSize},
	}
	for _, p in {{270, 88}, {570, 127}} do
		local px, py, w, h, caption = MissionLayout.waypointPlacement(p[1], p[2], 0, 0, width, height, galaxyHud)
		assert(w == 124.5 and h == 54 and caption)
		assert(px ~= p[1] or py ~= p[2])
		assert(px - w / 2 >= 8 and px + w / 2 <= width - 8 and py - h / 2 >= 8 and py + h / 2 <= height - 8)
		for _, rect in galaxyHud do
			assert(not MissionLayout.overlaps(px - w / 2, py - h / 2, w, h, table.unpack(rect)))
		end
	end
	local _, _, compactWidth, _, compactCaption = MissionLayout.waypointPlacement(64, 32, 0, 0, 128, 64, {})
	assert(compactWidth == 166 * 0.6 and compactCaption)
	local _, _, arrowWidth, _, arrowCaption = MissionLayout.waypointPlacement(40, 35, 0, 0, 80, 70, {})
	assert(arrowWidth == 38 and not arrowCaption)
	local px, py, fallbackWidth, _, fallbackCaption = MissionLayout.waypointPlacement(50, 40, 0, 0, 150, 80,
		{{0, 0, 120, 80}, {0, 0, 110, 80}})
	assert(px == 131 and py == 40 and fallbackWidth == 38 and not fallbackCaption)
	local fullyCoveredX, fullyCoveredY = MissionLayout.waypointPlacement(50, 40, 0, 0, 150, 80, {{0, 0, 150, 80}})
	assert(fullyCoveredX ~= 50 or fullyCoveredY ~= 40)
end
print("Moon Sweepers waypoint and HUD avoidance: all assertions passed")

local ActionDockStyle = require("../src/client/ActionDockStyle")
local dockIcons = {}
for _, id in {"shop", "missions", "outfits", "camera", "moons"} do
	local image = ActionDockStyle.icons[id]
	assert(image:match("^rbxasset://textures/") and not dockIcons[image])
	dockIcons[image] = true
end
for _, cell in {{2, 60, 44}, {2, 62, 44}, {1, 118, 44}, {1, 128, 56}} do
	local columns, width, height = table.unpack(cell)
	local x, y, size, textX, textY, textWidth, textHeight = ActionDockStyle.content(columns, width, height)
	local faceHeight = height - ActionDockStyle.depth - 2
	assert(size > (if columns == 2 then 16 else 28))
	assert(x >= 0 and y >= 0 and x + size <= width - 2 and y + size <= faceHeight)
	assert(textX >= 0 and textY >= 0 and textX + textWidth <= width - 2 and textY + textHeight <= faceHeight)
	assert(not MissionLayout.overlaps(x, y, size, size, textX, textY, textWidth, textHeight))
end
print("Moon Sweepers action dock button visuals: all assertions passed")

local HudTextFit = require("../src/client/HudTextFit")
local function measureHudText(text, size)
	local width, lines = 0, 0
	for line in text:gmatch("[^\n]+") do
		width = math.max(width, utf8.len(line) * size * 0.6)
		lines += 1
	end
	return width, lines * size
end
local hammer, hammerSize = HudTextFit.fit("Build Hammer", 56, 48, 15, measureHudText)
assert(hammer == "Build\nHammer" and hammerSize == 15)
local brush, brushSize = HudTextFit.fit("Toothbrush", 56, 48, 15, measureHudText)
assert(brush == "Toothbrush" and brushSize < 15 and brushSize >= 9)
local sweep, sweepSize = HudTextFit.fit("HOLD TO SWEEP", 51, 42, 18, measureHudText)
local sweepWidth, sweepHeight = measureHudText(sweep, sweepSize)
assert(sweep:gsub("\n", " ") == "HOLD TO SWEEP" and sweepWidth <= 51 and sweepHeight <= 42)
for _, text in {"建造锤", "建造錘", "长按清扫", "長按清掃"} do
	local fitted = HudTextFit.fit(text, 51, 42, 18, measureHudText)
	assert(fitted == text)
end
print("Moon Sweepers mobile HUD captions: all assertions passed")

local function assertCaptionFits(caption, width, height, maxSize, minSize)
	local fitted, size = HudTextFit.fit(caption, width, height, maxSize, measureHudText)
	local measuredWidth, measuredHeight = measureHudText(fitted, size)
	assert(fitted:gsub("\n", " ") == caption and size >= minSize)
	assert(measuredWidth <= width and measuredHeight <= height)
end
for _, caption in {"Build Hammer", "Toothbrush", "建造锤", "建造錘"} do
	assertCaptionFits(caption, 60, 18, 12, 8)
end
for _, viewport in {{750, 381}, {677, 280}} do
	local _, _, sweepDiameter, _, autoDiameter = MobileActionLayout.fit(viewport[1], viewport[2])
	for _, caption in {"HOLD TO SWEEP", "长按清扫", "長按清掃"} do
		assertCaptionFits(caption, sweepDiameter * 0.8, sweepDiameter * 0.29, 16, 9)
	end
	for _, caption in {"AUTO OFF", "自动关闭", "自動關閉"} do
		assertCaptionFits(caption, autoDiameter * 0.82, autoDiameter * 0.42, 15, 9)
	end
end
print("Moon Sweepers compact tool and sweep captions: all assertions passed")

local StationApproach = require("../src/client/StationApproach")
assert(not StationApproach.inside(0, 10.85, 0, -4.6, 10, 4))
assert(not StationApproach.inside(0, 10.85, 0, -4.6, 0, 10.85))
assert(StationApproach.inside(0, 10.85, 0, -4.6, 0, 9))
assert(StationApproach.inside(0, 10.85, 0, -4.6, 5, 0))
assert(not StationApproach.inside(0, 10.85, 0, -4.6, 0, -9))
assert(StationApproach.inside(10.85, 0, -4.6, 0, 9, 1))
assert(StationApproach.inside(0, 0, 0, 0, 9, 1))
print("Moon Sweepers station doorway approach: all assertions passed")

local StationCard = require("../src/client/StationCard")
local toolPrompt = {KeyboardKeyCode = "F", GamepadKeyCode = "ButtonY"}
local dronePrompt = {KeyboardKeyCode = "R", GamepadKeyCode = "ButtonL1"}
assert(StationCard.holdKey(toolPrompt, false) == "F" and StationCard.holdKey(toolPrompt, true) == "ButtonY")
assert(StationCard.holdKey(dronePrompt, false) == "R" and StationCard.holdKey(dronePrompt, true) == "ButtonL1")
local function stationTranslate(source, ...)
	return string.format(source, ...)
end
local function stationText(key, params)
	if key == "hud.station.tool_details" then
		return ("%s: %d"):format(params.name, params.tiles)
	end
	assert(key == "hud.station.capacity_details")
	return ("%d → %d"):format(params.current, params.next)
end
local function station(id, cargo, tool, pack)
	return StationCard.get(id, Rules, cargo, tool, pack, stationTranslate, stationText)
end
local toolUpgrade = station("tools", 0, 1, 1)
assert(toolUpgrade.cost == ("%d CR"):format(Rules.Tools[2].cost))
assert(toolUpgrade.detail == ("%s: %d"):format(Rules.Tools[2].name, Rules.Tools[2].tiles))
local packUpgrade = station("storage", 0, 1, 1)
assert(packUpgrade.cost == ("%d CR"):format(Rules.Packs[2].cost))
assert(packUpgrade.detail == ("%d → %d"):format(Rules.Packs[1].capacity, Rules.Packs[2].capacity))
local maxTool, maxPack = station("tools", 0, #Rules.Tools, 1), station("storage", 0, 1, #Rules.Packs)
assert(maxTool.detail == "MAX LEVEL" and not maxTool.cost and maxPack.detail == "MAX LEVEL" and not maxPack.cost)
assert(station("depot", 0, 1, 1).detail == "Cargo empty")
assert(station("depot", 10, 1, 1).detail == "Convert cargo to credits" and not station("depot", 10, 1, 1).cost)
assert(station("drone", 0, 1, 1).detail == "Kestrel Mk I" and not station("drone", 0, 1, 1).cost)
for _, id in {"rebirth", "outfits", "dispatch"} do
	assert(not StationCard.supports(id) and not station(id, 0, 1, 1))
end
for _, size in {{570, 260}, {677, 280}, {780, 320}, {850, 355}, {390, 740}, {1280, 720}} do
	local width, height = size[1], size[2]
	local touch = width ~= 1280
	local scale = if touch then math.clamp(math.min(width / 480, height / 420), 0.72, 1) else 1
	local clearance = StationCard.clearance(touch)
	local dockLeft = width - MissionLayout.DockWidth - MissionLayout.DockRight - MissionLayout.Margin
	local bannerBottom = 12 + 93 * StationCard.bannerScale(height, clearance)
	local hudRight = (if touch then 9 else 14) + 316 * scale
	local hudBottom = bannerBottom + 8 + 175 * scale
	local jump = if touch then {left = width - 130, right = width - 60, top = height - 120, bottom = height - 50} else nil
	local x, bottom, cardWidth = StationCard.fit(width, height, touch, hudRight, hudBottom, dockLeft, jump)
	local top = bottom - StationCard.Height
	assert(cardWidth >= 176 and cardWidth <= 316 and x >= 12 and x + cardWidth <= dockLeft)
	assert(top >= bannerBottom + 8 - 0.001 and (top >= hudBottom + 8 or x >= hudRight + 8))
	assert(not jump or x + cardWidth <= jump.left - 8 or top >= jump.bottom + 8 or bottom <= jump.top - 8)
	assert(if touch then bottom <= height - 66 - 8 else bottom <= height - 100)
end
print("Moon Sweepers station card prices and safe layout: all assertions passed")

local tileSize = Rules.TileSize
local _, _, uncut = RegolithTrail.style(4, 4, tileSize, 0)
local partialWidth, partialDepth, partial = RegolithTrail.style(3, 4, tileSize, 0)
local width, depth, full = RegolithTrail.style(0, 4, tileSize, 0)
assert(uncut == 1 and partial < uncut and full < partial, "Trail darkens with actual dust removal")
assert(partialWidth < width and partialDepth < depth, "Partial sweeping leaves a narrower mark")
assert(width > tileSize and depth > tileSize, "Neighboring cleared cells can form a continuous stroke")
local u, v = RegolithTrail.topOffset(8, -16, 6)
assert(RegolithTrail.dustTransparency(4, 4) < RegolithTrail.dustTransparency(2, 4))
assert(RegolithTrail.dustTransparency(2, 4) < RegolithTrail.dustTransparency(0, 4))
assert(RegolithTrail.dustTransparency(4, 4) < 0.6 and RegolithTrail.dustTransparency(0, 4) == 1,
	"Dust has strong coverage and an exhausted tile exposes the ground completely")
assert(RegolithTrail.dustTransparency(0, 4) == 1)
assert(Rules.zoneCompletionReward(Rules.Zones[1]) == 20)
assert(Rules.zoneCompletionReward(Rules.Zones[2]) == 30)
assert(Rules.zoneCompletionReward(Rules.Zones[3]) == 50)
print("Moon Sweepers dust reveal and zone rewards: all assertions passed")
assert(u == 96 and v == 48, "A Roblox top face maps image axes to negative Z and positive X")
print("Moon Sweepers regolith trail: all assertions passed")

do
	assert(MoonSlots.key(42, 1) == "player_42", "Slot one reads the existing profile without copying it")
	assert(MoonSlots.key(42, 2) == "player_42_moon_2" and MoonSlots.key(42, 3) == "player_42_moon_3")
	assert(not MoonSlots.valid(0) and not MoonSlots.valid(4) and not MoonSlots.valid(1.5))
	assert(not MoonSlots.valid("2") and not MoonSlots.valid(0 / 0))
	assert(MoonSlots.roomCode(" ab23cdef ") == "AB23CDEF" and MoonSlots.roomCode("BAD!") == nil)
	local initial = { host = 42, serverId = "private-id", accessCode = "test-access-code", members = {} }
	local room = assert(MoonSlots.admit(initial, 42, 2, "host-ticket", false))
	assert(next(initial.members) == nil, "An admission does not mutate the prior record")
	assert(not MoonSlots.admit(room, 47, 2, "ticket", false), "Non-friends cannot join")
	for friend = 43, 45 do
		room = assert(MoonSlots.admit(room, friend, 3, "friend-" .. friend, true))
	end
	assert(not MoonSlots.admit(room, 46, 1, "ticket", true), "A fifth account cannot join")
	assert(MoonSlots.arrivalSlot(room, 42, "private-id", "host-ticket") == 2)
	assert(MoonSlots.arrivalSlot(room, 43, "private-id", "friend-43") == 3)
	assert(not MoonSlots.arrivalSlot(room, 44, "private-id", "friend-43"), "Tickets cannot be shared")
	assert(not MoonSlots.arrivalSlot(room, 42, "other-server", "host-ticket"), "Tickets are bound to a server")
	local rejoin = assert(MoonSlots.admit(room, 43, 1, "new-ticket", true))
	assert(not MoonSlots.arrivalSlot(rejoin, 43, "private-id", "friend-43"))
	assert(MoonSlots.arrivalSlot(rejoin, 43, "private-id", "new-ticket") == 1)
	print("Moon Sweepers moon slots and private party admissions: all assertions passed")
end
