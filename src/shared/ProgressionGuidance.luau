--!strict
local Guidance = {}
local Settings = if script then require(script.Parent.MissionSettings) else require("./MissionSettings")
Guidance.ZoneDuration = 60

export type Preferences = { guide: string?, archiveSeen: boolean, rebirthSeen: boolean, music: number, sfx: number }

function Guidance.validMode(mode: unknown): boolean
	return mode == "Auto" or mode == "On" or mode == "Off"
end

function Guidance.preferences(raw: any): Preferences
	if type(raw) ~= "table" then raw = {} end
	return {
		guide = if Guidance.validMode(raw.guide) and raw.guide ~= "Auto" then raw.guide else nil,
		archiveSeen = raw.archiveSeen == true,
		rebirthSeen = raw.rebirthSeen == true,
		music = Settings.volume(raw.music),
		sfx = Settings.volume(raw.sfx),
	}
end

function Guidance.same(a: Preferences, b: Preferences): boolean
	return a.guide == b.guide and a.archiveSeen == b.archiveSeen and a.rebirthSeen == b.rebirthSeen
		and a.music == b.music and a.sfx == b.sfx
end

function Guidance.showLine(mode: string?, toolLevel: number, zoneGuide: boolean): boolean
	return zoneGuide or mode == "On" or ((mode == nil or mode == "Auto") and toolLevel < 3)
end

function Guidance.nextMode(mode: string?): string
	return if mode == "On" then "Off" elseif mode == "Off" then "Auto" else "On"
end

function Guidance.zoneActive(index: number?, untilTime: number?, now: number): number?
	return if index and untilTime and now < untilTime then index else nil
end

function Guidance.justUnlocked(previous: number, current: number, required: number): boolean
	return previous < required and current >= required
end

function Guidance.nextIntro(archiveOpened: boolean, archiveSeen: boolean, rebirthAvailable: boolean, rebirthSeen: boolean): string?
	if archiveOpened and not archiveSeen then return "Archive" end
	if rebirthAvailable and not rebirthSeen then return "Rebirth" end
	return nil
end

function Guidance.objective(tutorial: string?, toolLevel: number, maxLevel: number, shards: number, archiveSeen: boolean,
	dismissed: { [string]: boolean }?): string?
	if toolLevel == maxLevel and not (dismissed and dismissed.Rebirth) then return "Rebirth" end
	if tutorial and tutorial ~= "Done" then return tutorial end
	return if shards > 0 and not archiveSeen and not (dismissed and dismissed.Archive) then "Archive" else nil
end

return Guidance
