local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local L

local english = {
	["onboarding.title"] = "FIRST MISSION",
	["onboarding.collect"] = "Sweep the moon dust",
	["onboarding.collect.touch"] = "Walk onto the dusty field.",
	["onboarding.collect.desktop"] = "Equip your brush, then hold to sweep.",
	["onboarding.sell"] = "Sell your dust",
	["onboarding.sell.hint"] = "Fill your pack, then head to 01 Depot.",
	["onboarding.sell.ready"] = "Hold the Sell action at 01 Depot.",
	["onboarding.upgrade"] = "Upgrade your brush",
	["onboarding.upgrade.hint"] = "Earn {amount} CR, then visit 02 Tools.",
	["onboarding.robot"] = "Get your first robot",
	["onboarding.robot.free"] = "Keep sweeping. Free at tool Lv {level} after {minutes} min here.",
	["onboarding.robot.bay"] = "Visit 05 Drones to deploy a robot.",
	["onboarding.zone"] = "Unlock the next zone",
	["onboarding.zone.hint"] = "Upgrade to tool Lv {level} to open the next airlock.",
	["onboarding.dismiss"] = "×",
	["onboarding.skip"] = "Skip",
	["onboarding.waypoint.dust"] = "Dust field",
	["onboarding.waypoint.depot"] = "Dust depot",
	["onboarding.waypoint.tools"] = "Tool station",
	["onboarding.waypoint.drones"] = "Drone bay",
	["onboarding.waypoint.distance"] = "{name} · {distance} studs",
}

return {
	t = function(key, params, localeId)
		if not L then
			local localization = shared:FindFirstChild("Localization")
			if localization then
				L = require(localization)
			end
		end
		if L then
			local translated = L.t(key, params, localeId)
			if type(translated) == "string" and translated ~= key then
				return translated
			end
		end
		return (english[key] or key):gsub("{([%w_]+)}", function(name)
			return if params and params[name] ~= nil then tostring(params[name]) else "{" .. name .. "}"
		end)
	end,
}
