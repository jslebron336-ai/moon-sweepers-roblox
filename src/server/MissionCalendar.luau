local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local MissionLedger = require(script.Parent.MissionLedger)
local MissionLedgerStore = require(script.Parent.MissionLedgerStore)
local MissionCalendar = {}

local refreshInterval = 60
local rankLimit = 5

function MissionCalendar.start(shared)
	local store = MissionLedgerStore.open()
	local active = {}
	local names = {}
	local leaderboard
	local closing = false
	local remote = Instance.new("RemoteEvent")
	remote.Name = "MissionCalendar"

	local function day()
		return MissionLedger.day(os.time())
	end

	local function send(player, state)
		remote:FireClient(player, state.ready and MissionLedger.snapshot(state.record, day()) or nil,
			leaderboard, state.lifetime, store.preview)
	end

	local function refreshBoard()
		local ok, entries = store.top(rankLimit)
		if not ok then
			return
		end
		local board = {}
		for _, entry in entries do
			local id = tonumber(entry.key)
			if id then
				local player = Players:GetPlayerByUserId(id)
				if player then
					names[id] = player.DisplayName
				elseif not names[id] then
					local found, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
					if found then
						names[id] = name
					end
				end
				table.insert(board, { name = names[id] or "Pilot " .. id, dust = entry.value })
			end
		end
		leaderboard = board
	end

	local function saveDust(player, state)
		if state.saving or state.savedDust == state.dust then
			return
		end
		state.saving = true
		local count = state.dust
		local ok, total = store.saveDust(player.UserId, state.sessionId, count, day())
		if ok then
			state.savedDust = count
		end
		state.lifetime = math.max(total or 0, state.lifetime)
		state.saving = false
	end

	local function leave(player)
		local state = active[player]
		if not state or state.leaving then
			return
		end
		state.leaving = true
		while state.saving do
			task.wait()
		end
		saveDust(player, state)
		active[player] = nil
	end

	local function load(player, state)
		local ok, record = store.load(player.UserId)
		if ok then
			state.ready = true
			state.record = record
			state.lifetime = math.max(state.lifetime, record and record.dust or 0)
		end
	end

	local function join(player)
		if active[player] or closing then
			return
		end
		local state = { dust = 0, savedDust = 0, lifetime = 0, requestAt = {}, busy = true,
			sessionId = HttpService:GenerateGUID(false) }
		active[player] = state
		load(player, state)
		state.busy = false
		if active[player] == state and not state.leaving then
			send(player, state)
		end
	end

	remote.OnServerEvent:Connect(function(player, action)
		local state = active[player]
		if closing or not state or state.leaving or state.busy or (action ~= "open" and action ~= "claim") then
			return
		end
		local now = os.clock()
		if now - (state.requestAt[action] or -math.huge) < 0.65 then
			return
		end
		state.requestAt[action] = now
		state.busy = true
		if not state.ready then
			load(player, state)
		end
		local today = day()
		if action == "claim" and state.ready and not MissionLedger.snapshot(state.record, today).claimed then
			local ok, record = store.claim(player.UserId, today)
			state.ready = ok
			if ok then
				state.record = record
			end
		end
		state.busy = false
		if active[player] == state and not state.leaving then
			send(player, state)
		end
	end)
	remote.Parent = shared

	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end

	task.spawn(function()
		while not closing do
			for player, state in active do
				if not state.leaving then
					saveDust(player, state)
				end
			end
			refreshBoard()
			for player, state in active do
				if not state.leaving then
					send(player, state)
				end
			end
			task.wait(if store.preview then 5 else refreshInterval)
		end
	end)

	game:BindToClose(function()
		closing = true
		local deadline = os.clock() + 25
		for player in active do
			task.defer(leave, player)
		end
		while next(active) and os.clock() < deadline do
			task.wait()
		end
	end)

	return {
		recordDust = function(player, amount)
			local state = active[player]
			if state and not state.leaving then
				state.dust += amount
			end
		end,
		saleBonus = function(player)
			local state = active[player]
			local reward = state and state.ready and MissionLedger.snapshot(state.record, day())
			return if reward and reward.claimed then reward.bonus else 0
		end,
	}
end

return MissionCalendar
