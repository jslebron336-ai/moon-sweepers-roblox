local CosmeticsReceipts = {}

function CosmeticsReceipts.extend(record, purchaseId, now, duration)
	record = record or { expiresAt = 0, receipts = {} }
	if not record.receipts[purchaseId] then
		record.expiresAt = math.max(record.expiresAt, now) + duration
		record.receipts[purchaseId] = true
	end
	return record
end

function CosmeticsReceipts.process(receipt, productId, now, duration, save)
	if productId <= 0 or receipt.ProductId ~= productId or type(receipt.PurchaseId) ~= "string"
		or receipt.PurchaseId == "" then
		return false
	end
	local saved, record = save(receipt.PlayerId, function(old)
		return CosmeticsReceipts.extend(old, receipt.PurchaseId, now, duration)
	end)
	if not saved or not record or not record.receipts[receipt.PurchaseId] then
		return false
	end
	return true, record.expiresAt
end

return CosmeticsReceipts
