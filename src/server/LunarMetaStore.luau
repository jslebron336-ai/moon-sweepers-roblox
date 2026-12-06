local MAX_EXIT_ATTEMPTS = 3
local Store = {}

function Store.create(Meta, store, newSessionId, waitForRetry)
	local records = {}
	local function read(key)
		local ok, raw = true, records[key]
		if store then ok, raw = pcall(store.GetAsync, store, key) end
		return if ok then Meta.normalize(raw) else nil
	end
	local function load(player)
		local key = tostring(player.UserId)
		return { key = key, id = newSessionId(), record = read(key), earned = 0, saved = 0 }
	end
	local function update(session, transform)
		if store then return pcall(store.UpdateAsync, store, session.key, transform) end
		local record = transform(records[session.key])
		records[session.key] = record
		return true, record
	end
	local function write(session, cumulative, action, stat, target)
		local ok, record = update(session, function(raw)
			local profile = Meta.normalize(raw)
			Meta.credit(profile, session.id, cumulative)
			if action then Meta.transact(profile, action, stat, target) end
			return profile
		end)
		if ok then session.record, session.saved = record, cumulative end
		return ok
	end
	local function flush(session, action, stat, target)
		if not session or session.busy or session.closed then return false end
		if action and not session.record then return false end
		session.busy = true
		local ok
		if not action and session.earned == session.saved then
			session.record = session.record or read(session.key)
			ok = session.record ~= nil
		else
			ok = write(session, session.earned, action, stat, target)
		end
		session.busy = false
		return ok
	end
	local function close(session)
		if session.closed then return true end
		if session.busy then return false end
		session.busy = true
		local cumulative = session.earned
		local saved = cumulative == session.saved
		if not saved then
			for attempt = 1, MAX_EXIT_ATTEMPTS do
				saved = write(session, cumulative)
				if saved then break end
				if attempt < MAX_EXIT_ATTEMPTS then waitForRetry(2 ^ (attempt - 1)) end
			end
		end
		if saved then
			session.closed = true
			if cumulative > 0 then
				-- Keep the watermark until the final credit is acknowledged.
				update(session, function(raw)
					local profile = Meta.normalize(raw)
					profile.sessions[session.id] = nil
					return profile
				end)
			end
		end
		session.busy = false
		return saved
	end
	return { load = load, flush = flush, close = close }
end

function Store.open(Meta)
	local RunService = game:GetService("RunService")
	local HttpService = game:GetService("HttpService")
	local preview = RunService:IsStudio() and game.PlaceId == 0
	local store = if preview then nil else game:GetService("DataStoreService"):GetDataStore("MoonSweepersLunarMetaV1")
	return Store.create(Meta, store, function() return HttpService:GenerateGUID(false) end, task.wait)
end

return Store
