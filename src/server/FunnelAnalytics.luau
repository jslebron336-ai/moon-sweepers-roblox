local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local Funnel = require(script.Parent.Funnel)
local FunnelAnalytics = {
	Enabled = true,
	Version = "redesign-p0",
	Variant = "baseline",
}
local warned = false

function FunnelAnalytics.start(player, startedAt)
	if not FunnelAnalytics.Enabled or RunService:IsStudio() then
		return function() end
	end
	local fields = {
		[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = FunnelAnalytics.Version,
		[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = FunnelAnalytics.Variant,
		[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = tostring(game.PlaceVersion),
	}
	return Funnel.new(startedAt, os.clock, function(milestone, elapsed)
		task.defer(function()
			local ok = pcall(AnalyticsService.LogCustomEvent, AnalyticsService, player, milestone, elapsed, fields)
			if not ok and not warned then
				warned = true
				warn("Moon Sweepers: funnel analytics could not log an event.")
			end
		end)
	end)
end

return FunnelAnalytics
