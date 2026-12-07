local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Config = require(shared.CosmeticsConfig)
local CosmeticsReceipts = require(script.Parent.CosmeticsReceipts)
local CosmeticsStore = require(script.Parent.CosmeticsStore)
local PassService = require(script.Parent.PassService)
local Passes = require(shared.Passes)

local preview = RunService:IsStudio() and game.PlaceId == 0
local hasPass = Config.configured(Config.GoldSuitPassId)
local hasProduct = Config.configured(Config.StardustProductId)
local duration = Config.StardustMinutes * 60
local store = hasProduct and not preview and CosmeticsStore.open() or nil
local joined = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "CosmeticsShop"
remote:SetAttribute("StudioPreview", preview)

local function displayEffects(player, character)
	local gold = character:FindFirstChild("Lunar Gold Trim")
	if player:GetAttribute("LunarGoldOwned") and player:GetAttribute("LunarGoldEquipped") then
		if not gold then
			gold = Instance.new("Highlight")
			gold.Name = "Lunar Gold Trim"
			gold.DepthMode = Enum.HighlightDepthMode.Occluded
			gold.FillColor = Color3.fromRGB(245, 177, 70)
			gold.FillTransparency = 0.86
			gold.OutlineColor = Color3.fromRGB(255, 217, 155)
			gold.OutlineTransparency = 0.32
			gold.Parent = character
		end
	elseif gold then
		gold:Destroy()
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local stardust = root:FindFirstChild("Stardust Wake")
	if (player:GetAttribute("LunarStardustUntil") or 0) > os.time() then
		if not stardust then
			stardust = Instance.new("ParticleEmitter")
			stardust.Name = "Stardust Wake"
			stardust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			stardust.Color = ColorSequence.new(Color3.fromRGB(170, 135, 255), Color3.fromRGB(148, 232, 255))
			stardust.LightEmission = 0.6
			stardust.Lifetime = NumberRange.new(0.6, 1.1)
			stardust.Rate = 5
			stardust.Speed = NumberRange.new(0.8, 1.7)
			stardust.SpreadAngle = Vector2.new(90, 60)
			stardust.Size = NumberSequence.new(0.25, 0)
			stardust.Parent = root
		end
	elseif stardust then
		stardust:Destroy()
	end
end

local function refresh(player)
	if player.Character then
		displayEffects(player, player.Character)
	end
end

local function activateUntil(player, expiresAt)
	if expiresAt <= (player:GetAttribute("LunarStardustUntil") or 0) then
		return
	end
	player:SetAttribute("LunarStardustUntil", expiresAt)
	if expiresAt > os.time() then
		task.delay(expiresAt - os.time() + 0.5, function()
			if player.Parent == Players then
				refresh(player)
			end
		end)
	end
end

local function markOwned(player)
	if not player:GetAttribute("LunarGoldOwned") then
		player:SetAttribute("LunarGoldOwned", true)
		player:SetAttribute("LunarGoldEquipped", true)
	end
end

local function join(player)
	if joined[player] then
		return
	end
	joined[player] = { lastAction = -math.huge }
	for _, attribute in { "LunarGoldOwned", "LunarGoldEquipped", "LunarStardustUntil" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			refresh(player)
		end)
	end
	player.CharacterAdded:Connect(function(character)
		if character:WaitForChild("HumanoidRootPart", 10) and player.Character == character then
			displayEffects(player, character)
		end
	end)
	if hasPass and not preview then
		task.spawn(function()
			for attempt = 1, 3 do
				local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService,
					player.UserId, Config.GoldSuitPassId)
				if player.Parent ~= Players then
					return
				end
				if ok then
					if owned then
						markOwned(player)
					end
					return
				end
				if attempt < 3 then
					task.wait(2 ^ attempt)
				end
			end
		end)
	end
	if store then
		task.spawn(function()
			for attempt = 1, 3 do
				local ok, expiresAt = store.load(player.UserId)
				if player.Parent ~= Players then
					return
				end
				if ok then
					activateUntil(player, expiresAt)
					return
				end
				if attempt < 3 then
					task.wait(2 ^ attempt)
				end
			end
		end)
	end
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	joined[player] = nil
end)
for _, player in Players:GetPlayers() do
	join(player)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if hasPass and not preview and passId == Config.GoldSuitPassId and purchased then
		markOwned(player)
	end
end)

MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if receipt.ProductId == Passes.byKey.moon.id then
		return if PassService.process(receipt, player) then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not store then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local granted, expiresAt = CosmeticsReceipts.process(receipt, Config.StardustProductId, os.time(), duration, store.update)
	if not granted then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if player.Parent == Players then
		activateUntil(player, expiresAt)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

remote.OnServerEvent:Connect(function(player, action)
	local state = joined[player]
	if not state or os.clock() - state.lastAction < 0.5 then
		return
	end
	state.lastAction = os.clock()
	if action == "ToggleGold" and player:GetAttribute("LunarGoldOwned") then
		player:SetAttribute("LunarGoldEquipped", not player:GetAttribute("LunarGoldEquipped"))
	elseif preview and action == "PreviewGold" then
		markOwned(player)
	elseif preview and action == "PreviewStardust" then
		activateUntil(player, math.max(os.time(), player:GetAttribute("LunarStardustUntil") or 0) + duration)
	end
end)
remote.Parent = shared
