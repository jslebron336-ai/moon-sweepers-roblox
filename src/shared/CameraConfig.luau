--!strict
local CameraConfig = { DefaultMode = "FirstPerson", RegolithSurfaceY = 0.79 }

function CameraConfig.validMode(value: unknown): boolean
	return value == "FirstPerson" or value == "ThirdPerson"
end

function CameraConfig.clampAim(x: number, z: number, reach: number): (number?, number?)
	local distance = math.sqrt(x * x + z * z)
	if not (distance > 0 and distance < math.huge) then
		return nil, nil
	end
	local scale = math.min(1, reach / distance)
	return x * scale, z * scale
end

return CameraConfig
