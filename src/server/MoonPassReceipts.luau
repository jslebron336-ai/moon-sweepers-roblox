local Receipts = {}

function Receipts.target(slot, epoch)
	return tostring(slot) .. ":" .. tostring(epoch)
end

function Receipts.intent(old, target, token)
	local record = old or { grants = {}, receipts = {} }
	if record.grants[target] then return nil end
	if record.pending then return nil end
	record.pending = { target = target, token = token }
	return record
end

function Receipts.cancel(old, token)
	if not old or not old.pending or old.pending.token ~= token then return nil end
	old.pending = nil
	return old
end

function Receipts.grant(old, purchaseId)
	if not old or not old.pending then
		return if old and old.receipts[purchaseId] then old else nil
	end
	if not old.receipts[purchaseId] then
		local target = old.pending.target
		old.receipts[purchaseId] = true
		old.grants[target] = true
		old.pending = nil
	end
	return old
end

return Receipts
