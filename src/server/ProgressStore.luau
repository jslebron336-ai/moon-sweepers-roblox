local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Rules = require(game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers"):WaitForChild("Rules"))
local SaveData = require(script.Parent.SaveData)

local STORE_NAME = "MoonSweepersProgress"
local MAX_ATTEMPTS = 3
local ProgressStore = {}

local function decode(raw)
	return SaveData.decode(raw, #Rules.Tools, #Rules.Packs)
end

local function retry(operation)
	local lastError
	for attempt = 1, MAX_ATTEMPTS do
		local ok, result = pcall(function()
			return operation(DataStoreService:GetDataStore(STORE_NAME))
		end)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < MAX_ATTEMPTS then
			task.wait(2 ^ (attempt - 1))
		end
	end
	return false, lastError
end

function ProgressStore.load(userId)
	local key = "player_" .. userId
	local ok, raw = retry(function(store)
		return store:GetAsync(key)
	end)
	local profile = ok and decode(raw)
	if not profile then
		warn("Moon Sweepers: progression unavailable; playing without saving.", ok and "Unsupported or invalid profile." or raw)
		return nil
	end
	return { key = key, saved = profile }
end

function ProgressStore.save(session, credits, toolLevel, packLevel)
	local saved = session.saved
	if not session.pending then
		if credits == saved.credits and toolLevel == saved.toolLevel and packLevel == saved.packLevel then
			return "saved"
		end
		session.pending = SaveData.encode(credits, toolLevel, packLevel, HttpService:GenerateGUID(false))
	end

	local pending = session.pending
	local ok, result = retry(function(store)
		return store:UpdateAsync(session.key, function(raw)
			if SaveData.acceptsWrite(decode(raw), saved, pending) then
				return pending
			end
			return nil
		end)
	end)
	if not ok then
		warn("Moon Sweepers: could not save progression.", result)
		return "retry"
	end
	local updated = decode(result)
	if not updated or updated.revision ~= pending.revision then
		warn("Moon Sweepers: stored progression changed; this session will no longer save.")
		return "conflict"
	end

	session.saved = pending
	session.pending = nil
	if pending.credits ~= credits or pending.toolLevel ~= toolLevel or pending.packLevel ~= packLevel then
		return "behind"
	end
	return "saved"
end

return ProgressStore
