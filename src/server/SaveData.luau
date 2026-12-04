--!strict
local SaveData = {}

local VERSION = 2
local MAX_SAFE_INTEGER = 2 ^ 53 - 1

export type Profile = {
	version: number,
	credits: number,
	toolLevel: number,
	packLevel: number,
	rebirths: number,
	revision: string,
}

function SaveData.encode(credits: number, toolLevel: number, packLevel: number, revision: string, rebirths: number?): Profile
	return {
		version = VERSION,
		credits = credits,
		toolLevel = toolLevel,
		packLevel = packLevel,
		rebirths = rebirths or 0,
		revision = revision,
	}
end

local function isIntegerInRange(value: unknown, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max and value % 1 == 0
end

function SaveData.decode(raw: any, maxToolLevel: number, maxPackLevel: number): Profile?
	if raw == nil then
		return SaveData.encode(0, 1, 1, "")
	end
	if type(raw) ~= "table" or (raw.version ~= 1 and raw.version ~= VERSION)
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
	return SaveData.encode(raw.credits, math.min(raw.toolLevel, maxToolLevel), math.min(raw.packLevel, maxPackLevel), raw.revision, rebirths)
end

function SaveData.acceptsWrite(current: Profile?, expected: Profile, pending: Profile): boolean
	return current ~= nil and (current.revision == expected.revision or current.revision == pending.revision)
end

return SaveData
