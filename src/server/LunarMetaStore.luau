local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Store = {}

function Store.open(Meta)
	local preview = RunService:IsStudio() and game.PlaceId == 0
	local store = if preview then nil else DataStoreService:GetDataStore("MoonSweepersLunarMetaV1")
	local records = {}
	local function load(player)
		local key = tostring(player.UserId)
		local ok, raw = true, records[key]
		if store then ok, raw = pcall(store.GetAsync, store, key) end
		if not ok then
			warn("Moon Sweepers: Lunar Meta could not load.")
			return nil
		end
		return { key = key, id = HttpService:GenerateGUID(false), record = Meta.normalize(raw), earned = 0, saved = 0 }
	end
	local function flush(session, action, stat, target, closing)
		if not session or session.busy then return false end
		if not action and session.earned == session.saved and (not closing or session.saved == 0) then return true end
		session.busy = true
		local cumulative = session.earned
		local function transform(raw)
			local profile = Meta.normalize(raw)
			Meta.credit(profile, session.id, cumulative)
			if action then Meta.transact(profile, action, stat, target) end
			if closing then profile.sessions[session.id] = nil end
			return profile
		end
		local ok, record
		if store then
			ok, record = pcall(store.UpdateAsync, store, session.key, transform)
		else
			ok, record = true, transform(records[session.key])
			records[session.key] = record
		end
		if ok then session.record, session.saved = record, cumulative end
		session.busy = false
		return ok
	end
	return { load = load, flush = flush }
end

return Store
