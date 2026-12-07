local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local CameraConfig = require(shared:WaitForChild("CameraConfig"))
local Guidance = require(shared.ProgressionGuidance)
local MoonSlots = require(shared.MoonSlots)
local Moon = require(shared.PersistentMoon)
local Tree = require(shared.UpgradeTree)
local SaveData = require(script.Parent.SaveData)

local STORE_NAME = "MoonSweepersProgress"
local MAX_ATTEMPTS = 3
local ProgressStore = {}
local moonTotals = {}
for index, zone in Rules.Zones do moonTotals[index] = zone.rows * zone.columns end

local function decode(raw)
	return SaveData.decode(raw, #Rules.Tools, #Rules.Packs, Rules.validSavedBuilds, CameraConfig.validMode, moonTotals)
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

function ProgressStore.load(userId, slot)
	local key = MoonSlots.key(userId, slot)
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

local function sameProgress(profile, credits, toolLevel, packLevel, rebirths, builds, cameraMode, onboardingSkipped, onboardingMilestones, factorySalvage, guidance, moon, moonEpoch, runUpgrades)
	return profile.credits == credits and profile.toolLevel == toolLevel and profile.packLevel == packLevel and profile.rebirths == rebirths
		and SaveData.sameBuilds(profile.builds, builds)
		and profile.cameraMode == cameraMode
		and profile.onboardingSkipped == onboardingSkipped
		and profile.onboardingMilestones == onboardingMilestones
		and SaveData.sameSalvage(profile.factorySalvage, factorySalvage)
		and Guidance.same(profile.guidance, guidance)
		and Moon.same(profile.moon, moon)
		and profile.moonEpoch == moonEpoch
		and Tree.same(profile.runUpgrades, runUpgrades)
end

function ProgressStore.save(session, credits, toolLevel, packLevel, rebirths, builds, cameraMode, onboardingSkipped, onboardingMilestones, factorySalvage, guidance, moon, moonEpoch, runUpgrades)
	local saved = session.saved
	if not session.pending then
		if sameProgress(saved, credits, toolLevel, packLevel, rebirths, builds, cameraMode, onboardingSkipped, onboardingMilestones, factorySalvage, guidance, moon, moonEpoch, runUpgrades) then
			return "saved"
		end
		session.pending = SaveData.encode(credits, toolLevel, packLevel, HttpService:GenerateGUID(false), rebirths, builds, cameraMode,
			onboardingSkipped, onboardingMilestones, factorySalvage, guidance, moon, moonEpoch, runUpgrades)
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
	if not sameProgress(pending, credits, toolLevel, packLevel, rebirths, builds, cameraMode, onboardingSkipped, onboardingMilestones, factorySalvage, guidance, moon, moonEpoch, runUpgrades) then
		return "behind"
	end
	return "saved"
end

return ProgressStore
