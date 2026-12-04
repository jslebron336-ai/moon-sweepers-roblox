local DataStoreService = game:GetService("DataStoreService")
local CosmeticsStore = {}

function CosmeticsStore.open()
	local store = DataStoreService:GetDataStore("MoonSweepersCosmeticsV1")
	return {
		load = function(userId)
			local ok, record = pcall(store.GetAsync, store, tostring(userId))
			return ok, if ok and record then record.expiresAt else 0
		end,
		update = function(userId, transform)
			return pcall(store.UpdateAsync, store, tostring(userId), transform)
		end,
	}
end

return CosmeticsStore
