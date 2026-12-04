local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local Navigation = {}

Navigation.labels = {
	Sweep = "Dust field", Sell = "Deposit", Upgrade = "Tools", Backpack = "Backpack",
	Build = "Build socket", Drone = "05 Drones", Glacier = "Glacier Rift",
}
Navigation.icons = { Sweep = "✦", Sell = "↓", Upgrade = "↑", Backpack = "▣", Build = "+", Drone = "✦", Glacier = "↑" }

function Navigation.target(player, step)
	if step == "Glacier" then
		local inventory = player:FindFirstChild("MoonInventory")
		local toolLevel = inventory and inventory:FindFirstChild("ToolLevel")
		if toolLevel and not Rules.canEnterZone(toolLevel.Value, Rules.Zones[2]) then
			return "Upgrade", shared:GetAttribute("GuideUpgrade")
		end
	end
	local target = if Navigation.labels[step] then shared:GetAttribute("Guide" .. step) else nil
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

function Navigation.shopWaypoint(player)
	local target = player:GetAttribute("MoonUpgradeWaypoint")
	if target == "Upgrade" or target == "Backpack" then
		return target
	end
	return nil
end

return Navigation
