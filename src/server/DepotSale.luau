local DepotSale = {}

function DepotSale.try(state, eligible, quote, settle)
	if state.checkingSale or not eligible() then
		return false
	end
	state.checkingSale = true
	local ok, friendCount = pcall(quote)
	local sold = eligible()
	if sold then
		settle(if ok then friendCount else 0)
	end
	state.checkingSale = false
	return sold
end

return DepotSale
