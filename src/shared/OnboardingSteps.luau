--!strict
local OnboardingSteps = {}

OnboardingSteps.Order = {"first_clean", "first_sell", "first_upgrade", "first_robot", "zone_2_unlocked"}
local bits: {[string]: number} = {}
for index, name in OnboardingSteps.Order do
	bits[name] = bit32.lshift(1, index - 1)
end

function OnboardingSteps.mark(progress: number, milestone: string): number
	return bit32.bor(progress, bits[milestone] or 0)
end

function OnboardingSteps.current(progress: number): number?
	for index, name in OnboardingSteps.Order do
		if bit32.band(progress, bits[name]) == 0 then
			return index
		end
	end
	return nil
end

return OnboardingSteps
