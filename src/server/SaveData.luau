--!strict
local SaveData = {}
local Factory = if script then require(game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers").Factory) else require("../shared/Factory")
local Guidance = if script then require(game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers").ProgressionGuidance) else require("../shared/ProgressionGuidance")
local Moon = if script then require(game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers").PersistentMoon) else require("../shared/PersistentMoon")
local Tree = if script then require(game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers").UpgradeTree) else require("../shared/UpgradeTree")

local VERSION = 7
local MAX_SAFE_INTEGER = 2 ^ 53 - 1
type Cargo = { input: { [string]: number }, output: { [string]: number } }
type Build = { kind: string, zone: number, column: number, row: number, rotation: number, cargo: Cargo? }

export type Profile = {
	version: number,
	credits: number,
	toolLevel: number,
	packLevel: number,
	rebirths: number,
	revision: string,
	builds: { Build },
	cameraMode: string?,
	onboardingSkipped: boolean?,
	onboardingMilestones: number?,
	factorySalvage: { [string]: Cargo },
	guidance: Guidance.Preferences,
	moon: Moon.Snapshot?,
	moonEpoch: number?,
	runUpgrades: { [string]: number },
}

function SaveData.copyBuild(build: Build): Build
	return { kind = build.kind, zone = build.zone, column = build.column, row = build.row, rotation = build.rotation,
		cargo = if build.zone == 0 then Factory.copyCargo(build.kind, build.cargo, false) else nil }
end

function SaveData.encode(credits: number, toolLevel: number, packLevel: number, revision: string, rebirths: number?, builds: { Build }?, cameraMode: string?, onboardingSkipped: boolean?, onboardingMilestones: number?, factorySalvage: any?, guidance: any?, moon: Moon.Snapshot?, moonEpoch: number?, runUpgrades: any?): Profile
	local placements = {}
	if builds then
		for _, build in builds do
			table.insert(placements, SaveData.copyBuild(build))
		end
	end
	return {
		version = VERSION,
		credits = credits,
		toolLevel = toolLevel,
		packLevel = packLevel,
		rebirths = rebirths or 0,
		revision = revision,
		builds = placements,
		cameraMode = cameraMode,
		onboardingSkipped = onboardingSkipped == true,
		onboardingMilestones = onboardingMilestones or 0,
		factorySalvage = Factory.copySalvage(factorySalvage),
		guidance = Guidance.preferences(guidance),
		moon = if moon then table.clone(moon) else nil,
		moonEpoch = moonEpoch,
		runUpgrades = Tree.levels(runUpgrades),
	}
end

local function isIntegerInRange(value: unknown, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max and value % 1 == 0
end

function SaveData.decode(raw: any, maxToolLevel: number, maxPackLevel: number, validBuilds: (any) -> boolean, validCameraMode: ((unknown) -> boolean)?, moonTotals: { number }?): Profile?
	if raw == nil then
		return SaveData.encode(0, 1, 1, "")
	end
	if type(raw) ~= "table" or (raw.version ~= 1 and raw.version ~= 2 and raw.version ~= 3 and raw.version ~= 4
			and raw.version ~= 5 and raw.version ~= 6 and raw.version ~= VERSION)
		or not isIntegerInRange(raw.credits, 0, MAX_SAFE_INTEGER)
		or not isIntegerInRange(raw.toolLevel, 1, MAX_SAFE_INTEGER)
		or not isIntegerInRange(raw.packLevel, 1, MAX_SAFE_INTEGER)
		or type(raw.revision) ~= "string" or raw.revision == "" then
		return nil
	end
	local rebirths = if raw.version == 1 then 0 else raw.rebirths
	if not isIntegerInRange(rebirths, 0, MAX_SAFE_INTEGER) then
		return nil
	end
	local builds = nil
	if raw.version >= 3 then
		if not validBuilds(raw.builds) then
			return nil
		end
		builds = raw.builds
	end
	local moon = nil
	if raw.version >= 6 and raw.moon ~= nil then
		moon = if moonTotals then Moon.decode(raw.moon, moonTotals) else nil
		if not moon then return nil end
	end
	return SaveData.encode(raw.credits, math.min(raw.toolLevel, maxToolLevel), math.min(raw.packLevel, maxPackLevel),
		raw.revision, rebirths, builds, if validCameraMode and validCameraMode(raw.cameraMode) then raw.cameraMode else nil,
		raw.onboardingSkipped == true, if isIntegerInRange(raw.onboardingMilestones, 0, 2047) then raw.onboardingMilestones else 0,
		raw.factorySalvage, raw.guidance, moon, if isIntegerInRange(raw.moonEpoch, 1, MAX_SAFE_INTEGER) then raw.moonEpoch else nil,
		if raw.version >= 7 then raw.runUpgrades else nil)
end

function SaveData.sameSalvage(left: { [string]: Cargo }, right: { [string]: Cargo }): boolean
	for _, kind in Factory.Balance.order do
		if not Factory.sameCargo(left[kind], right[kind]) then return false end
	end
	return true
end

function SaveData.sameBuilds(left: { Build }, right: { Build }): boolean
	if #left ~= #right then
		return false
	end
	for index, build in left do
		local other = right[index]
		if build.kind ~= other.kind or build.zone ~= other.zone or build.column ~= other.column
			or build.row ~= other.row or build.rotation ~= other.rotation or not Factory.sameCargo(build.cargo, other.cargo) then
			return false
		end
	end
	return true
end

function SaveData.acceptsWrite(current: Profile?, expected: Profile, pending: Profile): boolean
	return current ~= nil and (current.revision == expected.revision or current.revision == pending.revision)
end

return SaveData
