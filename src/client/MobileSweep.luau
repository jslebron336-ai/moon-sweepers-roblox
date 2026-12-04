--!strict
local MobileSweep = {}

MobileSweep.DefaultEnabled = true

function MobileSweep.canSweep(enabled: boolean, touch: boolean, focused: boolean, moving: boolean, atStation: boolean, full: boolean): boolean
	return enabled and touch and focused and moving and not atStation and not full
end

return MobileSweep
