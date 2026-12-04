--!strict
local Funnel = {}

export type Milestone = "session_ready" | "first_clean" | "first_sell" | "first_upgrade" | "first_robot" | "zone_2_unlocked"

function Funnel.new(startedAt: number, clock: () -> number, emit: (Milestone, number) -> ()): (Milestone) -> ()
	local marked: {[Milestone]: boolean} = {}
	return function(milestone)
		if marked[milestone] then
			return
		end
		marked[milestone] = true
		emit(milestone, math.max(0, clock() - startedAt))
	end
end

return Funnel
