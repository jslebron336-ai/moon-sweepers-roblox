local Players = game:GetService("Players")
local FriendCache = require(script.Parent.FriendCache)
local FriendBonus = {}
local activePlayers = {}

local cache = FriendCache.new(os.clock, function(player)
	local pages = Players:GetFriendsAsync(player.UserId)
	local friends = {}
	while true do
		for _, friend in pages:GetCurrentPage() do
			friends[friend.Id] = true
		end
		if pages.IsFinished then
			return friends
		end
		pages:AdvanceToNextPageAsync()
	end
end)

local function addPlayer(player)
	activePlayers[player] = true
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	activePlayers[player] = nil
	cache.forget(player)
end)
for _, player in Players:GetPlayers() do
	addPlayer(player)
end

function FriendBonus.count(player)
	if not activePlayers[player] or player.UserId <= 0 then
		return 0
	end
	local friends = cache.get(player)
	local count = 0
	for other in activePlayers do
		if other ~= player and friends[other.UserId] then
			count += 1
		end
	end
	return count
end

return FriendBonus
