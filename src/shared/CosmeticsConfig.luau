local CosmeticsConfig = {
	-- Replace 0 with the IDs created for the published experience.
	GoldSuitPassId = 0,
	StardustProductId = 0,
	StardustMinutes = 15,
}

function CosmeticsConfig.configured(id)
	return type(id) == "number" and id > 0 and id % 1 == 0
end

return CosmeticsConfig
