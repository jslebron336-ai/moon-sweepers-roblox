--!strict
local CameraConfig = { DefaultMode = "FirstPerson" }

function CameraConfig.validMode(value: unknown): boolean
	return value == "FirstPerson" or value == "ThirdPerson"
end

function CameraConfig.isFirstPerson(mode: string, driving: boolean): boolean
	return mode == "FirstPerson" and not driving
end

function CameraConfig.toggleMode(mode: string, driving: boolean): string?
	if driving then return nil end
	return if mode == "FirstPerson" then "ThirdPerson" else "FirstPerson"
end

function CameraConfig.clampAim(x: number, z: number, reach: number): (number?, number?)
	local distance = math.sqrt(x * x + z * z)
	if not (distance > 0 and distance < math.huge) then
		return nil, nil
	end
	local scale = math.min(1, reach / distance)
	return x * scale, z * scale
end

function CameraConfig.toolInset(width: number, height: number, fieldOfView: number, depth: number,
	touch: boolean, swing: number): number
	local halfWidth = depth * math.tan(math.rad(fieldOfView * 0.5)) * width / math.max(1, height)
	local inset = math.min(if touch then 0.91 else 0.77, halfWidth * 0.7)
	return inset * (1 + swing * 0.08)
end

return CameraConfig
