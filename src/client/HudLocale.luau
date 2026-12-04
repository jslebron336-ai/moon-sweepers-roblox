local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local playerLocale = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("PlayerLocale"))
local player = Players.LocalPlayer
local translate = playerLocale(player)
local changed = Instance.new("BindableEvent")

local function refresh()
	translate = playerLocale(player)
	changed:Fire()
end

LocalizationService:GetPropertyChangedSignal("RobloxLocaleId"):Connect(refresh)
if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("MoonStudioLocale"):Connect(refresh)
end

return {
	translate = function(source, ...)
		return translate(source, ...)
	end,
	changed = changed.Event,
}
