local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local module = shared:FindFirstChild("Localization")
local localization = module and require(module)
local strings = require(shared:WaitForChild("Strings"))
local fallback = require(shared:WaitForChild("PlayerLocale"))(Players.LocalPlayer)

return function(source, ...)
	if not localization then
		return fallback(source, ...)
	end
	local locale = localization.locale(LocalizationService.RobloxLocaleId)
	local text = if select("#", ...) == 0 then source else source:format(...)
	local translated = localization.source(text, locale)
	return if translated ~= text then translated else strings.forLocale(locale)(source, ...)
end
