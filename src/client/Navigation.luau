local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local Onboarding = require(shared:WaitForChild("Onboarding"))
local Guidance = require(shared:WaitForChild("ProgressionGuidance"))
local zones = shared:WaitForChild("ZoneProgress")
local Navigation = {}

Navigation.labels = {
	Sweep = "Dust field", Sell = "Deposit", Upgrade = "Tools", Backpack = "Backpack",
	Tile = "Dust field",
	Build = "Build socket", Drone = "05 Drones", Glacier = "Glacier Rift", Return = "Return to depot",
	Ember = "Ember Basin", Archive = "Lunar Archive", Rebirth = "Rebirth",
}
Navigation.icons = { Sweep = "✦", Sell = "↓", Upgrade = "↑", Backpack = "▣", Tile = "▣", Build = "+",
	Drone = "✦", Glacier = "↑", Return = "↑", Ember = "↑", Archive = "◆", Rebirth = "↻" }

function Navigation.unlockedZone(player)
	return Guidance.zoneActive(player:GetAttribute("MoonUnlockedZone"), player:GetAttribute("MoonZoneGuideUntil"), workspace:GetServerTimeNow())
end

function Navigation.objective(player, level)
	return Guidance.objective(player:GetAttribute("MoonOnboarding"), level, #Rules.Tools,
		player:GetAttribute("MoonShards") or 0, player:GetAttribute("MoonArchiveIntroSeen") == true)
end

function Navigation.target(player, step)
	if step == "Glacier" then
		local inventory = player:FindFirstChild("MoonInventory")
		local toolLevel = inventory and inventory:FindFirstChild("ToolLevel")
		if toolLevel and not Rules.canEnterZone(toolLevel.Value, Rules.Zones[2]) then
			return "Upgrade", shared:GetAttribute("GuideUpgrade")
		end
	end
	local target = if step == "Tile" then player:GetAttribute("MoonTileTarget")
		elseif Navigation.labels[step] then shared:GetAttribute("Guide" .. step) else nil
	if step == "Build" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local nearest = math.huge
		if root then
			for _, pad in CollectionService:GetTagged("MoonBuildPad") do
				if pad:GetAttribute("Zone") == 1 and not pad:GetAttribute("OwnerUserId") then
					local distance = (pad.Position - root.Position).Magnitude
					if distance < nearest then
						nearest, target = distance, pad.Position
					end
				end
			end
		end
	end
	return step, target
end

function Navigation.distance(from, to)
	local dx, dz = from.X - to.X, from.Z - to.Z
	return math.round(math.sqrt(dx * dx + dz * dz) * Rules.MetresPerStud)
end

function Navigation.waypoint(player, step, full)
	local shopTarget = player:GetAttribute("MoonUpgradeWaypoint")
	local returnAirlock = player:GetAttribute("MoonReturnAirlock")
	local unlocked = Navigation.unlockedZone(player)
	if unlocked then
		local zone = zones:FindFirstChild(tostring(unlocked))
		if returnAirlock then return "Return", returnAirlock, true end
		if zone then return if unlocked == 2 then "Glacier" else "Ember", zone:GetAttribute("EntryGate"), true end
	end
	if returnAirlock and (step == "Archive" or step == "Rebirth") then return "Return", returnAirlock end
	local waypoint = Onboarding.waypointStep(step, full, shopTarget, returnAirlock ~= nil)
	if waypoint == "Return" then
		return waypoint, returnAirlock
	end
	return Navigation.target(player, waypoint)
end

return Navigation
