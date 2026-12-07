local Receipts = {}

Receipts.timeout = 600

function Receipts.target(slot, epoch)
	return tostring(slot) .. ":" .. tostring(epoch)
end

function Receipts.active(record, now)
	local pending = record and record.pending
	return if pending and pending.expiresAt and now < pending.expiresAt then pending else nil
end

local function changed(record)
	record.revision = (record.revision or 0) + 1
	return record
end

local function expire(record, now)
	if record.pending and not Receipts.active(record, now) then
		record.unresolved = (record.unresolved or 0) + 1
		record.pending = nil
	end
end

function Receipts.intent(old, target, token, now)
	local record = old or { grants = {}, receipts = {} }
	if record.grants[target] or (record.credits or 0) > 0 or Receipts.active(record, now) then return nil end
	expire(record, now)
	record.pending = { target = target, token = token, expiresAt = now + Receipts.timeout }
	return changed(record)
end

function Receipts.cancel(old, token)
	if not old or not old.pending or old.pending.token ~= token then return nil end
	old.pending = nil
	return changed(old)
end

function Receipts.grant(old, purchaseId, now)
	local record = old or { grants = {}, receipts = {} }
	if record.receipts[purchaseId] then return record end
	expire(record, now)
	local pending = record.pending
	local unresolved = record.unresolved or 0
	if pending and unresolved == 0 and not pending.ambiguous and not record.grants[pending.target] then
		record.grants[pending.target] = true
	else
		record.credits = (record.credits or 0) + 1
	end
	if unresolved > 0 then
		-- Delivery order cannot tell us whether this was the active prompt or an expired one.
		record.unresolved = unresolved - 1
		if pending then pending.ambiguous = true end
	else
		record.pending = nil
	end
	record.receipts[purchaseId] = true
	return changed(record)
end

function Receipts.applyCredit(record, target)
	if not record or not target or record.grants[target] or (record.credits or 0) == 0 then return nil end
	record.grants[target] = true
	record.credits -= 1
	return changed(record)
end

return Receipts
