local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local MissionLedger = require(script.Parent.MissionLedger)
local MissionLedgerStore = {}

function MissionLedgerStore.open()
	local preview = RunService:IsStudio() and game.PlaceId == 0
	local players, ranks = {}, {}
	local store, ordered
	if not preview then
		store = DataStoreService:GetDataStore("MoonSweepersMissionLedgerV1")
		ordered = DataStoreService:GetOrderedDataStore("MoonSweepersLifetimeDustV1")
	end

	local function update(userId, transform)
		local key = tostring(userId)
		if preview then
			players[key] = transform(players[key])
			return true, players[key]
		end
		return pcall(store.UpdateAsync, store, key, transform)
	end

	return {
		preview = preview,
		load = function(userId)
			if preview then
				return true, players[tostring(userId)]
			end
			return pcall(store.GetAsync, store, tostring(userId))
		end,
		claim = function(userId, day)
			return update(userId, function(record)
				return MissionLedger.claim(record, day)
			end)
		end,
		saveDust = function(userId, session, cumulative, day)
			local ok, record = update(userId, function(old)
				return MissionLedger.addDust(old, session, cumulative, day)
			end)
			if not ok then
				return false
			end
			local key = tostring(userId)
			if preview then
				ranks[key] = record.dust
				return true, record.dust
			end
			local published = pcall(ordered.UpdateAsync, ordered, key, function(previous)
				return math.max(previous or 0, record.dust)
			end)
			return published, record.dust
		end,
		top = function(limit)
			if not preview then
				return pcall(function()
					return ordered:GetSortedAsync(false, limit, 1):GetCurrentPage()
				end)
			end
			local entries = {}
			for key, value in ranks do
				table.insert(entries, { key = key, value = value })
			end
			table.sort(entries, function(a, b)
				return a.value > b.value
			end)
			while #entries > limit do
				table.remove(entries)
			end
			return true, entries
		end,
	}
end

return MissionLedgerStore
