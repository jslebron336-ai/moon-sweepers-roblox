local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local Onboarding = require(shared:WaitForChild("Onboarding"))
local Guidance = require(shared:WaitForChild("ProgressionGuidance"))
local OutpostLayout = require(shared:WaitForChild("OutpostLayout"))
local zones = shared:WaitForChild("ZoneProgress")
local Navigation = {}
local dismissed = {}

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
		player:GetAttribute("MoonShards") or 0, player:GetAttribute("MoonArchiveIntroSeen") == true, dismissed)
end

function Navigation.dismissObjective(step)
	if step ~= "Archive" and step ~= "Rebirth" then return false end
	dismissed[step] = true
	return true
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

function Navigation.fleetBay(from)
	local fleet = workspace:FindFirstChild("Lunar Fleet")
	local nearest, distance
	if fleet then
		for _, bay in fleet:GetChildren() do
			local position = bay:GetAttribute("BayPosition")
			local gap = position and (position - from).Magnitude
			if gap and (not distance or gap < distance) then
				nearest, distance = position, gap
			end
		end
	end
	return nearest
end

function Navigation.waypoint(player, step, full, depotOnly)
	local shopTarget = player:GetAttribute("MoonUpgradeWaypoint")
	local returnAirlock = player:GetAttribute("MoonReturnAirlock")
	local unlocked = not depotOnly and Navigation.unlockedZone(player)
	if unlocked then
		local zone = zones:FindFirstChild(tostring(unlocked))
		if returnAirlock then return "Return", returnAirlock, true end
		local gate = zone and zone:GetAttribute("EntryGate")
		if gate then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local x, z = OutpostLayout.airlockWaypoint(root.Position.X, root.Position.Z, gate.X, gate.Z)
				gate = Vector3.new(x, gate.Y, z)
			end
			return if unlocked == 2 then "Glacier" else "Ember", gate, true
		end
	end
	if returnAirlock and (step == "Archive" or step == "Rebirth") then return "Return", returnAirlock end
	local waypoint = Onboarding.waypointStep(step, full, shopTarget, returnAirlock ~= nil)
	if waypoint == "Return" then
		return waypoint, returnAirlock
	end
	if waypoint == "Sell" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local depot = shared:GetAttribute("GuideSell")
		if root and depot then
			local x, z = OutpostLayout.depotWaypoint(root.Position.X, root.Position.Z)
			return waypoint, Vector3.new(x, depot.Y, z)
		end
	end
	return Navigation.target(player, waypoint)
end

return Navigation
