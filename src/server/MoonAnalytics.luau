local MoonAnalytics = {}

local steps = { "Ready", "First clean", "First sale", "First tool upgrade", "First robot", "Zone 2 unlocked" }

function MoonAnalytics.stepBit(step)
	return bit32.lshift(1, step + 2)
end

function MoonAnalytics.funnel(logStep, milestones)
	local reached = milestones or 0
	local nextStep = 1
	return function(step)
		reached = bit32.bor(reached, MoonAnalytics.stepBit(step))
		while nextStep <= #steps and bit32.btest(reached, MoonAnalytics.stepBit(nextStep)) do
			logStep(nextStep, steps[nextStep])
			nextStep += 1
		end
		return reached
	end
end

function MoonAnalytics.start(service, enabled, version)
	local fields = { [`{Enum.AnalyticsCustomFieldKeys.CustomField01}`] = tostring(version) }
	local function record(method, ...)
		if enabled then
			local ok, err = pcall(method, service, ...)
			if not ok then
				warn("Moon Sweepers analytics:", err)
			end
		end
	end
	return {
		onboarding = function(player, milestones)
			return MoonAnalytics.funnel(function(step, name)
				record(service.LogOnboardingFunnelStepEvent, player, step, name, fields)
			end, milestones)
		end,
		economy = function(state, flow, amount, transaction, item)
			if amount > 0 then
				record(service.LogEconomyEvent, state.player, Enum.AnalyticsEconomyFlowType[flow],
					"Credits", amount, state.credits.Value, transaction.Name, item, fields)
			end
		end,
		event = function(player, name, value)
			record(service.LogCustomEvent, player, name, value, fields)
		end,
	}
end

return MoonAnalytics
