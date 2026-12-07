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
	local granted = state.target and state.record and state.record.grants[state.target] == true
	local canister = Config.owns(state.owned, "infinite") or granted == true
	for _, item in Config.order do
		player:SetAttribute("MoonPass_" .. item.key, if item.product then granted == true else Config.owns(state.owned, item.key))
	end
	player:SetAttribute("MoonInfiniteCanister", canister)
	player:SetAttribute("MoonPassesReady", state.ready == true)
	player:SetAttribute("MoonCanBuyTemporary", state.target ~= nil and state.record ~= nil and not canister
		and not state.record.pending)
end

function Service.attach(player, slot, epoch)
	local state = { owned = {}, target = if slot then Receipts.target(slot, epoch) else nil }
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
	end)
	if store and state.target then
		task.spawn(function()
			local ok, record = pcall(store.GetAsync, store, tostring(player.UserId))
			if ok and sessions[player] == state and not state.record then
				state.record = record or { grants = {}, receipts = {} }
				sync(player, state)
			end
		end)
	end
end

function Service.canReset(player)
	local state = sessions[player]
	local pending = state and state.record and state.record.pending
	return not state or not (state.busy or (state.target and store and not state.record)
		or (pending and pending.target == state.target))
end

function Service.nextMoon(player, slot, epoch)
	local state = sessions[player]
	if state then
		state.target = if slot then Receipts.target(slot, epoch) else nil
		sync(player, state)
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
		return Receipts.grant(old, receipt.PurchaseId)
	end)
	if not ok or not record or not record.receipts[receipt.PurchaseId] then return false end
	local state = sessions[player]
	if state then
		state.record = record
		sync(player, state)
	end
	return true
end

local function cancel(player, state)
	local token = state.prompt
	state.prompt = nil
	if not token then return end
	local ok, record = pcall(store.UpdateAsync, store, tostring(player.UserId), function(old)
		return Receipts.cancel(old, token)
	end)
	if ok and record and sessions[player] == state then
		state.record = record
		sync(player, state)
	end
end

remote.OnServerEvent:Connect(function(player, key)
	local state = sessions[player]
	local item = if type(key) == "string" then Config.byKey[key] else nil
	if not state or not item or state.busy or state.prompt or not state.ready then return end
	if Config.owns(state.owned, key) then return end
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
	state.busy = true
	local token = HttpService:GenerateGUID(false)
	local target = state.target
	local ok, record = pcall(store.UpdateAsync, store, tostring(player.UserId), function(old)
		return Receipts.intent(old, target, token)
	end)
	if sessions[player] ~= state then return end
	if ok and record and record.pending and record.pending.token == token then
		state.record, state.prompt = record, record.pending.token
		sync(player, state)
		if not pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, product) then cancel(player, state) end
	end
	state.busy = false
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
	if not state or not state.prompt then return end
	if purchased then
		state.prompt = nil
	else
		state.busy = true
		cancel(player, state)
		state.busy = false
	end
end)

return Service
