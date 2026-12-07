--!strict
local Settings = {}

Settings.safeGroundCooldown = 60
Settings.defaultVolume = 100

function Settings.validVolume(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value <= 100 and value % 1 == 0
end

function Settings.volume(value: any): number
	return if Settings.validVolume(value) then value else Settings.defaultVolume
end

function Settings.stepVolume(volume: number, direction: number): number
	return math.clamp(volume + direction * 5, 0, 100)
end

function Settings.cooldownRemaining(deadline: number?, now: number): number
	return math.max(0, math.ceil((deadline or now) - now))
end

return Settings
