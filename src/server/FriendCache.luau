local FriendCache = {}

local CACHE_SECONDS = 60
local RETRY_SECONDS = 10

function FriendCache.new(clock, fetchFriends)
	local entries = {}
	local cache = {}

	function cache.get(key)
		local entry = entries[key]
		if entry and entry.expiresAt and clock() < entry.expiresAt then
			return entry.friends
		end

		entry = {}
		entries[key] = entry
		local ok, friends = pcall(fetchFriends, key)
		if entries[key] ~= entry then
			return {}
		end
		entry.friends = if ok then friends else {}
		entry.expiresAt = clock() + (if ok then CACHE_SECONDS else RETRY_SECONDS)
		return entry.friends
	end

	function cache.forget(key)
		entries[key] = nil
	end

	return cache
end

return FriendCache
