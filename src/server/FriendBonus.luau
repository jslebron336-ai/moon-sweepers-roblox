local Players = game:GetService("Players")
local FriendBonus = {}
local activePlayers = {}

local function addPlayer(player)
	if activePlayers[player] or player.UserId <= 0 then
		return
	end

	local friends = {}
	for other, otherFriends in activePlayers do
		task.defer(function()
			local ok, isFriend = pcall(function()
				return player:IsFriendsWith(other.UserId)
			end)
			if ok and isFriend and activePlayers[player] == friends and activePlayers[other] == otherFriends then
				friends[other] = true
				otherFriends[player] = true
			end
		end)
	end
	activePlayers[player] = friends
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	local friends = activePlayers[player]
	if friends then
		for other in friends do
			activePlayers[other][player] = nil
		end
		activePlayers[player] = nil
	end
end)
for _, player in Players:GetPlayers() do
	addPlayer(player)
end

function FriendBonus.count(player)
	local count = 0
	local friends = activePlayers[player]
	if friends then
		for _ in friends do
			count += 1
		end
	end
	return count
end

return FriendBonus
