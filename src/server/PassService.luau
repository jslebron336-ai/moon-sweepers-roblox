local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage").MoonSweepers
local Config = require(shared.Passes)
local Receipts = require(script.Parent.MoonPassReceipts)

local Service = {}
local product = Config.byKey.moon.id
local preview = RunService:IsStudio() and game.PlaceId == 0
local store = if product > 0 and not preview then DataStoreService:GetDataStore("MoonSweepersMoonPurchasesV1") else nil
local sessions = {}
local remote = Instance.new("RemoteEvent")
remote.Name = "ConvenienceShop"
remote:SetAttribute("StudioPreview", preview)
remote.Parent = shared

local function sync(player, state)
	local now = os.time()
	if state.prompt and now >= state.prompt.expiresAt then
		state.prompt = nil
		-- A late close event has no token and could cancel a newer prompt.
		state.ignorePromptClosed = true
	end
	local granted = state.target and state.record and state.record.grants[state.target] == true
	local canister = Config.owns(state.owned, "infinite") or granted == true
	for _, item in Config.order do
		player:SetAttribute("MoonPass_" .. item.key, if item.product then granted == true else Config.owns(state.owned, item.key))
	end
	player:SetAttribute("MoonInfiniteCanister", canister)
	player:SetAttribute("MoonPassesReady", state.ready == true)
	player:SetAttribute("MoonCanBuyTemporary", state.target ~= nil and state.record ~= nil and not canister
		and (state.record.credits or 0) == 0 and not state.prompt and not Receipts.active(state.record, now))
	local pending = Receipts.active(state.record, now)
	local deadline = math.max(state.prompt and state.prompt.expiresAt or 0, pending and pending.expiresAt or 0)
	if deadline > now and state.refreshAt ~= deadline then
		state.refreshAt = deadline
		task.delay(deadline - now, function()
			if sessions[player] ~= state or state.refreshAt ~= deadline then return end
			state.refreshAt = nil
			sync(player, state)
		end)
	end
end

local function adopt(player, state, record)
	if sessions[player] ~= state or not record then return end
	if not state.record or (record.revision or 0) >= (state.record.revision or 0) then
		state.record = record
		sync(player, state)
	end
end

local function canApply(state, target)
	return target and state.target == target and state.ready and not Config.owns(state.owned, "infinite")
		and state.record and not state.record.grants[target] and (state.record.credits or 0) > 0
end

local function applyCredit(player, state)
	local target = state.target
	if not store or state.applying or not canApply(state, target) then return end
	state.applying = true
	task.spawn(function()
		local applied
		local ok, record = pcall(store.UpdateAsync, store, tostring(player.UserId), function(old)
			applied = false
			if sessions[player] ~= state or not canApply(state, target) or not old then return nil end
			local updated = Receipts.applyCredit(old, target)
			applied = updated ~= nil
			return updated or old
		end)
		state.applying = false
		if sessions[player] ~= state then return end
		if ok then
			adopt(player, state, record)
			if record and applied and state.target == target then state.onCredit() end
		else
			task.delay(5, function()
				if sessions[player] == state then applyCredit(player, state) end
			end)
		end
	end)
end

function Service.attach(player, slot, epoch, onCredit)
	local state = { owned = {}, target = if slot then Receipts.target(slot, epoch) else nil, onCredit = onCredit }
	sessions[player] = state
	if preview then
		state.target = Receipts.target(slot or 1, epoch or 0)
		state.record = { grants = {}, receipts = {} }
		state.ready = true
	end
	sync(player, state)
	if preview then return end
	task.spawn(function()
		local ready = true
		for _, item in Config.order do
			if not item.product and item.id > 0 then
				local ok, owned
				for attempt = 1, 3 do
					ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, item.id)
					if ok or sessions[player] ~= state then break end
					if attempt < 3 then task.wait(2 ^ attempt) end
				end
				if sessions[player] ~= state then return end
				if ok and owned then state.owned[item.key] = true end
				ready = ready and ok
			end
		end
		state.ready = ready
		sync(player, state)
		applyCredit(player, state)
	end)
	if store and state.target then
		task.spawn(function()
			local ok, record = pcall(store.GetAsync, store, tostring(player.UserId))
			if ok and sessions[player] == state and not state.record then
				adopt(player, state, record or { grants = {}, receipts = {} })
				applyCredit(player, state)
			end
		end)
	end
