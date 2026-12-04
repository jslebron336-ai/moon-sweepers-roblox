local RunService = game:GetService("RunService")
local LocalizationService = game:GetService("LocalizationService")
local Strings = require(script.Parent.Strings)

return function(player)
	local override = RunService:IsStudio() and workspace:GetAttribute("MoonStudioLocale")
	return Strings.forLocale(if type(override) == "string" then override
		elseif RunService:IsClient() and player.LocaleId == "" then LocalizationService.RobloxLocaleId
		else player.LocaleId)
end
