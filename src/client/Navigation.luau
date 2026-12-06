local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local Onboarding = require(shared:WaitForChild("Onboarding"))
local Navigation = {}

Navigation.labels = {
	Sweep = "Dust field", Sell = "Deposit", Upgrade = "Tools", Backpack = "Backpack",
	Tile = "Dust field",
	Build = "Build socket", Drone = "05 Drones", Glacier = "Glacier Rift", Return = "Return to depot",
}
Navigation.icons = { Sweep = "✦", Sell = "↓", Upgrade = "↑", Backpack = "▣", Tile = "▣", Build = "+", Drone = "✦", Glacier = "↑", Return = "↑" }

function Navigation.target(player, step)
	if step == "Glacier" then
		local inventory = player:FindFirstChild("MoonInventory")
		local toolLevel = inventory and inventory:FindFirstChild("ToolLevel")
		if toolLevel and not Rules.canEnterZone(toolLevel.Value, Rules.Zones[2]) then
			return "Upgrade", shared:GetAttribute("GuideUpgrade")
		end
	end
	local target = if step == "Tile" then player:GetAttribute("MoonTileTarget") or shared:GetAttribute("GuideSweep")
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
	local waypoint = Onboarding.waypointStep(step, full, shopTarget, returnAirlock ~= nil)
	if waypoint == "Return" then
		return waypoint, returnAirlock
	end
	return Navigation.target(player, waypoint)
end

return Navigation
