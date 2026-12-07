--!strict
local FeatureFlags = {}

function FeatureFlags.enabled(override: any): boolean
	return override ~= false
end

return FeatureFlags
