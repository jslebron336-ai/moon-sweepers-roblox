local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local shared = game:GetService("ReplicatedStorage").MoonSweepers
local Slots = require(shared.MoonSlots)
local playerLocale = require(shared.PlayerLocale)

local MoonParty = {}
local ttl = 2 * 60 * 60
local studio = RunService:IsStudio()
local rooms = if studio then nil else MemoryStoreService:GetHashMap("MoonPartyRoomsV1")
local reserved = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
MoonParty.reserved = reserved

function MoonParty.arrive(player)
	if not reserved then
		return 1
	end
	local joined = player:GetJoinData()
	local payload = joined.TeleportData
	local code = type(payload) == "table" and Slots.roomCode(payload.code)
	if joined.SourcePlaceId ~= game.PlaceId or not code or type(payload.ticket) ~= "string" or #payload.ticket ~= 36 then
		return nil
	end
	local ok, room
	for attempt = 1, 3 do
		ok, room = pcall(rooms.GetAsync, rooms, code)
		if ok then
			break
		end
		if attempt < 3 then task.wait(attempt) end
	end
	local slot = if ok then Slots.arrivalSlot(room, player.UserId, game.PrivateServerId, payload.ticket) else nil
	if slot then
		player:SetAttribute("MoonPartyCode", code)
	end
	return slot, if slot then room.host else nil
end

function MoonParty.start(prepare)
	local action = Instance.new("RemoteEvent")
	action.Name = "MoonPartyAction"
	local feedback = Instance.new("RemoteEvent")
	feedback.Name = "MoonPartyFeedback"
	feedback.Parent = shared
	local pending, lastRequest = {}, {}

	local function report(player, message, ...)
		feedback:FireClient(player, playerLocale(player)(message, ...))
	end

	local function fail(player, message)
		local travel = pending[player]
		if travel then
			pending[player] = nil
			travel.resume()
		end
		if player.Parent == Players then report(player, message) end
	end

	local function createRoom(player, slot, ticket)
		local accessCode, serverId = TeleportService:ReserveServerAsync(game.PlaceId)
		for _ = 1, 3 do
			local code = string.upper(string.sub(HttpService:GenerateGUID(false), 1, 8))
			local room = Slots.admit({
				host = player.UserId, serverId = serverId, accessCode = accessCode, members = {},
			}, player.UserId, slot, ticket, false)
			local created = rooms:UpdateAsync(code, function(existing)
				if existing == nil then return room end
				return nil
			end, ttl)
			if created and created.serverId == serverId then return code, created end
		end
		return nil
	end

	local function joinRoom(player, code, slot, ticket)
		local room = rooms:GetAsync(code)
		if not room then
			return nil, "Party code has expired or was not found."
		end
		local host = room.host
		local friend = player.UserId ~= host and player:IsFriendsWith(host)
		if player.UserId ~= host and not friend then
			return nil, "Only friends of the host can join."
		end
		local updated = rooms:UpdateAsync(code, function(current)
			if current and current.host == host and current.serverId == room.serverId then
				return Slots.admit(current, player.UserId, slot, ticket, friend)
			end
			return nil
		end, ttl)
		local member = updated and updated.members[tostring(player.UserId)]
		if not member or member.ticket ~= ticket then
			return nil, "Party is full or no longer available."
		end
		return updated
	end

	TeleportService.TeleportInitFailed:Connect(function(player, _, _, placeId)
		if placeId == game.PlaceId and pending[player] then
			fail(player, "Could not travel. Please try again.")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player], pending[player] = nil, nil
	end)
	action.OnServerEvent:Connect(function(player, verb, slot, input)
		if (verb ~= "Create" and verb ~= "Join" and verb ~= "Public")
			or (verb ~= "Public" and not Slots.valid(slot))
			or pending[player] or os.clock() - (lastRequest[player] or -math.huge) < 3 then
			return
		end
		lastRequest[player] = os.clock()
		if studio then
			report(player, "Party travel is available in the published game only.")
			return
		end
		local code = if verb == "Join" then Slots.roomCode(input) else nil
		if verb == "Join" and not code then
			report(player, "Enter an 8-character party code.")
			return
		end
		if code and code == player:GetAttribute("MoonPartyCode") then
			report(player, "You are already in this party.")
			return
		end
		if verb == "Public" and not reserved then return end
		local travel = { resume = function() end }
		pending[player] = travel
		report(player, "Saving before travel…")
		local ok, resume, reason = pcall(prepare, player)
		if not ok or not resume then
			fail(player, reason or "Could not save your moon. Try again later.")
			return
		end
		travel.resume = resume
		if pending[player] ~= travel then return end
		local sent, message = pcall(function()
			local options = Instance.new("TeleportOptions")
			if verb ~= "Public" then
				local ticket = HttpService:GenerateGUID(false)
				local room, reason
				if verb == "Create" then
					code, room = createRoom(player, slot, ticket)
				else
					room, reason = joinRoom(player, code, slot, ticket)
				end
				if not room then return reason or "Could not travel. Please try again." end
				options.ReservedServerAccessCode = room.accessCode
				options:SetTeleportData({ code = code, ticket = ticket })
			end
			if pending[player] == travel then
				TeleportService:TeleportAsync(game.PlaceId, { player }, options)
			end
			return nil
		end)
		if pending[player] == travel and (not sent or message) then
			fail(player, if sent then message else "Could not travel. Please try again.")
		end
	end)
	action.Parent = shared
end

return MoonParty