end

function Service.canReset(player)
	local state = sessions[player]
	local now = os.time()
	local pending = state and Receipts.active(state.record, now)
	return not state or not ((state.busyUntil or 0) > now or state.applying
		or (state.target and store and not state.record)
		or (pending and pending.target == state.target))
end

function Service.nextMoon(player, slot, epoch)
	local state = sessions[player]
	if state then
		state.target = if slot then Receipts.target(slot, epoch) else nil
		sync(player, state)
		applyCredit(player, state)
	end
end

function Service.detach(player)
	sessions[player] = nil
end

function Service.process(receipt, player)
	if not store or receipt.ProductId ~= product or type(receipt.PurchaseId) ~= "string" or receipt.PurchaseId == "" then
		return false
	end
	local ok, record = pcall(store.UpdateAsync, store, tostring(receipt.PlayerId), function(old)
		return Receipts.grant(old, receipt.PurchaseId, os.time())
	end)
	if not ok or not record or not record.receipts[receipt.PurchaseId] then return false end
	local state = sessions[player]
	if state then
		adopt(player, state, record)
		applyCredit(player, state)
	end
	return true
end

local function cancel(player, state, token)
	local ok, record = pcall(store.UpdateAsync, store, tostring(player.UserId), function(old)
		return Receipts.cancel(old, token)
	end)
	if ok then adopt(player, state, record) end
end

remote.OnServerEvent:Connect(function(player, key)
	local state = sessions[player]
	local item = if type(key) == "string" then Config.byKey[key] else nil
	if not state or not item or not state.ready then return end
	if Config.owns(state.owned, key) then return end
	local now = os.time()
	sync(player, state)
	if (state.busyUntil or 0) > now or state.prompt then return end
	if item.product and not player:GetAttribute("MoonCanBuyTemporary") then return end
	if preview then
		if item.product then state.record.grants[state.target] = true else state.owned[key] = true end
		sync(player, state)
		return
	end
	if item.id <= 0 then return end
	if not item.product then
		pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, player, item.id)
		return
	end
	if not store then return end
	local deadline = now + Receipts.timeout
	state.busyUntil = deadline
	local token = HttpService:GenerateGUID(false)
	local target = state.target
	local ok, record = pcall(store.UpdateAsync, store, tostring(player.UserId), function(old)
		if os.time() >= deadline or sessions[player] ~= state or target ~= state.target then return nil end
		return Receipts.intent(old, target, token, now) or old
	end)
	if sessions[player] ~= state then
		if ok and record and record.pending and record.pending.token == token then
			cancel(player, state, token)
		end
		return
	end
	if state.busyUntil == deadline then state.busyUntil = nil end
	if not ok or not record then return end
	adopt(player, state, record)
	local pending = state.record and state.record.pending
	if pending and pending.token == token then
		if state.target ~= target or not Receipts.active(state.record, os.time()) then
			cancel(player, state, token)
		else
			state.prompt = pending
			sync(player, state)
			if not pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, product) then
				state.prompt = nil
				cancel(player, state, token)
			end
		end
	end
	applyCredit(player, state)
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, purchased)
	local state = sessions[player]
	if not state or preview or not purchased then return end
	for _, item in Config.order do
		if not item.product and item.id > 0 and item.id == id then
			state.owned[item.key] = true
			sync(player, state)
			return
		end
	end
end)

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, id, purchased)
	if not store or id ~= product then return end
	local player = Players:GetPlayerByUserId(userId)
	local state = player and sessions[player]
	if not state or not state.prompt or state.ignorePromptClosed then return end
	local prompt = state.prompt
	sync(player, state)
	if state.prompt == prompt then
		state.prompt = nil
		sync(player, state)
		if not purchased then cancel(player, state, prompt.token) end
	end
end)

return Service
