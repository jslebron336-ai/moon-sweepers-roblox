local Funding = {}

function Funding.reserve(bay, state, amount, price)
	if bay.funded + amount >= price then
		for contributor in bay.reservations do
			if contributor.traveling then return false end
		end
	end
	state.fleetReservations = state.fleetReservations or {}
	state.fleetReservations[bay] = (state.fleetReservations[bay] or 0) + amount
	bay.reservations[state] = state.fleetReservations[bay]
	bay.funded += amount
	state.credits.Value -= amount
	return true
end

function Funding.savedCredits(state)
	local credits = state.credits.Value
	for _, amount in state.fleetReservations or {} do credits += amount end
	return credits
end

function Funding.commit(bay, spent)
	for state, amount in bay.reservations do
		state.fleetReservations[bay] = nil
		spent(state, amount)
	end
	table.clear(bay.reservations)
end

function Funding.cancel(state, changed)
	for bay, amount in state.fleetReservations or {} do
		bay.reservations[state] = nil
		bay.funded -= amount
		state.credits.Value += amount
		changed(bay)
	end
	state.fleetReservations = nil
end

return Funding
