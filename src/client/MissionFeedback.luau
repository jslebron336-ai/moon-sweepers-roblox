local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")

local Feedback = {}

local sounds = {
	sweep = { "rbxasset://sounds/action_footsteps_plastic.mp3", 0.17, 1.35 },
	sale = { "rbxasset://sounds/electronicpingshort.wav", 0.38, 1 },
	upgrade = { "rbxasset://sounds/electronicpingshort.wav", 0.36, 1.32 },
	full = { "rbxasset://sounds/electronicpingshort.wav", 0.25, 0.74 },
}

local function makeEffect(position, lifetime)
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
	if lifetime then
		Debris:AddItem(part, lifetime)
	end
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

local function lowQuality()
	local quality = settings.SavedQualityLevel
	if quality == Enum.SavedQualitySetting.Automatic then
		return UserInputService.TouchEnabled
	end
	return quality.Value <= Enum.SavedQualitySetting.QualityLevel3.Value
end

function Feedback.create(hud)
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
	local slots = {}
	for i = 1, 3 do
		local location = makeEffect(Vector3.zero)
		slots[i] = {
			location = location,
			dust = emitter(location, Color3.fromRGB(223, 199, 171),
				"rbxasset://textures/particles/smoke_main.dds", NumberRange.new(3, 6), 0.8),
			grains = emitter(location, Color3.fromRGB(235, 215, 185),
				"rbxasset://textures/particles/sparkles_main.dds", NumberRange.new(4, 8), 0.2),
		}
	end
	local slotIndex = 0

	return {
		sound = play,
		sweep = function(position)
			play("sweep")
			slotIndex = slotIndex % #slots + 1
			local slot = slots[slotIndex]
			slot.dust:Clear()
			slot.grains:Clear()
			slot.location.Position = position + Vector3.new(0, 0.26, 0)
			local low = lowQuality()
			local dustCount = if low then 4 else 8
			local grainCount = if low then 0 else 6
			slot.dust:Emit(dustCount)
			if grainCount > 0 then
				slot.grains:Emit(grainCount)
			end
			if RunService:IsStudio() then
				hud:SetAttribute("LastSweepParticleCount", dustCount + grainCount)
			end
		end,
		sale = function(position)
			play("sale")
			local tint = Color3.fromRGB(114, 249, 225)
			local burst = makeEffect(position + Vector3.new(0, 1.3, 0), 0.9)
			emitter(burst, tint, "rbxasset://textures/particles/sparkles_main.dds", NumberRange.new(5, 9), 0.5)
				:Emit(if lowQuality() then 8 else 18)
			local pulse = makeEffect(Vector3.new(position.X, 0.64, position.Z), 0.9)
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
