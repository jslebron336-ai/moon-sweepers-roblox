local Rules = require("../src/shared/Rules")
local MissionLedger = require("../src/server/MissionLedger")
local SaveData = require("../src/server/SaveData")
local CameraConfig = require("../src/shared/CameraConfig")
local DepotSale = require("../src/server/DepotSale")
local SweepPattern = require("../src/shared/SweepPattern")
local CosmeticsConfig = require("../src/shared/CosmeticsConfig")
local CosmeticsReceipts = require("../src/server/CosmeticsReceipts")
local Passes = require("../src/shared/Passes")
local MoonPassReceipts = require("../src/server/MoonPassReceipts")
local DroneConfig = require("../src/shared/DroneConfig")
local FriendCache = require("../src/server/FriendCache")
local RegolithTrail = require("../src/shared/RegolithTrail")
local Strings = require("../src/shared/Strings")
local Onboarding = require("../src/shared/Onboarding")
local MoonSlots = require("../src/shared/MoonSlots")
local StationLayout = require("../src/shared/StationLayout")
local MobileActionLayout = require("../src/client/MobileActionLayout")
local DroneDeployNotice = require("../src/client/DroneDeployNotice")
local MoonAnalytics = require("../src/server/MoonAnalytics")
local UpgradeTree = require("../src/shared/UpgradeTree")
local MoonMapData = require("../src/shared/MoonMapData")
local LunarMeta = require("../src/shared/LunarMeta")
local LunarMetaStore = require("../src/server/LunarMetaStore")
local HotbarTools = require("../src/client/HotbarTools")
local Fleet = require("../src/shared/Fleet")
local Factory = require("../src/shared/Factory")
local FeatureFlags = require("../src/server/FeatureFlags")
local FleetFunding = require("../src/server/FleetFunding")
local FactoryControls = require("../src/client/FactoryControls")
local Guidance = require("../src/shared/ProgressionGuidance")
local MissionSettings = require("../src/shared/MissionSettings")
local HudNavigation = require("../src/shared/HudNavigation")
local MenuArt = require("../src/shared/MenuArtIds")
local Outpost = require("../src/shared/OutpostLayout")

do
	assert(Outpost.roomZ < Outpost.depotZ and Outpost.depotZ < Outpost.spawnZ and Outpost.spawnZ < Outpost.entryZ)
	assert(Outpost.entryZ - Outpost.depotZ <= Rules.DepotAutoSellRadius)
	assert(Outpost.roomSpacing > 2 * StationLayout.halfWidth)
	assert(Rules.Zones[2].gateX == -4 * Outpost.roomSpacing and Rules.Zones[3].gateX == 4 * Outpost.roomSpacing)
	assert(Outpost.fleetZ >= Outpost.entryZ and Outpost.fleetX < Rules.Zones[1].columns * Rules.TileSize / 2)
	assert(Outpost.factoryZ + Factory.Balance.cell / 2 < Outpost.rearZ)
	assert(Outpost.factoryZ - (Factory.Balance.rows + 0.5) * Factory.Balance.cell > Outpost.minZ)
	assert(Outpost.atAutomaticDepot(0, Outpost.spawnZ), "Walking straight in still sells")
	for _, x in { -5.4, 5.4 } do
		for z = Outpost.rearZ, Outpost.entryZ do
			assert(not Outpost.atAutomaticDepot(x, z), "Both through lanes bypass autosell")
		end
	end
	assert(not Outpost.atAutomaticDepot(0, Outpost.depotZ - 1), "Walking behind the receiver does not sell")
	local toolsX, terminalZ = -Outpost.roomSpacing, Outpost.roomZ + StationLayout.terminalZ
	for index = 2, 3 do
		local gateX = Rules.Zones[index].gateX
		local x, z = Outpost.airlockWaypoint(toolsX + 4, terminalZ, gateX, terminalZ)
		assert(x == toolsX and z == terminalZ, "Align with the Tools door before exiting")
		x, z = Outpost.airlockWaypoint(x, z, gateX, terminalZ)
		assert(x == toolsX and z > Outpost.roomZ + StationLayout.halfDepth, "Exit into the aisle")
		local aisleZ = z
		x, z = Outpost.airlockWaypoint(x, z, gateX, terminalZ)
		assert(x == gateX and z == aisleZ, "Stay in the aisle until aligned with the airlock")
		x, z = Outpost.airlockWaypoint(x, z, gateX, terminalZ)
		assert(x == gateX and z == terminalZ, "Then go through the airlock door")
	end
	local wings = {
		{ "Glacier", -4, 1 }, { "Archive", -2, 1 }, { "Tools", -1, 1 }, { "Backpack", 1, 1 },
		{ "Rebirth", 2, 1 }, { "Outfits", 3, 1 }, { "Ember", 4, 1 },
		{ "Drones", -2, -1 }, { "Factory Control", -1, -1 }, { "Fleet", 2, -1 },
	}
	local function assertDepotRoute(name, x, z)
		for _ = 1, 6 do
			if Outpost.atAutomaticDepot(x, z) then return end
			local nextX, nextZ = Outpost.depotWaypoint(x, z)
			assert((x == nextX) ~= (z == nextZ), name .. ": each waypoint advances along one aisle axis")
			for sample = 0, 100 do
				local t = sample / 100
				local sx, sz = x + (nextX - x) * t, z + (nextZ - z) * t
				for _, wing in wings do
					local direction = wing[3]
					local ox = math.abs(sx - wing[2] * Outpost.roomSpacing)
					local oz = (sz - (if direction == 1 then Outpost.roomZ else Outpost.depotZ)) * direction
					assert(oz > StationLayout.halfDepth + 1 or oz < -StationLayout.halfDepth - 1
						or ox > StationLayout.halfWidth + 1 or (ox < StationLayout.halfWidth - 0.5
							and oz > -StationLayout.halfDepth + 0.5
							and (oz < StationLayout.halfDepth - 0.5 or ox < 3.6)),
						name .. ": depot route clears " .. wing[1] .. " walls")
				end
				assert(math.abs(math.abs(sx) - 8.75) > 2.2 or math.abs(sz + 27.7) > 1.35, name .. ": clears shelves")
				assert(math.abs(math.abs(sx) - 11) > 4.25 or math.abs(sz + 21.8) > 1.675, name .. ": clears counters")
				assert(sx * sx + (sz - (Outpost.depotZ - 5.2)) ^ 2 > 4.6 ^ 2, name .. ": clears glass core")
				assert(math.abs(sx) > 3.5 or math.abs(sz - Outpost.depotZ) > 2.65, name .. ": clears receiver")
			end
			x, z = nextX, nextZ
		end
		assert(Outpost.atAutomaticDepot(x, z), name .. ": route ends in autosell range")
	end
	for _, wing in wings do
		local doorX = wing[2] * Outpost.roomSpacing
		local direction = wing[3]
		local centerZ = if direction == 1 then Outpost.roomZ else Outpost.depotZ
		local doorZ = centerZ + direction * StationLayout.halfDepth
		assertDepotRoute(wing[1] .. " just outside", doorX, doorZ + direction * 0.5)
		for _, offset in { -3, 0, 3 } do
			assertDepotRoute(wing[1] .. " just inside", doorX + offset, doorZ - direction * 1.25)
		end
	end
	for index = 2, 3 do
		assertDepotRoute(Rules.Zones[index].name .. " airlock return", Rules.Zones[index].gateX, Outpost.roomZ + 11)
	end
	assertDepotRoute("Hall beside depot (east)", 11, -7)
	assertDepotRoute("Hall beside depot (west)", -8.9, -7)
	for _, side in { -1, 1 } do
		assertDepotRoute("Hall between wings", side * 8.5, -38)
	end
	print("Moon Sweepers connected outpost layout: all assertions passed")
end

