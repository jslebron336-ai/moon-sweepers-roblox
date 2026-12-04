local DroneModel = {}

local shell = Color3.fromRGB(215, 228, 244)
local dark = Color3.fromRGB(34, 47, 68)
local glow = Color3.fromRGB(130, 227, 255)
local amber = Color3.fromRGB(255, 151, 61)

local function piece(parent, name, size, position, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = CFrame.new(position)
	part.Color = color
	part.Material = material
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

function DroneModel.create(position, parent)
	local model = Instance.new("Model")
	model.Name = "Kestrel / Survey Drone"
	local body = piece(model, "Ceramic chassis", Vector3.new(1.7, 1.05, 1.92), Vector3.zero,
		shell, Enum.Material.Metal, Enum.PartType.Ball)
	model.PrimaryPart = body
	piece(model, "Identification beacon", Vector3.new(0.46, 0.22, 0.54), Vector3.new(0, 0.55, 0.12),
		amber, Enum.Material.Neon, Enum.PartType.Ball)
	piece(model, "Sensor visor", Vector3.new(1.05, 0.48, 0.44), Vector3.new(0, 0, -0.81),
		dark, Enum.Material.Metal, Enum.PartType.Ball)
	for _, side in {-1, 1} do
		piece(model, "Optic", Vector3.new(0.18, 0.15, 0.10), Vector3.new(side * 0.24, 0.02, -1.014),
			amber, Enum.Material.Neon, Enum.PartType.Ball)
		piece(model, "Wing", Vector3.new(0.72, 0.12, 0.37), Vector3.new(side, 0.05, 0.12),
			dark, Enum.Material.Metal)
		piece(model, "Thruster housing", Vector3.new(0.57, 0.44, 0.85), Vector3.new(side * 1.29, 0, 0.12),
			shell, Enum.Material.Metal, Enum.PartType.Ball)
		piece(model, "Thruster band", Vector3.new(0.49, 0.12, 0.74), Vector3.new(side * 1.29, -0.16, 0.12),
			glow, Enum.Material.Neon, Enum.PartType.Ball)
	end

	local nozzle = Instance.new("Attachment")
	nozzle.Position = Vector3.new(0, -0.49, 0)
	nozzle.Parent = body
	local endpoint = piece(model, "Sweep target", Vector3.one * 0.1, Vector3.zero, glow, Enum.Material.Neon)
	endpoint.Transparency = 1
	local target = Instance.new("Attachment")
	target.Parent = endpoint
	local beam = Instance.new("Beam")
	beam.Attachment0 = nozzle
	beam.Attachment1 = target
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(glow)
	beam.Transparency = NumberSequence.new(0.18, 0.72)
	beam.LightEmission = 1
	beam.Width0 = 0.17
	beam.Width1 = 0.92
	beam.Enabled = false
	beam.Parent = nozzle

	model:PivotTo(position)
	model.Parent = parent
	return {model = model, beam = beam, target = endpoint}
end

function DroneModel.update(drone, pose, hit)
	drone.model:PivotTo(pose)
	drone.beam.Enabled = hit ~= nil
	if hit then
		drone.target.Position = hit
	end
end

return DroneModel
