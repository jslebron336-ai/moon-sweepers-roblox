--!strict
local SaveData = {}

local VERSION = 3
local MAX_SAFE_INTEGER = 2 ^ 53 - 1
type Build = { kind: string, zone: number, column: number, row: number, rotation: number }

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
}

function SaveData.encode(credits: number, toolLevel: number, packLevel: number, revision: string, rebirths: number?, builds: { Build }?, cameraMode: string?, onboardingSkipped: boolean?, onboardingMilestones: number?): Profile
	local placements = {}
	if builds then
		for _, build in builds do
			table.insert(placements, { kind = build.kind, zone = build.zone, column = build.column, row = build.row, rotation = build.rotation })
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
	}
end

local function isIntegerInRange(value: unknown, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max and value % 1 == 0
end

function SaveData.decode(raw: any, maxToolLevel: number, maxPackLevel: number, validBuilds: (any) -> boolean, validCameraMode: ((unknown) -> boolean)?): Profile?
	if raw == nil then
		return SaveData.encode(0, 1, 1, "")
	end
	if type(raw) ~= "table" or (raw.version ~= 1 and raw.version ~= 2 and raw.version ~= VERSION)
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
	if raw.version == VERSION then
		if not validBuilds(raw.builds) then
			return nil
		end
		builds = raw.builds
	end
	return SaveData.encode(raw.credits, math.min(raw.toolLevel, maxToolLevel), math.min(raw.packLevel, maxPackLevel),
		raw.revision, rebirths, builds, if validCameraMode and validCameraMode(raw.cameraMode) then raw.cameraMode else nil,
		raw.onboardingSkipped == true, if isIntegerInRange(raw.onboardingMilestones, 0, 2047) then raw.onboardingMilestones else 0)
end

function SaveData.sameBuilds(left: { Build }, right: { Build }): boolean
	if #left ~= #right then
		return false
	end
	for index, build in left do
		local other = right[index]
		if build.kind ~= other.kind or build.zone ~= other.zone or build.column ~= other.column
			or build.row ~= other.row or build.rotation ~= other.rotation then
			return false
		end
	end
	return true
end

function SaveData.acceptsWrite(current: Profile?, expected: Profile, pending: Profile): boolean
	return current ~= nil and (current.revision == expected.revision or current.revision == pending.revision)
end

return SaveData
