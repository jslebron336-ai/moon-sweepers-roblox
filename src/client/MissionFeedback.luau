local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Feedback = {}

local sounds = {
	sweep = { "rbxasset://sounds/action_footsteps_plastic.mp3", 0.17, 1.35 },
	sale = { "rbxasset://sounds/electronicpingshort.wav", 0.38, 1 },
	upgrade = { "rbxasset://sounds/electronicpingshort.wav", 0.36, 1.32 },
	full = { "rbxasset://sounds/electronicpingshort.wav", 0.25, 0.74 },
}

local function makeEffect(position)
	local part = Instance.new("Part")
	part.Name = "Local lunar feedback"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = Vector3.one * 0.1
	part.Position = position
	part.Transparency = 1
	part.Parent = workspace
	Debris:AddItem(part, 0.9)
	return part
end

local function emit(position, color, texture, count, speed, size)
	local location = makeEffect(position)
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = texture
	particles.Color = ColorSequence.new(color)
	particles.Transparency = NumberSequence.new(0.15, 1)
	particles.Size = NumberSequence.new(size, 0)
	particles.Lifetime = NumberRange.new(0.25, 0.58)
	particles.Speed = speed
	particles.Drag = 3
	particles.SpreadAngle = Vector2.new(45, 45)
	particles.LightEmission = 0.4
	particles.Rate = 0
	particles.Parent = location
	particles:Emit(count)
end

function Feedback.create()
	local audio = {}
	for name, properties in sounds do
		local sound = Instance.new("Sound")
		sound.Name = "Mission " .. name
		sound.SoundId, sound.Volume, sound.PlaybackSpeed = table.unpack(properties)
		sound.Parent = SoundService
		audio[name] = sound
	end
	local function play(name)
		local sound = audio[name]
		sound.TimePosition = 0
		sound:Play()
	end

	return {
		sound = play,
		sweep = function(position)
			play("sweep")
			emit(position + Vector3.new(0, 0.26, 0), Color3.fromRGB(223, 199, 171),
				"rbxasset://textures/particles/smoke_main.dds", 7, NumberRange.new(3, 6), 0.8)
		end,
		sale = function(position)
			play("sale")
			local tint = Color3.fromRGB(114, 249, 225)
			emit(position + Vector3.new(0, 1.3, 0), tint,
				"rbxasset://textures/particles/sparkles_main.dds", 18, NumberRange.new(5, 9), 0.5)
			local pulse = makeEffect(Vector3.new(position.X, 0.64, position.Z))
			pulse.Material, pulse.Shape, pulse.Color = Enum.Material.Neon, Enum.PartType.Cylinder, tint
			pulse.Size, pulse.Transparency = Vector3.new(0.03, 3, 3), 0.58
			pulse.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
			TweenService:Create(pulse, TweenInfo.new(0.52, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.03, 12, 12), Transparency = 1,
			}):Play()
		end,
	}
end

return Feedback
