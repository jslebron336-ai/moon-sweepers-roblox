local Players = game:GetService("Players")

local player = Players.LocalPlayer
local cargo = player:WaitForChild("leaderstats"):WaitForChild("Dust")
local effect = Instance.new("Part")
effect.Name = "Local regolith plume"
effect.Size = Vector3.one * 0.1
effect.Anchored = true
effect.CanCollide = false
effect.CanTouch = false
effect.CanQuery = false
effect.Transparency = 1
effect.Parent = workspace

local haze = Instance.new("ParticleEmitter")
haze.Texture = "rbxasset://textures/particles/smoke_main.dds"
haze.Color = ColorSequence.new(Color3.fromRGB(178, 168, 154), Color3.fromRGB(109, 104, 98))
haze.Size = NumberSequence.new(0.35, 1.75)
haze.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.28),
	NumberSequenceKeypoint.new(0.4, 0.47),
	NumberSequenceKeypoint.new(1, 1),
})
haze.Speed = NumberRange.new(2.5, 5.5)
haze.Lifetime = NumberRange.new(0.35, 0.7)
haze.SpreadAngle = Vector2.new(65, 27)
haze.EmissionDirection = Enum.NormalId.Front
haze.Drag = 2.2
haze.Acceleration = Vector3.new(0, 2, 0)
haze.Rate = 0
haze.Parent = effect

local grains = Instance.new("ParticleEmitter")
grains.Texture = "rbxasset://textures/particles/sparkles_main.dds"
grains.Color = ColorSequence.new(Color3.fromRGB(177, 170, 155))
grains.Size = NumberSequence.new(0.15, 0.08)
grains.Transparency = NumberSequence.new(0.15, 1)
grains.Speed = NumberRange.new(3.5, 7)
grains.Lifetime = NumberRange.new(0.22, 0.46)
grains.SpreadAngle = Vector2.new(45, 16)
grains.EmissionDirection = Enum.NormalId.Front
grains.Acceleration = Vector3.new(0, -12, 0)
grains.Rate = 0
grains.Parent = effect

local ray = RaycastParams.new()
ray.IgnoreWater = true
ray.RespectCanCollide = true
local previousCargo = cargo.Value
cargo.Changed:Connect(function(current)
	local gained = current - previousCargo
	previousCargo = current
	if gained <= 0 then
		return
	end
	local character = player.Character
	local tool = character and character:FindFirstChildWhichIsA("Tool")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not tool or not tool:GetAttribute("MoonSweeper") then
		return
	end
	local forward = root.CFrame.LookVector
	ray.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(root.Position + forward * 3.5, Vector3.new(0, -10, 0), ray)
	if hit then
		local position = hit.Position + hit.Normal * 0.22
		effect.CFrame = CFrame.lookAt(position, position + forward)
		haze:Emit(math.clamp(gained + 4, 6, 12))
		grains:Emit(math.clamp(gained * 2, 4, 14))
	end
end)
