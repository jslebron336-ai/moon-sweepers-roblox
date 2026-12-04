local Stations = {}

Stations.byId = {
	depot = { title = "01  DEPOT", action = "Sell lunar dust", detail = "Convert cargo to credits", icon = "↓", color = { 92, 238, 227 } },
	tools = { title = "02  TOOLS", action = "Upgrade sweeper", detail = "UPGRADE SWEEPER", icon = "✦", color = { 255, 187, 91 } },
	storage = { title = "03  BACKPACK", action = "Upgrade backpack", detail = "UPGRADE CARGO", icon = "▣", color = { 195, 172, 255 } },
	rebirth = { title = "04  REBIRTH", action = "Reset credits, gear & cargo", icon = "↻", color = { 204, 239, 128 } },
	drone = { title = "05  DRONES", action = "Open drone bay", detail = "Kestrel Mk I", icon = "◇", color = { 130, 227, 255 } },
	outfits = { title = "06  OUTFITS", action = "OUTFITS", detail = "Lunar Outfitters", icon = "★", color = { 255, 171, 145 } },
	dispatch = { title = "07  DISPATCH", action = "DISPATCH", detail = "DAILY REWARDS / GLOBAL RANKS", icon = "≡", color = { 146, 208, 255 } },
}

Stations.waypointPrefix = "StationWaypoint_"

local function normalized(name)
	return (name:lower():match("^%s*(.-)%s*$"):gsub("%s+", " "))
end

local idByTitle = { ["03 storage"] = "storage" }
for id, spec in Stations.byId do
	idByTitle[normalized(spec.title)] = id
end

function Stations.resolveId(stationId)
	if type(stationId) ~= "string" then
		return nil
	end
	local key = normalized(stationId)
	return if Stations.byId[key] then key else idByTitle[key]
end

function Stations.waypointFor(stationId, translate)
	local id = Stations.resolveId(stationId)
	if not id then
		return nil, nil
	end
	local position = script.Parent:GetAttribute(Stations.waypointPrefix .. id)
	if not position then
		return nil, nil
	end
	if not translate then
		local player = game:GetService("Players").LocalPlayer
		translate = player and require(script.Parent.PlayerLocale)(player)
	end
	local title = Stations.byId[id].title
	return position, if translate then translate(title) else title
end

function Stations.objectiveId(objective, full, zone)
	if objective ~= nil then
		return Stations.resolveId(objective)
	end
	return if full and zone == 1 then "depot" else nil
end

function Stations.upgradeDetails(id, tiers, level, translate)
	local nextTier = tiers[level + 1]
	if not nextTier then
		return translate("MAX LEVEL"), nil
	end
	local detail = if id == "tools"
		then translate("%s · %d tiles / sweep", translate(nextTier.name), nextTier.tiles)
		else translate("Capacity: %d → %d", tiers[level].capacity, nextTier.capacity)
	return detail, translate("%d CR", nextTier.cost)
end

return Stations