do
	assert(#MenuArt.tools == #Rules.Tools and #MenuArt.storage == #Rules.Packs and #MenuArt.zones == #Rules.Zones)
	assert(#MenuArt.classes == #LunarMeta.Balance.classes and #MenuArt.upgrades == #LunarMeta.Balance.upgrades)
	assert(#MenuArt.fleet == #Fleet.Balance.vehicles and #MenuArt.shop == 2)
	assert(MenuArt.intros.Archive and MenuArt.intros.Rebirth)
	for _, kind in Factory.Balance.order do assert(MenuArt.factory[kind], kind) end
	for _, kind in Rules.BuildOrder do assert(MenuArt.factory[kind], kind) end
	local seen = {}
	for _, group in MenuArt do
		for _, id in group do
			assert(type(id) == "number" and id > 0 and id % 1 == 0 and not seen[id])
			seen[id] = true
		end
	end
	print("Moon Sweepers menu art coverage: all assertions passed")
end

do
	assert(FeatureFlags.enabled(nil), "An unset flag must enable the feature in Studio and live")
	assert(FeatureFlags.enabled(true))
	assert(not FeatureFlags.enabled(false), "Explicit false must remain a kill switch")
	print("Moon Sweepers feature defaults and kill switches: all assertions passed")
end

do
	local balance = Factory.Balance
	local col, row = balance.portColumn, 2
	local nodes, owner = {}, {}
	local function add(kind, column, line, rotation, input, other)
		local build = { zone = 0, kind = kind, column = column, row = line, rotation = rotation }
		local node = { build = build, owner = other or owner, input = input or {},
			output = if balance.buildings[kind].recipe then {} else nil }
		assert(Factory.validBuild(build))
		nodes[Factory.key(column, line)] = node
		return node
	end

	local x, z = Factory.delta(col - 1, row)
	local snappedColumn, snappedRow = Factory.cell(x + 0.2, z - 0.2)
	assert(snappedColumn == col - 1 and snappedRow == row)
	local crusher = add("Crusher", col - 1, row, 1, { Dust = 4 })
	local press = add("Press", col, row, 2, { Dust = 2 })
	local belt = add("Belt", col, 1, 2)
	local farSolar = add("Solar3", balance.columns, balance.rows, 0)
	assert(#Factory.step(nodes, 0) == 0 and crusher.input.Dust == 4 and crusher.power == 0)
	local foreign = add("Solar3", col - 1, 1, 0, nil, {})
	assert(#Factory.step(nodes, 0) == 0 and crusher.power == 0 and foreign.power == 8)
	local solar = add("Solar3", col - 1, 1, 0)
	assert(Factory.step(nodes, 0)[1] == nil and crusher.output.Sand == 1 and solar.power == 6 and farSolar.power == 8)
	Factory.step(nodes, 1)
	assert(press.input.Sand == 1 and (belt.input.Sand or 0) == 0, "Production and transport each advance one step per tick")
	Factory.step(nodes, 2)
	assert(press.input.Sand == 2 and press.input.Dust == 2)
	Factory.step(nodes, 3)
	assert(press.output.Blocks == 1 and press.input.Dust == 0 and press.input.Sand == 0)
	assert(#Factory.step(nodes, 4) == 1 and belt.input.Blocks == 1)
	local delivery = Factory.step(nodes, 5)
	assert(#delivery == 1 and not delivery[1].to and delivery[1].material == "Blocks" and belt.input.Blocks == 0)
	assert(balance.values.Blocks > balance.values.Sand and balance.values.Sand > Rules.Zones[1].dustValue)

	table.clear(nodes)
	local splitter = add("Splitter", col, 3, 2, { Dust = 3 })
	local west, north, east = add("Belt", col - 1, 3, 2), add("Belt", col, 2, 2), add("Belt", col + 1, 3, 2)
	assert(#Factory.step(nodes, 0) == 2 and splitter.input.Dust == 1)
	Factory.step(nodes, 1)
	assert(west.input.Dust == 1 and north.input.Dust == 1 and east.input.Dust == 1)

	table.clear(nodes)
	add("Belt", col - 1, 2, 1, { Dust = 1 })
	add("Belt", col + 1, 2, 3, { Sand = 1 })
	local merger = add("Merger", col, 2, 2)
	local outlet = add("Belt", col, 1, 2)
	assert(#Factory.step(nodes, 0) == 2 and merger.input.Dust == 1 and merger.input.Sand == 1)
	assert(#Factory.step(nodes, 1) == 2 and outlet.input.Dust == 1 and outlet.input.Sand == 1)
	assert(#Factory.step(nodes, 2) == 2 and Factory.quantity(outlet.input) == 0)

	table.clear(nodes)
	local secondOwner = {}
	local firstOutlet = add("Belt", col, 1, 2, { Dust = 1 })
	local secondOutlet = add("Belt", col + 1, 1, 2, { Blocks = 1 }, secondOwner)
	local thirdBelt = add("Belt", col + 2, 1, 0, { Sand = 1 }, secondOwner)
	local exports = Factory.step(nodes, 0)
	assert(#exports == 2 and exports[1].portColumn == col and exports[2].portColumn == col + 1)
	assert(exports[1].from == firstOutlet and exports[1].from.owner == owner and exports[1].material == "Dust")
	assert(exports[2].from == secondOutlet and exports[2].from.owner == secondOwner and exports[2].material == "Blocks")
	assert(thirdBelt.input.Sand == 1, "A belt pointing away from the shared lane cannot export")

	for _, outputBlocked in { false, true } do
		table.clear(nodes)
		local panel = add("Solar2", col, 1, 0)
		local nonProducing = add("Crusher", col - 1, 2, 3, if outputBlocked then { Dust = 2 } else {})
		if outputBlocked then nonProducing.output.Sand = balance.buildings.Crusher.output end
		local working = add("Press", col, 2, 1, { Dust = 2, Sand = 2 })
		Factory.step(nodes, 0)
		assert(working.made == 1 and working.power == 4 and panel.power == 0 and nonProducing.made == 0)
	end

	local stock = {}
	local oldPress = add("Press", col, 2, 2, { Dust = 3, Sand = 2 })
	oldPress.output.Blocks = balance.buildings.Press.output
	assert(Factory.salvage(stock, oldPress))
	assert(Factory.salvage(stock, oldPress))
	local otherPress = add("Press", col + 1, 2, 2, nil, secondOwner)
	Factory.restoreCargo({}, otherPress)
	assert(Factory.quantity(otherPress.input) + Factory.quantity(otherPress.output) == 0)
	local rebuilt = add("Press", col, 2, 2)
	Factory.restoreCargo(stock, rebuilt)
	assert(rebuilt.input.Dust == 6 and rebuilt.input.Sand == 4 and rebuilt.output.Blocks == balance.buildings.Press.output)
	local rebuiltAgain = add("Press", col - 1, 2, 2)
	Factory.restoreCargo(stock, rebuiltAgain)
	assert(Factory.quantity(rebuiltAgain.input) == 0 and rebuiltAgain.output.Blocks == balance.buildings.Press.output and not stock.Press)
	assert(not Factory.salvage(stock, add("Belt", col, 1, 2)))

	local saved = SaveData.encode(0, 1, 1, "factory", 0, { crusher.build, press.build, solar.build })
	assert(SaveData.sameBuilds(assert(SaveData.decode(saved, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds)).builds, saved.builds))
	assert(not Rules.validSavedBuilds({ crusher.build, crusher.build }))
	assert(not Factory.validBuild({ zone = 0, kind = "Belt", column = col, row = 0, rotation = 2 }))
	local zh = Strings.forLocale("zh-cn")
	for _, kind in balance.order do
		local name = balance.buildings[kind].name
		assert(zh(name) ~= name)
	end
	print("Moon Sweepers factory snap, routing, solar power, refinery, and layout saves: all assertions passed")
end

do
	local build = { kind = "Press", zone = 0, column = 2, row = 3, rotation = 1,
		cargo = { input = { Dust = 4, Sand = 2 }, output = { Blocks = 3 } } }
	local salvaged = { Press = { input = { Dust = 12 }, output = { Blocks = 9 } } }
	local pending = SaveData.encode(0, 1, 1, "cargo", 0, { build }, nil, false, 0, salvaged)
	build.cargo.input.Dust = 5
	salvaged.Press.output.Blocks = 0
	assert(not SaveData.sameBuilds(pending.builds, { build }))
	assert(not SaveData.sameSalvage(pending.factorySalvage, salvaged))
	local rejoined = assert(SaveData.decode(pending, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds))
	local copied = SaveData.copyBuild(rejoined.builds[1])
	assert(copied.cargo.input.Dust == 4 and copied.cargo.input.Sand == 2 and copied.cargo.output.Blocks == 3)
	local stock = Factory.copySalvage(rejoined.factorySalvage)
	local node = { build = copied, input = copied.cargo.input, output = copied.cargo.output }
	Factory.restoreCargo(stock, node)
	assert(node.input.Dust == 6 and node.output.Blocks == 8 and stock.Press.output.Blocks == 4)
	assert(rejoined.builds[1].cargo.output.Blocks == 3 and rejoined.factorySalvage.Press.output.Blocks == 9)

	local owner, oldModel, newModel = {}, {}, {}
	node.owner, node.model = owner, newModel
	assert(not Factory.canEdit(node, owner, oldModel), "A stale edit must not affect a replacement at the same cell")
	assert(not Factory.canEdit(node, {}, newModel) and not Factory.canEdit(nil, owner, newModel))
	assert(Factory.canEdit(node, owner, newModel))
	local keys = FactoryControls.gamepad
	assert(keys.Grid == "DPadUp" and keys.Place == "ButtonR2" and keys.Switch ~= keys.Rotate and keys.Rotate ~= keys.Remove)
	assert(FactoryControls.isGamepad("Gamepad1") and not FactoryControls.isGamepad("MouseMovement"))
	print("Moon Sweepers factory cargo on rejoin, stale edit targets, and controller bindings: all assertions passed")
end

do
	local push, rover = table.unpack(Fleet.Balance.vehicles)
	assert(Fleet.contribution(80, 0, push.price) == Fleet.Balance.contribution)
	assert(Fleet.contribution(13, 50, push.price) == 13)
	assert(Fleet.contribution(80, push.price - 8, push.price) == 8)
	assert(Fleet.contribution(80, push.price, push.price) == 0)
	assert(Fleet.contribution(0, 0, push.price) == 0)
	assert(Fleet.status(push.price - 1, push.price) == "Funding")
	assert(Fleet.status(push.price, push.price) == "Parked")
	assert(Fleet.status(push.price, push.price, "Pilot") == "Driving")
	assert(Fleet.containsTile(push.width, push.depth, push.width / 2, -push.depth / 2))
	assert(not Fleet.containsTile(push.width, push.depth, -push.width / 2 - 0.1, 0))
	assert(not Fleet.containsTile(push.width, push.depth, 0, push.depth / 2 + 0.1))
	assert(rover.width > push.width and rover.hopper > push.hopper and rover.speed > push.speed)
	local reverse, right = Fleet.inputs(-1, 1)
	assert(reverse == -1 and right == 1)
	assert(Fleet.inputs(1, 0 / 0) == nil and Fleet.inputs("1", 0) == nil)
	local zh = Strings.forLocale("zh-cn")
	assert(zh(push.name) ~= push.name and zh(rover.name) ~= rover.name and zh("Parked") ~= "Parked")
	print("Moon Sweepers fleet funding, sweep footprints and drive input: all assertions passed")
end

do
	local first, second = { credits = { Value = 105 } }, { credits = { Value = 70 } }
	local bay = { funded = 0, reservations = {} }
	assert(FleetFunding.reserve(bay, first, 50, 90))
	first.traveling = true
	assert(not FleetFunding.reserve(bay, second, 40, 90), "An in-flight travel save must not race a completed bay debit")
	assert(bay.funded == 50 and FleetFunding.savedCredits(first) == 105)
	first.traveling = nil
	assert(FleetFunding.reserve(bay, second, 30, 90), "A rejected trip leaves the original contribution in place")
	assert(bay.funded == 80 and first.credits.Value == 55)
	assert(FleetFunding.savedCredits(first) == 105 and FleetFunding.savedCredits(second) == 70,
		"An unfinished bay must not reduce a restart snapshot")
	FleetFunding.cancel(first, function(changed) assert(changed == bay and changed.funded == 30) end)
	FleetFunding.cancel(first, function() error("Double refund") end)
	assert(first.credits.Value == 105 and bay.reservations[first] == nil)
	assert(FleetFunding.reserve(bay, first, 50, 90))
	assert(FleetFunding.reserve(bay, second, 10, 90))
	local settled = {}
	FleetFunding.commit(bay, function(state, amount) settled[state] = amount end)
	assert(settled[first] == 50 and settled[second] == 40)
	assert(FleetFunding.savedCredits(first) == 55 and FleetFunding.savedCredits(second) == 30)
	FleetFunding.cancel(second, function() error("Completed funding cannot be refunded") end)
	assert(second.credits.Value == 30 and bay.funded == 90)
	print("Moon Sweepers incomplete fleet funding survives a restart without charging contributors: all assertions passed")
end

do
	local profile = LunarMeta.normalize(nil)
	local balance = LunarMeta.Balance
	assert(#balance.upgrades == 8 and #balance.classes == 10)
	for _, upgrade in balance.upgrades do
		assert(#upgrade.costs == 4 and LunarMeta.effect(profile, upgrade.stat) == 0)
	end
	LunarMeta.credit(profile, "first moon", 16)
	LunarMeta.credit(profile, "first moon", 16)
	LunarMeta.credit(profile, "first moon", 10)
	LunarMeta.transact(profile, "unlock", "", 2)
	LunarMeta.transact(profile, "equip", "", 1)
	assert(profile.shards == 16 and profile.unlocked == 0 and profile.equipped == 0)
	LunarMeta.transact(profile, "unlock", "", 1)
	LunarMeta.transact(profile, "unlock", "", 1)
	assert(profile.shards == 4 and profile.unlocked == 1 and profile.equipped == 1)
	assert(LunarMeta.capacity(Rules.Packs[1].capacity, LunarMeta.effect(profile, "capacity")) == 23)
	LunarMeta.transact(profile, "upgrade", "capacity", 1)
	assert(profile.levels.capacity == nil and profile.shards == 4)
	LunarMeta.credit(profile, "second moon", 90)
	LunarMeta.transact(profile, "upgrade", "capacity", 2)
	LunarMeta.transact(profile, "upgrade", "capacity", 1)
	assert(profile.shards == 64 and profile.levels.capacity == 1)
	assert(LunarMeta.capacity(22, LunarMeta.effect(profile, "capacity")) == 25)
	LunarMeta.transact(profile, "unlock", "", 2)
	assert(profile.equipped == 2 and LunarMeta.effect(profile, "speed") == 5 and LunarMeta.effect(profile, "capacity") == 10)
	LunarMeta.transact(profile, "equip", "", 1)
	assert(profile.shards == 40 and LunarMeta.effect(profile, "capacity") == 15)
	LunarMeta.transact(profile, "equip", "", 0)
	assert(profile.unlocked == 2 and LunarMeta.effect(profile, "capacity") == 10)
	local tool = LunarMeta.tool(Rules.Tools[6], 10, 2)
	assert(tool.reach == Rules.Tools[6].reach * 1.1 and tool.spread == Rules.Tools[6].spread * 1.1 and tool.tiles == 19)
	assert(LunarMeta.tool(Rules.Tools[6]) == Rules.Tools[6])
	local chinese = Strings.forLocale("zh-cn")
	for _, upgrade in balance.upgrades do
		assert(chinese(upgrade.name) ~= upgrade.name)
		assert(LunarMeta.effectText(chinese, upgrade.stat, upgrade.step) ~= string.format(upgrade.format, upgrade.step))
	end
	for _, class in balance.classes do assert(chinese(class.title) ~= class.title) end
	print("Moon Sweepers Lunar Shards and deterministic class progression: all assertions passed")
end

do
	local function fixture()
		local record, calls, serial = nil, 0, 0
		local failures, delays = {}, {}
		local function snapshot()
			if not record then return nil end
			local copy = table.clone(record)
			copy.sessions, copy.levels = table.clone(record.sessions), table.clone(record.levels)
			return copy
		end
		local store = {
			GetAsync = function()
				if failures.load then error("read unavailable") end
				return snapshot()
			end,
			UpdateAsync = function(_, _, transform)
				calls += 1
				if failures[calls] == "before" then error("throttled before commit") end
				record = transform(snapshot())
				if failures[calls] == "after" then error("response lost after commit") end
				return snapshot()
			end,
		}
		local meta = LunarMetaStore.create(LunarMeta, store, function()
			serial += 1
			return tostring(serial)
		end, function(seconds) table.insert(delays, seconds) end)
		return meta, failures, delays, function() return calls end
	end

	local player = { UserId = 7 }
	local meta, failures, delays, calls = fixture()
	local session = meta.load(player)
	session.earned = 5
	assert(meta.flush(session))
	session.earned = 12
	failures[2], failures[3] = "before", "after"
	assert(meta.close(session))
	local reloaded = meta.load(player).record
	assert(reloaded.shards == 12 and reloaded.tiles == 12 and reloaded.sessions[session.id] == nil)
	assert(calls() == 5 and #delays == 2 and delays[1] == 1 and delays[2] == 2)
	assert(meta.close(session) and calls() == 5)

	meta, failures, delays, calls = fixture()
	session = meta.load(player)
	session.earned = 12
	failures[1], failures[2], failures[3] = "after", "before", "before"
	assert(not meta.close(session))
	assert(calls() == 3 and #delays == 2 and not session.busy and session.saved == 0)
	reloaded = meta.load(player).record
	assert(reloaded.shards == 12 and reloaded.tiles == 12 and reloaded.sessions[session.id] == 12)

	meta, failures, delays, calls = fixture()
	session = meta.load(player)
	session.earned = 12
	failures[2] = "before"
	assert(meta.close(session))
	reloaded = meta.load(player).record
	assert(calls() == 2 and #delays == 0 and reloaded.shards == 12 and reloaded.sessions[session.id] == 12)
	print("Moon Sweepers Lunar Shards exit retries and ambiguous writes: all assertions passed")

	meta, failures, delays, calls = fixture()
	session = meta.load(player)
	session.earned = 50
	assert(meta.close(session))
	failures.load = true
	session = meta.load(player)
	assert(session.record == nil and not meta.flush(session, "unlock", "", 1))
	session.earned = 7
	failures[3] = "after"
	assert(meta.close(session), "Final save must retry buffered awards even when the Archive never loaded")
	failures.load = false
	assert(meta.load(player).record.shards == 57)
	failures.load = true
	session = meta.load(player)
	assert(not meta.flush(session) and not session.record)
	failures.load = false
	assert(meta.flush(session) and session.record.shards == 57)
	print("Moon Sweepers Lunar Shards buffered during Archive load failures: all assertions passed")
end

do
	local function signal()
		local listeners = {}
		return {
			Connect = function(_, callback)
				listeners[callback] = true
				return { Disconnect = function() listeners[callback] = nil end }
			end,
			fire = function(_, child)
				for callback in listeners do callback(child) end
			end,
		}
	end
	local function instance(class, children, attribute)
		return {
			IsA = function(_, name) return class == name end,
			GetChildren = function() return children end,
			GetAttribute = function(_, name) return attribute == name end,
			ChildAdded = signal(), ChildRemoved = signal(),
		}
	end
	local sweeper = instance("Tool", {}, "MoonSweeper")
	local stale = instance("Tool", {}, "MoonSweeper")
	local hammer = instance("Tool", {}, "MoonBuildHammer")
	local old = instance("Backpack", { stale })
	local children = {}
	local replacement = instance("Backpack", children)
	local characterChildren = {}
	local player = instance("Player", {})
	player.Character = instance("Model", {})
	player.CharacterAdded, player.CharacterRemoving = signal(), signal()
	local backpack = old
	player.FindFirstChildOfClass = function(_, class)
		assert(class == "Backpack")
		return backpack
	end
	local shown, updates
	updates = 0
	HotbarTools.watch(player, function()
		shown = HotbarTools.find(player, "MoonSweeper")
		updates += 1
	end)
	assert(shown == stale)
	backpack = nil
	player.ChildRemoved:fire(old)
	assert(shown == nil)
	local detached = updates
	old.ChildAdded:fire(stale)
	assert(updates == detached)
	player.Character = instance("Model", characterChildren)
	player.CharacterAdded:fire(player.Character)
	backpack = replacement
	player.ChildAdded:fire(replacement)
	children[1], sweeper.Parent = sweeper, backpack
	replacement.ChildAdded:fire(sweeper)
	assert(shown == sweeper and HotbarTools.cycle(player) == "MoonSweeper")
	children[1], hammer.Parent = hammer, backpack
	characterChildren[1], sweeper.Parent = sweeper, player.Character
	player.Character.ChildAdded:fire(sweeper)
	assert(shown == sweeper and HotbarTools.cycle(player) == "MoonBuildHammer")
	children[1], sweeper.Parent = sweeper, backpack
	characterChildren[1], hammer.Parent = hammer, player.Character
	assert(HotbarTools.cycle(player) == "MoonSweeper")
	print("Moon Sweepers respawn hotbar and controller cycling: all assertions passed")
end

do
	local origin = { X = 0, Z = 0 }
	local near = { remaining = 0, original = 3, position = origin }
	local nextTile = { remaining = 1, original = 3, position = { X = 8, Z = 0 } }
	local far = { remaining = 3, original = 3, position = { X = 0, Z = 16 } }
	local tiles = { near, far, nextTile }
	assert(Onboarding.dirtyTile(tiles, origin) == nextTile)
	nextTile.remaining = 0
	assert(Onboarding.dirtyTile(tiles, nextTile.position) == far)
	far.remaining = 0
	assert(Onboarding.dirtyTile(tiles, far.position) == nil)
	near.remaining = near.original
	assert(Onboarding.dirtyTile(tiles, origin) == near)
	print("Moon Sweepers live dirty-tile waypoint selection: all assertions passed")
end

do
	local rows = {
		tools = { level = { Value = 1 }, tiers = Rules.Tools },
		storage = { level = { Value = 2 }, tiers = Rules.Packs },
	}
	local row, tier = UpgradeTree.openSelection(rows, "Build", rows.storage, 3)
	assert(row == rows.storage and tier == 3)
	row, tier = UpgradeTree.openSelection(rows, "Build")
	assert(row == rows.tools and tier == 2)
	row, tier = UpgradeTree.openSelection(rows, "Backpack")
	assert(row == rows.storage and tier == 3)
	assert(UpgradeTree.state(2, 2) == "Owned")
	assert(UpgradeTree.state(2, 3) == "Available")
	assert(UpgradeTree.state(2, 4) == "Locked")
	assert(UpgradeTree.price(2, 1, Rules.Packs[2].cost, Rules.EarlyLoop.freePackLevel, true) == 0)
	assert(UpgradeTree.price(2, 1, Rules.Packs[2].cost, Rules.EarlyLoop.freePackLevel, false) == Rules.Packs[2].cost)
	assert(UpgradeTree.price(3, 1, Rules.Packs[3].cost, Rules.EarlyLoop.freePackLevel, true) == Rules.Packs[3].cost)
	local pack = UpgradeTree.comparison(Rules, "storage", 2)[1]
	assert(string.format(table.unpack(pack)) == "Capacity  2.20 → 4.00 KG")
	local tool = UpgradeTree.comparison(Rules, "tools", 6, SweepPattern.previewBox)
	assert(tool[1][2] == Rules.Tools[5].reach and tool[1][3] == Rules.Tools[6].reach)
	assert(tool[2][2] == Rules.Tools[5].tiles and tool[2][3] == Rules.Tools[6].tiles)
	assert(tool[3][2] == 0 and tool[3][3] == Rules.Tools[6].speedBonus)
	assert(tool[4][3] == SweepPattern.previewBox(Rules.Tools[6].pattern, Rules.Tools[6].reach,
		Rules.Tools[6].spread, Rules.Tools[6].tiles, Rules.TileSize))
	assert(UpgradeTree.comparison(Rules, "tools", 7, SweepPattern.previewBox)[3][3] == 0)
	assert(Strings.forLocale("zh-cn")("Buy · %d CR", 40) == "购买 · 40 信用点")
	print("Moon Sweepers upgrade tree comparisons and prerequisites: all assertions passed")
end

do
	assert(#UpgradeTree.specialties == 5)
	local levels = UpgradeTree.levels({ width = 5, power = 3, speed = 5, tileBonus = 5, payout = 5 })
	for _, branch in UpgradeTree.specialties do
		local tier, remaining, cost = UpgradeTree.purchase(branch.id, 1, 1, 180)
		assert(tier == 2 and remaining == 120 and cost == 60)
		assert(not UpgradeTree.purchase(branch.id, 1, 1, 59))
		assert(not UpgradeTree.purchase(branch.id, 2, 1, 10000))
		assert(not UpgradeTree.purchase(branch.id, 5, 5, 10000))
		local comparison = UpgradeTree.comparison(Rules, branch.id, 2, SweepPattern.previewBox)[1]
		assert(comparison[2] == 0 and comparison[3] == branch.step)
		assert(Strings.forLocale("zh-cn")(branch.name) ~= branch.name and MenuArt.upgrades[branch.art])
	end
	assert(not UpgradeTree.purchase("invalid", 1, 1, 10000))
	assert(UpgradeTree.bonus("width", levels.width) == 40)
	assert(UpgradeTree.bonus("power", levels.power) == 2)
	assert(UpgradeTree.bonus("speed", levels.speed) == 20)
	assert(math.abs(16 * UpgradeTree.walkSpeedFactor(2, 0, Passes.multiplier("legs")) - 25.2) < 1e-8)
	assert(math.abs(16 * UpgradeTree.walkSpeedFactor(levels.speed, 10, Passes.multiplier("legs")) - 31.2) < 1e-8)
	assert(UpgradeTree.bonus("tileBonus", levels.tileBonus) == 4)
	assert(UpgradeTree.bonus("payout", levels.payout) == 20)
	assert(not SweepPattern.score("Strip", 20, 5, 6, 10, 0, 1, 0, 20))
	assert(SweepPattern.score("Strip", 20, 5, 6, 10, 0, 1, 0, 20, 1.4))
	assert(not SweepPattern.score("Strip", 20, 5, 0, 21, 0, 1, 0, 20, 1.4), "Wider head does not increase forward reach")
	local saved = SaveData.encode(200, 3, 4, "run-upgrades", nil, nil, nil, nil, nil, nil, nil, nil, 2, levels)
	local restored = assert(SaveData.decode(saved, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds))
	assert(UpgradeTree.same(restored.runUpgrades, levels) and restored.packLevel == 4)
	assert(restored.moonEpoch == 2)
	saved.version = 6
	local legacy = assert(SaveData.decode(saved, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds))
	assert(legacy.moonEpoch == 2 and legacy.runUpgrades.speed == 1)
	levels.width = 6
	assert(restored.runUpgrades.width == 5 and UpgradeTree.levels(levels).width == 1)
	print("Moon Sweepers in-run upgrade purchases, effects and persistence: all assertions passed")
end

do
	local states = MoonMapData.encode({ { original = 4, remaining = 4 }, { original = 4, remaining = 1 },
		{ original = 3, remaining = 0 } })
	assert(states == "012")
	local clean, partial, dirty = MoonMapData.counts(states)
	assert(clean == 1 and partial == 1 and dirty == 1)
	for i, zone in Rules.Zones do
		local x, z = MoonMapData.cellPosition(zone, Rules.TileSize, zone.columns * zone.rows)
		local expectedX, expectedZ = Rules.buildPosition(i, zone.columns, zone.rows)
		assert(x == expectedX and z == expectedZ)
	end
	local u, v = MoonMapData.project(10, 15, 0, 5, 20, 25)
	assert(u == 0.5 and v == 0.5)
	assert(not MoonMapData.project(22, 15, 0, 5, 20, 25))
	local shortScale = MoonMapData.scale(794, 51, 152, 166, Rules.TileSize)
	assert(shortScale * Rules.TileSize - 1 >= 2 and shortScale * 166 > 51)
	assert(MoonMapData.scale(670, 318, 152, 166, Rules.TileSize) == 304 / 166)
	assert(MoonMapData.sameCrew("moon", "moon") and not MoonMapData.sameCrew("moon", nil))
	assert(not MoonMapData.sameCrew(nil, nil) and not MoonMapData.sameCrew("moon", "other"))
	assert(Strings.forLocale("zh-cn")("%d clean · %d dusty", 1, 2) == "1 已清扫 · 2 待清扫")
	for _, zone in Rules.Zones do
		assert(Strings.forLocale("zh-cn")(zone.name) ~= zone.name)
	end
	local x, y = MobileActionLayout.mapPosition(375)
	assert(x > 122 and x + 36 < 375 - 113 and y == MobileActionLayout.narrowHudTop)
	x, y = MobileActionLayout.mapPosition(540)
	assert(x > (540 + 328) / 2 and y + 36 < 105)
	print("Moon Sweepers map grid and crew filtering: all assertions passed")
end

do
	local note = { Text = "", TextColor3 = "muted" }
	local _, reason = DroneConfig.purchase(DroneConfig.Price - 1, false)
	DroneDeployNotice.showError(note, reason, function(r, g, b)
		return string.format("%d,%d,%d", r, g, b)
	end)
	assert(note.Text == "NEED 1 MORE CR" and note.TextColor3 == "255,187,111")
	print("Moon Sweepers drone deployment error notice: all assertions passed")
end
do
	local logged = {}
	local observe = MoonAnalytics.funnel(function(step, name)
		assert(step == #logged + 1)
		table.insert(logged, name)
	end)
	observe(1)
	observe(5)
	observe(6)
	local saved = observe(3)
	assert(#logged == 1 and logged[1] == "Ready")
	local profile = SaveData.encode(0, 1, 1, "funnel", 0, nil, nil, false, saved)
	local decoded = SaveData.decode(profile, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds)
	assert(decoded and decoded.onboardingMilestones == saved)
	observe(2)
	observe(2)
	assert(#logged == 3 and logged[3] == "First sale")
	observe(4)
	observe(5)
	assert(#logged == 6 and logged[5] == "First robot" and logged[6] == "Zone 2 unlocked")
	local resumed = {}
	local resume = MoonAnalytics.funnel(function(_, name)
		table.insert(resumed, name)
	end, decoded.onboardingMilestones)
	resume(2)
	resume(4)
	assert(#resumed == 6 and resumed[5] == "First robot")
	print("Moon Sweepers analytics funnel ordering: all assertions passed")
end

do
	assert(StationLayout.inside(0, 0, 4))
	assert(not StationLayout.inside(7.1, 0, 0), "No terminal activation through side walls")
	assert(not StationLayout.inside(0, 0, -3), "No terminal activation through the rear wall")
	assert(not StationLayout.inside(0, 0, 12.2), "No terminal activation outside the entrance")
	assert(not StationLayout.inside(0, 5.6, 0), "No terminal activation from the roof")
	local radius = StationLayout.activationDistance + 1
	assert(StationLayout.inReach(0, 0, 5, radius))
	assert(not StationLayout.inReach(0, 0, -5, radius), "Prompt range alone must not enable Buy behind the wall")
	assert(not StationLayout.inReach(0, 0, 10, radius), "Being inside is not enough out of terminal range")
	print("Moon Sweepers indoor service boundaries: all assertions passed")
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
		local statsScale = MobileActionLayout.statsScale(width, height, 9, 316)
		assert(math.round(9 + 316 * statsScale) <= dockLeft - 12)
		local stackClearance = MobileActionLayout.promptClearance(width, 206, bottom, sweepRight, sweepSize, autoRight, autoSize)
		for _, button in { { sweepRight, sweepSize }, { autoRight, autoSize } } do
			assert(width / 2 + 103 <= button[1] - button[2] or width / 2 - 103 >= button[1]
				or stackClearance >= bottom + button[2] + 8)
		end
		local center, hammerWidth = MobileActionLayout.hammerRow(width)
		assert(center - hammerWidth / 2 >= 8 and center + hammerWidth / 2 <= dockLeft - 12)
		assert(hammerWidth / 3 - 4 >= 44 and MobileActionLayout.hammerBottom >= 76)
		assert(MobileActionLayout.promptClearance(width, 206, bottom, 0, 0, 0, 0, true)
			>= MobileActionLayout.hammerBottom + MobileActionLayout.hammerHeight + 8)
	end
	for _, size in { { 568, 280 }, { 430, 220 }, { 500, 237 }, { 440, 220 } } do
		local width, height = table.unpack(size)
		local jumpLeft = width - 163
		for _, hasStation in { true, false } do
			for _, full in { true, false } do
				local layout = MobileActionLayout.landscape(width, height, jumpLeft, hasStation, full)
				local headerLeft, headerRight = layout.center - 164 * layout.headerScale, layout.center + 164 * layout.headerScale
				local objectiveBottom = layout.objectiveY + 34 * layout.headerScale
				local trayTop = layout.trayBottom
				assert(layout.headerScale >= 0.65 and headerLeft >= layout.dock.x + layout.dock.width + 7.999)
				assert(headerRight <= layout.map.x - 30 and 5 + 51 * layout.headerScale < layout.objectiveY)
				if hasStation then
					assert(layout.actionWidth >= 96 and layout.actionX - layout.actionWidth / 2 >= layout.dock.x + layout.dock.width + 7.999)
					trayTop = math.min(trayTop, layout.trayBottom - 42 * layout.actionWidth / 184)
				end
				if full then
					assert(layout.cargoWidth >= 110 and layout.cargoX + layout.cargoWidth / 2 <= layout.map.x - 30)
					trayTop = math.min(trayTop, layout.trayBottom - MobileActionLayout.cargoPillHeight)
				end
				if hasStation and full then
					assert(layout.actionX + layout.actionWidth / 2 + 5.999 <= layout.cargoX - layout.cargoWidth / 2)
				end
				assert(trayTop >= objectiveBottom + 5.999 and layout.trayBottom < height)
				assert(layout.rightEdge <= jumpLeft - 12 and layout.autoRight - layout.autoSize >= 8)
				assert(math.min(layout.sweepSize, layout.autoSize) >= 38)
				assert(layout.trayBottom + 8 <= height - layout.bottom - math.max(layout.sweepSize, layout.autoSize, MobileActionLayout.hammerHeight))
				assert(layout.bottom >= MobileActionLayout.hotbarBottom + MobileActionLayout.hotbarHeight * MobileActionLayout.shortHotbarScale + 4)
				local factory, toast = layout.factory, layout.toast
				assert(factory.y >= layout.trayBottom + 2.999 and factory.x + factory.width < toast.x)
				assert(toast.y + toast.height + 3.999 <= height - layout.bottom - math.max(layout.autoSize, layout.sweepSize))
				assert(factory.height >= 3 * MobileActionLayout.factoryLineHeight)
				assert(factory.y + factory.height + 1.999 <= height - layout.bottom - MobileActionLayout.hammerHeight)
				assert(toast.y + toast.height < height - MobileActionLayout.hotbarBottom
					- MobileActionLayout.hotbarHeight * MobileActionLayout.shortHotbarScale)
			end
		end
	end
	assert(not MobileActionLayout.shortLandscape(430, 800))
	assert(MobileActionLayout.promptClearance(830, 184, 76, 610, 88, 490, 63) == 147)
	assert(MobileActionLayout.promptClearance(830, 184, 76, 610, 88, 490, 0) == 75)
	assert(MobileActionLayout.promptClearance(1180, 184, 76, 1010, 92, 886, 66) == 75)
	for _, height in { 600, 667 } do
		local width = 375
		local right, bottom, sweepSize, autoRight, autoSize = MobileActionLayout.fit(width, height, width - 163)
		local clearance = MobileActionLayout.promptClearance(width, 206, bottom, right, sweepSize, autoRight, autoSize)
		local x, stackWidth = MobileActionLayout.promptStack(width, height, clearance, true, true, 1, 206)
		assert(x - stackWidth / 2 >= 10 + 151 + 8, "Full cargo pill and action must clear the deployed drone label")
		assert(x + stackWidth / 2 <= width - 10)
		local shifted = MobileActionLayout.promptClearance(width, stackWidth, bottom, right, sweepSize, autoRight, autoSize, false, x)
		assert(shifted >= bottom + sweepSize + 8 or x - stackWidth / 2 >= right)
	end
	for _, width in { 320, 414, 568, 896, 1180, 1366 } do
		local columns, iconSize, dockTop = MobileActionLayout.launcher(width)
		local dockBottom = dockTop + 49 + (4 / columns - 1) * (iconSize + 5) + iconSize
		assert(MobileActionLayout.statsTop(width) >= dockBottom + 8)
		assert(10 + columns * (iconSize + 5) < width / 2)
		local mapX, mapY = MobileActionLayout.mapPosition(width)
		local bounds = { { 10, dockTop, 112, 44 }, { mapX, mapY, iconSize, iconSize } }
		for order = 1, 5 do
			local x, y = MobileActionLayout.launcherPosition(width, order)
			assert(y + iconSize + 8 <= MobileActionLayout.statsTop(width))
			for _, rect in bounds do
				assert(x + iconSize <= rect[1] or x >= rect[1] + rect[3]
					or y + iconSize <= rect[2] or y >= rect[2] + rect[4], "Touch launchers must not overlap")
			end
			table.insert(bounds, { x, y, iconSize, iconSize })
		end
	end
	print("Moon Sweepers mobile control spacing: all assertions passed")
end

do
	local en, zh = Strings.forLocale("en-us"), Strings.forLocale("ZH-CN")
	assert(Strings.language("zh-tw") == "zh-cn")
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
	assert(zh("NEED %d MORE CR", 12) == "还差 12 信用点")
	assert(en("MISSIONS") == "MISSIONS" and zh("MISSIONS") == "任务")
	print("Moon Sweepers English and Chinese strings: all assertions passed")

	local firstCost = Rules.Tools[2].cost
	assert(Onboarding.step(1, 0, 0, 0, firstCost) == "Sweep")
	assert(Onboarding.step(1, 0, 0, 1, firstCost) == "Sell")
	assert(Onboarding.step(1, 0, 6, 0, firstCost) == "Sweep")
	assert(Onboarding.step(1, 0, 44, 0, firstCost) == "Upgrade")
	assert(Onboarding.step(1, 0, 44, 22, firstCost, 1, false, false, false, false, false) == "Sell")
	assert(Onboarding.step(2, 0, 4, 0, firstCost) == "Backpack")
	assert(Onboarding.step(2, 0, 0, 0, firstCost, 2) == "Build")
	assert(Onboarding.step(2, 0, 0, 0, firstCost, 2, false, false, false, false) == "Tile")
	assert(Onboarding.step(2, 0, 0, 0, firstCost, 2, false, false, false, true) == "Build")
	assert(Onboarding.step(2, 0, 0, 0, firstCost, 2, true) == "Drone")
	assert(Onboarding.step(2, 0, 0, 0, firstCost, 2, true, true) == "Glacier")
	assert(Onboarding.step(3, 0, 0, 0, firstCost, 2, true, true, true) == "Done")
	assert(Onboarding.step(1, 1, 0, 0, firstCost) == "Done")
	for _, case in {
		{ "Sweep", false, false, 1, "Equip your sweeper" },
		{ "Sweep", true, false, 1, "Hold to collect moon dust" },
		{ "Sell", true, false, 2, "Fill your pack, then go to 01 Depot" },
		{ "Sell", true, true, 2, "Walk to 01 Depot to sell" },
		{ "Upgrade", true, false, 3, "Upgrade at 02 Tools" },
		{ "Backpack", true, false, 4, "Claim your free upgrade at 03 Backpack" },
		{ "Tile", true, false, 5, "Clean a whole tile: +%d CR · %d%%" },
		{ "Build", true, false, 6, "Equip your hammer and build an Auto-Sweeper" },
		{ "Drone", true, false, 7, "Deploy a drone at 05 Drones" },
		{ "Glacier", true, false, 8, "Get a Level 3 sweeper and enter Glacier Rift" },
	} do
		local number, instruction = Onboarding.objective(case[1], case[2], case[3])
		assert(number == case[4] and instruction == case[5] and zh(instruction, 4, 75) ~= en(instruction, 4, 75))
	end
	assert(Onboarding.objective("Done", true, false) == nil)
	assert(Onboarding.objective(nil, false, false) == nil)
	for _, step in { "Sweep", "Sell", "Upgrade", "Backpack", "Build", "Drone", "Glacier", "Done" } do
		assert(Onboarding.waypointStep(step, false) == step)
		assert(Onboarding.waypointStep(step, true) == "Sell")
	end
	assert(Onboarding.waypointStep(nil, false) == nil)
	assert(Onboarding.waypointStep("Sweep", false, "Backpack", true) == "Return")
	assert(Onboarding.waypointStep("Sweep", false, "Backpack", false) == "Backpack")
	assert(Onboarding.waypointStep("Sweep", false, "Backpack", false, true) == "Sweep")
	assert(Onboarding.waypointStep("Archive", false, "Backpack", true, true) == "Return")
	assert(Onboarding.waypointStep("Rebirth", false, nil, true, true) == "Return")
	assert(Onboarding.waypointStep("Sweep", false, nil, false) == "Sweep")
	assert(Onboarding.waypointStep("Sweep", true, "Backpack", true) == "Return")
	assert(Onboarding.waypointStep("Sweep", true, "Backpack", false) == "Sell")
	assert(Onboarding.waypointStep("Tile", false, nil, true) == "Return")
	assert(Onboarding.waypointStep("Tile", true) == "Sell")
	assert(zh("Cargo %d/%d", 11, 22) == "货舱 11/22")
	assert(zh("%s · %d m", zh("Deposit"), 18) == "存入 · 18 米")
	assert(en("%.1f / %.1f KG", 11 * Rules.DustKgPerUnit, 22 * Rules.DustKgPerUnit) == "1.1 / 2.2 KG")
	assert(en("%.2f / %.2f KG", 1.1, 2.2) == "1.10 / 2.20 KG")
	assert(zh("Clean a whole tile: +%d CR · %d%%", 4, 75) == "清扫整格：+4 信用点 · 75%")
	assert(zh("Skip") == "跳过")
	local profile = SaveData.encode(0, 1, 1, "skip", nil, nil, nil, true)
	assert(SaveData.decode(profile, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds).onboardingSkipped)
	profile.onboardingSkipped = nil
	assert(not SaveData.decode(profile, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds).onboardingSkipped)
	local milestones = bit32.bor(Onboarding.BuiltSweeper, Onboarding.DeployedDrone, Onboarding.ReachedGlacier)
	milestones = bit32.bor(milestones, Onboarding.CleanedTile, Onboarding.SoldDust)
	local progressed = SaveData.encode(0, 3, 2, "progress", nil, nil, nil, false, milestones)
	assert(SaveData.decode(progressed, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds).onboardingMilestones == milestones)
	progressed.onboardingMilestones = nil
	assert(SaveData.decode(progressed, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds).onboardingMilestones == 0)
	print("Moon Sweepers onboarding: all assertions passed")
end

do
	assert(Rules.finishTile(6, 100) == 6 and Rules.tilePercent(6, 100) == 94)
	assert(Rules.finishTile(5, 100) == 0 and Rules.finishTile(1, 20) == 0)
	assert(Rules.finishTile(1, 4) == 1 and Rules.tilePercent(0, 4) == 100)
	assert(Rules.freePackUpgrade(2, 1, 0, false))
	assert(not Rules.freePackUpgrade(1, 1, 0, false))
	assert(not Rules.freePackUpgrade(2, 2, 0, false))
	assert(not Rules.freePackUpgrade(2, 1, 1, false))
	assert(not Rules.freePackUpgrade(2, 1, 0, true))
	assert(Rules.Packs[Rules.EarlyLoop.freePackLevel].capacity == 40 and Rules.Packs[2].cost == 60)
	local narrow = SweepPattern.previewBox(nil, 9, nil, 1, Rules.TileSize)
	local fan = SweepPattern.previewBox("Fan", 13, 0.5, 3, Rules.TileSize)
	local pull = SweepPattern.previewBox("Pull", 19, nil, 7, Rules.TileSize)
	local strip, depth, offset = SweepPattern.previewBox("Strip", 31, 9, 17, Rules.TileSize)
	assert(narrow < fan and fan < pull and strip == 18 and depth == 31 and offset == 15.5)
	local x, z = SweepPattern.target("Fan", 13, 0, 1, 20, 0, CameraConfig.clampAim)
	assert(x == 13 and z == 0)
	x, z = SweepPattern.target("Pull", 19, 0, 1, 20, 0, CameraConfig.clampAim)
	assert(x == 0 and z == 4)
	print("Moon Sweepers tile snap, free canister, and sweep preview: all assertions passed")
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
	assert(CameraConfig.isFirstPerson(CameraConfig.DefaultMode, false))
	assert(not CameraConfig.isFirstPerson(CameraConfig.DefaultMode, true), "Vehicle zoom must not trigger walking camera shortcuts")
	assert(CameraConfig.toggleMode("FirstPerson", true) == nil and CameraConfig.toggleMode("ThirdPerson", true) == nil)
	assert(CameraConfig.toggleMode("FirstPerson", false) == "ThirdPerson" and CameraConfig.toggleMode("ThirdPerson", false) == "FirstPerson")
	assert(not CameraConfig.isFirstPerson("ThirdPerson", false))
	local x, z = CameraConfig.clampAim(30, 40, 10)
	assert(x and z and math.abs(x - 6) < 1e-9 and math.abs(z - 8) < 1e-9)
	assert(CameraConfig.clampAim(0 / 0, 0, 10) == nil)
	assert(CameraConfig.clampAim(math.huge, 0, 10) == nil)
	for _, width in { 320, 375, 600, 768 } do
		for _, swing in { -1, 0, 1 } do
			local projected = CameraConfig.toolInset(width, 960, 70, 1.35, true, swing)
				/ (1.35 * math.tan(math.rad(35)) * width / 960)
			assert(projected > 0.6 and projected < 0.8)
		end
	end
	assert(CameraConfig.toolInset(1920, 1080, 70, 1.35, false, 0) == 0.77)
	local preference = SaveData.encode(0, 1, 1, "camera", 0, {}, "ThirdPerson")
	assert(assert(decode(preference)).cameraMode == "ThirdPerson")
	preference.cameraMode = "invalid"
	assert(assert(decode(preference)).cameraMode == nil)
	assert(assert(decode(nil)).cameraMode == nil)
	print("Moon Sweepers camera preferences and aim limits: all assertions passed")
end

local defaults = assert(decode(nil), "A missing save should start a new profile")
assert(defaults.version == 7 and defaults.credits == 0 and defaults.toolLevel == 1 and defaults.packLevel == 1)
assert(defaults.rebirths == 0)

do
	assert(HudNavigation.bearing(0, -1) == 0 and HudNavigation.bearing(1, 0) == 90)
	assert(HudNavigation.turn(170, -170) == 20 and HudNavigation.turn(-170, 170) == -20)
	assert(HudNavigation.turn(0, 180) == -180 and HudNavigation.turn(90, 90) == 0)
	assert(Strings.forLocale("zh-cn")("Canister full · %d m", 24) == "储尘罐已满 · 24 米")
	assert(12 + (51 + 62) + 5 <= MobileActionLayout.narrowHudTop)
	print("Moon Sweepers compass, depot direction and portrait clearance: all assertions passed")

	assert(defaults.guidance.music == 100 and defaults.guidance.sfx == 100)
	local profile = SaveData.encode(0, 1, 1, "audio", nil, nil, nil, nil, nil, nil, { music = 0, sfx = 37 })
	local prefs = assert(decode(profile)).guidance
	assert(prefs.music == 0 and prefs.sfx == 37)
	assert(not Guidance.same(prefs, Guidance.preferences({ music = 0, sfx = 38 })))
	assert(not Guidance.same(prefs, Guidance.preferences({ music = 1, sfx = 37 })))
	for _, invalid in { -1, 101, 0.5, "50", math.huge, 0 / 0 } do
		assert(not MissionSettings.validVolume(invalid))
		assert(MissionSettings.volume(invalid) == 100)
	end
	local expires = 10 + MissionSettings.safeGroundCooldown
	assert(MissionSettings.stepVolume(50, -1) == 45 and MissionSettings.stepVolume(50, 1) == 55)
	assert(MissionSettings.stepVolume(2, -1) == 0 and MissionSettings.stepVolume(98, 1) == 100)
	assert(MissionSettings.cooldownRemaining(nil, 10) == 0 and MissionSettings.cooldownRemaining(expires, 10) == 60)
	assert(MissionSettings.cooldownRemaining(expires, 69.9) == 1 and MissionSettings.cooldownRemaining(expires, 70) == 0)
	print("Moon Sweepers volume save round trip and safe-ground cooldown: all assertions passed")
end

do
	local v4 = SaveData.encode(0, 3, 1, "v4")
	v4.version, v4.guidance = 4, nil
	local previous = assert(decode(v4))
	assert(Guidance.same(previous.guidance, Guidance.preferences(nil)))
	local state = Guidance.preferences({ guide = "On", archiveSeen = true, rebirthSeen = true })
	local saved = SaveData.encode(0, 3, 1, "guide", 0, {}, nil, false, 0, nil, state)
	state.archiveSeen = false
	local loaded = assert(decode(saved))
	assert(loaded.guidance.guide == "On" and loaded.guidance.archiveSeen and loaded.guidance.rebirthSeen)
	assert(not Guidance.same(loaded.guidance, previous.guidance))
	local malformed = Guidance.preferences({ guide = "invalid", archiveSeen = 1, rebirthSeen = "true" })
	assert(Guidance.same(malformed, previous.guidance))
	assert(Guidance.preferences({ guide = "Off" }).guide == "Off")
	assert(Guidance.preferences({ guide = "Auto" }).guide == nil)

	assert(Guidance.showLine(nil, 2, false) and not Guidance.showLine("Auto", 3, false))
	assert(Guidance.showLine("On", 7, false) and not Guidance.showLine("Off", 1, false))
	assert(Guidance.showLine("Off", 3, true))
	assert(Guidance.nextMode("Auto") == "On" and Guidance.nextMode("On") == "Off" and Guidance.nextMode("Off") == "Auto")
	assert(Guidance.justUnlocked(2, 3, Rules.Zones[2].requiredTool))
	assert(Guidance.justUnlocked(4, 5, Rules.Zones[3].requiredTool))
	assert(not Guidance.justUnlocked(3, 4, Rules.Zones[2].requiredTool))
	assert(Guidance.zoneActive(2, 100 + Guidance.ZoneDuration, 159.9) == 2)
	assert(Guidance.zoneActive(2, 160, 160) == nil and Guidance.zoneActive(nil, nil, 120) == nil)
	assert(Guidance.nextIntro(false, false, false, false) == nil)
	assert(Guidance.nextIntro(true, false, true, false) == "Archive")
	assert(Guidance.nextIntro(true, true, true, false) == "Rebirth")
	assert(Guidance.nextIntro(true, true, true, true) == nil)
	assert(Guidance.objective("Done", 3, #Rules.Tools, 1, false) == "Archive")
	assert(Guidance.objective("Done", 3, #Rules.Tools, 1, true) == nil)
	assert(Guidance.objective("Glacier", 7, #Rules.Tools, 1, false) == "Rebirth")
	assert(Guidance.objective("Glacier", 3, #Rules.Tools, 1, false) == "Glacier")
	assert(Guidance.objective("Done", 3, #Rules.Tools, 1, false, { Archive = true }) == nil)
	assert(Guidance.objective("Done", 7, #Rules.Tools, 1, false, { Archive = true }) == "Rebirth")
	assert(Guidance.objective("Done", 7, #Rules.Tools, 1, true, { Rebirth = true }) == nil)
	assert(Guidance.objective("Glacier", 7, #Rules.Tools, 1, true, { Rebirth = true }) == "Glacier")
	assert(select(2, Onboarding.objective("Archive", false, false)) == "Spend Shards at 07 Archive")
	assert(select(2, Onboarding.objective("Rebirth", false, false)) == "Rebirth available at 04")
	local zh = Strings.forLocale("zh-cn")
	assert(zh("NEW ZONE UNLOCKED") == "新区域已解锁" and zh("Guide line: %s", "开启") == "引导线：开启")
	print("Moon Sweepers persisted guide, area unlocks and progression intros: all assertions passed")
end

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
future.version = snapshot.version + 1
assert(decode(future) == nil, "A newer version must not load or overwrite")

assert(SaveData.acceptsWrite(defaults, defaults, snapshot))
assert(SaveData.acceptsWrite(loaded, defaults, snapshot), "Retry after a prior commit is idempotent")
local newer = assert(decode(SaveData.encode(50, 2, 3, "other-write")))
assert(not SaveData.acceptsWrite(newer, defaults, snapshot), "A stale session must not overwrite progress")
assert(not SaveData.acceptsWrite(decode(future), loaded, snapshot), "An unreadable profile must not be overwritten")
local legacy = assert(decode(SaveData.encode(50, 3, 3, "legacy")))
assert(legacy.credits == 50 and legacy.toolLevel == 3 and legacy.packLevel == 3)
local oldSchema = SaveData.encode(50, 3, 3, "v3", nil, nil, "ThirdPerson", true, 511)
oldSchema.version, oldSchema.factorySalvage = 3, nil
local migrated = assert(decode(oldSchema))
assert(migrated.version == 7 and migrated.onboardingSkipped and migrated.onboardingMilestones == 511 and migrated.cameraMode == "ThirdPerson")
local advanced = SaveData.encode(50, 3, 3, "v4", nil, nil, "ThirdPerson", true, 2047)
assert(assert(decode(advanced)).onboardingMilestones == 2047 and advanced.version > oldSchema.version)
assert(not SaveData.acceptsWrite(decode(advanced), migrated, oldSchema), "A stale v3 revision may not overwrite the migrated record")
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
assert(migrated.version == defaults.version and migrated.rebirths == 0 and migrated.revision == v1.revision)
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
	assert(localizedCost == "需要 24 信用点。")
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
	local sweeperLeft, fullPack, fromSweeper = Rules.transferDust(8, 19, 22)
	assert(sweeperLeft == 5 and fullPack == 22 and fromSweeper == 3)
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
assert(Rules.salePayout(Rules.sale(50, Rules.Zones[1].dustValue), 0, 1, 10) == 121,
	"Fleet dust sales stack the daily bonus on top of the friend bonus")
assert(Rules.salePayout(5, 1, 2, 20) == 10, "Round the friend and rebirth payout before applying the daily bonus")
print("Moon Sweepers first delivery and co-op bonus: all assertions passed")

do
	local function sweptPayout(rebirths, friends, daily, payout)
		local carry = {}
		local total = 0
		for _, cargo in { 4, 6, 8 } do
			total += Rules.salePayout(cargo, rebirths, friends, daily, payout, carry)
		end
		return total
	end
	assert(sweptPayout(0, 0, 10, 0) == 19, "Small auto-sales retain the daily bonus")
	assert(sweptPayout(0, 1, 0, 0) == 19, "Small auto-sales retain the friend bonus")
	assert(sweptPayout(1, 2, 10, 5) == Rules.salePayout(18, 1, 2, 10, 5),
		"Auto-sales match a single shipment when all bonuses are unchanged")
	print("Moon Sweepers automatic shipment bonus carry: all assertions passed")
end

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
	assert(not MoonSlots.admit(room, 42, 1, "host-moved", false), "A room keeps its original host slot")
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

do
	local Moon = require("../src/shared/PersistentMoon")
	local Grid = require("../src/shared/TileGrid")
	local totals, count = {}, 0
	for i, zone in Rules.Zones do
		totals[i] = zone.columns * zone.rows
		count += totals[i]
		local ids = table.create(totals[i])
		local expected = {}
		local originX, originZ = zone.centerX + 1, zone.firstRowZ + 8
		for id = 1, totals[i] do
			ids[id] = id
			local x, z = MoonMapData.cellPosition(zone, Rules.TileSize, id)
			if math.abs(x - originX) <= 36 and math.abs(z - originZ) <= 36 then
				table.insert(expected, id)
			end
		end
		local index = 0
		for id in Grid.nearby(ids, zone, Rules.TileSize, originX, originZ, 36) do
			index += 1
			assert(id == expected[index], "Bounded sweep visits the same candidate order as a full scan")
		end
		assert(index == #expected and index <= 100)
		assert(Grid.nearby(ids, zone, Rules.TileSize, zone.centerX, zone.firstRowZ - 100, 10)() == nil)
	end
	assert(count == 4080)
	assert(Moon.percent(4079, count) == 99 and Moon.percent(4080, count) == 100)
	assert(Moon.encode({ {remaining = 0}, {remaining = 1}, {remaining = 4} }) == "100", "Only finished tiles persist")
	local moon = { "1" .. string.rep("0", totals[1] - 1), string.rep("0", totals[2]), string.rep("1", totals[3]) }
	local build = { kind = "Sweeper", zone = 1, column = 7, row = 2, rotation = 0 }
	local profile = SaveData.encode(1050, 5, 3, "moon-slot-2", 1, { build }, nil, nil, nil, nil, nil, moon)
	local function decode(raw)
		return SaveData.decode(raw, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds, CameraConfig.validMode, totals)
	end
	moon[1] = string.rep("0", totals[1])
	local restored = assert(decode(profile))
	assert(restored.credits == 1050 and restored.moon and string.sub(restored.moon[1], 1, 1) == "1")
	assert(not Moon.same(moon, restored.moon) and Moon.same(restored.moon, profile.moon))
	assert(SaveData.sameBuilds(restored.builds, { build }))
	local v6 = table.clone(profile)
	v6.version, v6.runUpgrades = 6, nil
	local fromV6 = assert(decode(v6))
	assert(Moon.same(restored.moon, fromV6.moon) and UpgradeTree.same(fromV6.runUpgrades, UpgradeTree.levels()))
	local legacy = table.clone(profile)
	legacy.version, legacy.moon = 5, nil
	local migrated = assert(decode(legacy))
	assert(migrated.credits == 1050 and migrated.toolLevel == 5 and migrated.moon == nil)
	local invalid = table.clone(profile)
	invalid.moon = { "x" .. moon[1], moon[2], moon[3] }
	assert(not decode(invalid), "Invalid data must not overwrite a previously saved moon")
	print("Moon Sweepers persistent moon snapshots and bounded field queries: all assertions passed")
end

do
	assert(Passes.groupId == 0 and #Passes.order == 8)
	local prices = { infinite = 99, moon = 29, autoSell = 249, cash = 249, headStart = 199, vehicles = 149, legs = 149, everything = 649 }
	for _, item in Passes.order do
		assert(item.price == prices[item.key] and item.id > 0)
		assert(Passes.owns({ everything = true }, item.key) == (not item.product))
		if item.key ~= "everything" and not item.product then
			assert(string.find(Passes.byKey.everything.description, item.name, 1, true))
		end
	end
	assert(not Passes.owns({ everything = true }, "robotDock"))
	assert(Passes.owns({ autoSell = true }, "infinite") and not Passes.owns({ infinite = true }, "autoSell"))
	assert(Passes.owns({ headStart = true }, "headStart") and not Passes.owns({}, "headStart"))
	assert(Rules.collect(1000, math.huge, 42) == 42)
	assert(Passes.multiplier("cash") == 2 and Passes.multiplier("vehicles") == 1.3 and Passes.multiplier("legs") == 1.5)
	assert(Passes.offer(false, true, false, 99))
	assert(not Passes.offer(true, true, false, 99) and not Passes.offer(false, false, false, 99))
	assert(not Passes.offer(false, true, true, 99) and not Passes.offer(false, true, false, nil))

	local first, fresh, otherSlot = MoonPassReceipts.target(1, 0), MoonPassReceipts.target(1, 1), MoonPassReceipts.target(2, 0)
	local record = assert(MoonPassReceipts.intent(nil, first, "token1", 0))
	assert(not MoonPassReceipts.intent(record, fresh, "token2", 1))
	assert(not MoonPassReceipts.cancel(record, "wrong"))
	assert(MoonPassReceipts.grant(record, "purchase1", 2) == record)
	assert(record.grants[first] and record.receipts.purchase1 and not record.pending)
	assert(not record.grants[fresh] and not record.grants[otherSlot])
	assert(not MoonPassReceipts.intent(record, first, "already-owned", 3))
	assert(MoonPassReceipts.intent(record, fresh, "token2", 3) == record)
	assert(MoonPassReceipts.grant(record, "purchase1", 4) == record and record.pending.token == "token2")
	assert(MoonPassReceipts.cancel(record, "token2") == record and not record.pending)
	assert(MoonPassReceipts.intent(record, otherSlot, "token3", 5) == record)
	assert(MoonPassReceipts.grant(record, "purchase2", 6) == record and record.grants[otherSlot] and not record.grants[fresh])
	local profile = SaveData.encode(12, 1, 1, "pass-reset", nil, nil, nil, nil, nil, nil, nil, nil, 1)
	assert(assert(SaveData.decode(profile, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds)).moonEpoch == 1)
	print("Moon Sweepers convenience catalog, offers and per-moon receipts: all assertions passed")
end

do
	local R = MoonPassReceipts
	local first, fresh, otherSlot = R.target(1, 0), R.target(1, 1), R.target(2, 0)
	local record = assert(R.intent(nil, first, "old", 100))
	assert(record.pending.expiresAt == 700)
	assert(R.active(record, 699).target == first and not R.intent(record, fresh, "new", 699))
	assert(not R.active(record, 700))
	assert(R.intent(record, fresh, "new", 700) == record)
	assert(not R.cancel(record, "old") and record.pending.target == fresh)
	assert(R.grant(record, "arrived-first", 701) == record)
	assert(record.credits == 1 and not record.grants[first] and not record.grants[fresh])
	assert(record.pending.ambiguous and record.pending.token == "new")
	local revision = record.revision
	assert(R.grant(record, "arrived-first", 702) == record and record.revision == revision and record.credits == 1)
	assert(not R.applyCredit(record, nil) and record.credits == 1)
	assert(R.applyCredit(record, fresh) == record and record.grants[fresh] and record.credits == 0)
	assert(R.grant(record, "arrived-second", 703) == record and record.credits == 1 and not record.pending)
	assert(not R.applyCredit(record, fresh) and record.credits == 1)
	assert(not R.intent(record, otherSlot, "buy-before-credit", 704))
	assert(R.applyCredit(record, otherSlot) == record and record.grants[otherSlot] and record.credits == 0)
	assert(not R.applyCredit(record, first))
	assert(R.grant(record, "arrived-second", 705) == record and record.credits == 0)
	assert(R.intent(record, first, "clear-again", 706) == record)
	assert(R.grant(record, "clear-receipt", 707) == record and record.grants[first] and record.credits == 0)

	local expired = assert(R.intent(nil, first, "never-finished", 0))
	assert(not R.active(expired, 600))
	assert(R.grant(expired, "late-after-reset", 800) == expired and not expired.grants[first])
	assert(R.applyCredit(expired, fresh) == expired and expired.grants[fresh])
	local legacy = { grants = {}, receipts = {}, pending = { target = first, token = "legacy" } }
	assert(not R.active(legacy, 0))
	assert(R.grant(legacy, "legacy-receipt", 0) == legacy and legacy.credits == 1)
	local unmatched = R.grant(nil, "no-intent", 0)
	assert(unmatched.credits == 1 and unmatched.receipts["no-intent"])
	print("Moon Sweepers moon purchase expiry and exactly-once automatic credits: all assertions passed")
end
