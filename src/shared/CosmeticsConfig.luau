local CosmeticsConfig = {
	GoldSuitPassId = 2110904624,
	StardustProductId = 3739415790,
	StardustMinutes = 15,
}

function CosmeticsConfig.configured(id)
	return type(id) == "number" and id > 0 and id % 1 == 0
end

return CosmeticsConfig
