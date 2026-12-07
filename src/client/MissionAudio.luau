local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Audio = {}
local player = Players.LocalPlayer

for _, channel in { "Music", "SFX" } do
	local group = Instance.new("SoundGroup")
	group.Name = "Moon " .. channel
	group.Parent = SoundService
	local attribute = "Moon" .. channel .. "Volume"
	local function sync()
		group.Volume = (player:GetAttribute(attribute) or 100) / 100
	end
	player:GetAttributeChangedSignal(attribute):Connect(sync)
	sync()
	Audio[channel] = group
end

local function routeMusic(sound)
	if sound:IsA("Sound") then sound.SoundGroup = Audio.Music end
end

for _, sound in CollectionService:GetTagged("MoonMusic") do routeMusic(sound) end
CollectionService:GetInstanceAddedSignal("MoonMusic"):Connect(routeMusic)

return Audio
