--!strict
local Onboarding = {}

function Onboarding.step(toolLevel: number, rebirths: number, credits: number, dust: number, firstUpgradeCost: number): string
	if toolLevel > 1 or rebirths > 0 then
		return "Done"
	elseif credits >= firstUpgradeCost then
		return "Upgrade"
	elseif dust > 0 then
		return "Sell"
	end
	return "Sweep"
end

return Onboarding
