local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Funnel = require(script.Parent.Funnel)
local OnboardingSteps = require(ReplicatedStorage:WaitForChild("MoonSweepers").OnboardingSteps)
local FunnelAnalytics = {
	Enabled = true,
	Version = "redesign-p0",
	Variant = "baseline",
}
local warned = false

function FunnelAnalytics.start(player, startedAt, showGuide)
	local track = FunnelAnalytics.Enabled and not RunService:IsStudio()
	local progress = if showGuide then 0 else -1
	player:SetAttribute("OnboardingProgress", progress)
	if not track and not showGuide then
		return function() end
	end
	local fields = track and {
		[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = FunnelAnalytics.Version,
		[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = FunnelAnalytics.Variant,
		[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = tostring(game.PlaceVersion),
	}
	return Funnel.new(startedAt, os.clock, function(milestone, elapsed)
		if showGuide then
			local marked = OnboardingSteps.mark(progress, milestone)
			if marked ~= progress then
				progress = marked
				player:SetAttribute("OnboardingProgress", progress)
			end
		end
		if not track then
			return
		end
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
