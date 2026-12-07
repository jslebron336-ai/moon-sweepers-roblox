local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Audio = require(script.Parent.MissionAudio)
local TweenService = game:GetService("TweenService")
local Rules = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("Rules"))

local Feedback = {}

local sounds = {
	sale = { "rbxassetid://9113728049", 0.32, 1.1 },
	upgrade = { "rbxassetid://1836473422", 0.28, 1.12 },
	full = { "rbxasset://sounds/electronicpingshort.wav", 0.25, 0.74 },
}

local sweepLoops = {
	{ 9113595830, 0.18, 1.3 },
	{ 9113597694, 0.19, 1.05 },
	{ 9120361051, 0.12, 1 },
	{ 9113597077, 0.17, 0.83 },
	{ 9117724083, 0.13, 1.38 },
	{ 9112908919, 0.13, 1.14 },
	{ 9112743154, 0.13, 1.32 },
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
	return part
end

local function emitter(location, color, texture, speed, size)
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
	return particles
end

local function makeSound(name, id, volume, speed)
	local sound = Instance.new("Sound")
	sound.Name = "Mission " .. name
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = id, volume, speed
	sound.SoundGroup = Audio.SFX
	sound.Parent = SoundService
	return sound
end

function Feedback.create()
	local audio = {}
	for name, properties in sounds do
		audio[name] = makeSound(name, table.unpack(properties))
	end
	local loops = {}
	for level, clip in sweepLoops do
		local sound = makeSound(Rules.Tools[level].name, "rbxassetid://" .. clip[1], clip[2], clip[3])
		sound.Looped = true
		loops[level] = sound
	end
	local activeLoop, lastHit
	local function stopSweep()
		if activeLoop then
			activeLoop:Stop()
			activeLoop = nil
		end
	end
	RunService.Heartbeat:Connect(function()
		if activeLoop and os.clock() - lastHit > Rules.SweepInterval * 2 then
			stopSweep()
		end
	end)
	local function play(name)
		local sound = audio[name]
		sound.TimePosition = 0
		sound:Play()
	end
	local bursts = {}
	for index = 1, 6 do
		local location = makeEffect(Vector3.zero)
		local smoke = emitter(location, Color3.fromRGB(210, 181, 145),
			"rbxasset://textures/particles/smoke_main.dds", NumberRange.new(2, 5), 0.9)
		smoke.LightEmission = 0.15
		local grit = emitter(location, Color3.fromRGB(242, 214, 179),
			"rbxasset://textures/particles/smoke_main.dds", NumberRange.new(5, 10), 0.19)
		grit.Lifetime = NumberRange.new(0.15, 0.34)
		grit.Acceleration = Vector3.new(0, -19, 0)
		bursts[index] = { location = location, smoke = smoke, grit = grit }
	end
	local cursor = 0

	return {
		sound = play,
		stopSweep = stopSweep,
		sweep = function(position, toolLevel)
			local loop = loops[toolLevel]
			if loop then
				lastHit = os.clock()
				if activeLoop ~= loop then
					stopSweep()
					activeLoop = loop
					loop:Play()
				end
			end
			cursor = cursor % #bursts + 1
			local burst = bursts[cursor]
			burst.location.Position = Vector3.new(position.X, Rules.PlayableGroundY + 0.28, position.Z)
			burst.smoke:Emit(if loop then 5 else 3)
			burst.grit:Emit(if loop then 8 else 4)
		end,
		sale = function(position)
			play("sale")
			local tint = Color3.fromRGB(114, 249, 225)
			local sparkles = makeEffect(position + Vector3.new(0, 1.3, 0))
			emitter(sparkles, tint, "rbxasset://textures/particles/sparkles_main.dds", NumberRange.new(5, 9), 0.5):Emit(18)
			Debris:AddItem(sparkles, 0.9)
			local pulse = makeEffect(Vector3.new(position.X, Rules.PlayableGroundY + 0.26, position.Z))
			Debris:AddItem(pulse, 0.9)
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
