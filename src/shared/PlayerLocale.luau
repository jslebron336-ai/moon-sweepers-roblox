local RunService = game:GetService("RunService")
local LocalizationService = game:GetService("LocalizationService")
local Strings = require(script.Parent.Strings)

return function(player)
	return function(source, ...)
		local override = RunService:IsStudio() and workspace:GetAttribute("MoonStudioLocale")
		local locale = if type(override) == "string" then override
			elseif RunService:IsClient() then LocalizationService.RobloxLocaleId
			else player.LocaleId
		return Strings.forLocale(locale)(source, ...)
	end
end
