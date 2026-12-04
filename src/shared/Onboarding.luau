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

function Onboarding.objective(step: unknown, equipped: boolean, full: boolean): (number?, string?)
	if step == "Sweep" then
		return 1, if equipped then "Hold to collect moon dust" else "Equip your sweeper"
	elseif step == "Sell" then
		return 2, if full then "Walk to 01 Depot to sell" else "Fill your pack, then go to 01 Depot"
	elseif step == "Upgrade" then
		return 3, "Upgrade at 02 Tools"
	end
	return nil, nil
end

return Onboarding
