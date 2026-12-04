local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local localization
local sourceTranslator

local english = {
	["hud.dispatch"] = "DISPATCH",
	["hud.next.sell"] = "Sell at 01 Depot",
	["hud.next.upgrade"] = "Upgrade at 02 Tools",
	["hud.next.fill"] = "Sweep to fill your pack",
	["hud.next.auto"] = "Walk onto the dust to sweep",
	["hud.next.equip"] = "Equip your sweeper",
	["hud.next.hold"] = "Hold to sweep the dust",
	["hud.cargo.distance"] = "CARGO FULL · {distance} studs",
	["hud.station.tool_details"] = "{name} · {tiles} tiles / sweep",
	["hud.station.capacity_details"] = "Capacity: {current} → {next}",
}

return function(key, params)
	if not localization then
		local module = shared:FindFirstChild("Localization")
		if module then
			localization = require(module)
		end
	end
	if localization then
		local translated = localization.t(key, params)
		if translated ~= key then
			return translated
		end
		return localization.t(english[key], params)
	end
	local module = shared:FindFirstChild("PlayerLocale")
	if module and not params then
		sourceTranslator = sourceTranslator or require(module)(Players.LocalPlayer)
		return sourceTranslator(english[key])
	end
	return (english[key]:gsub("{(%w+)}", function(name)
		return if params and params[name] ~= nil then tostring(params[name]) else "{" .. name .. "}"
	end))
end
