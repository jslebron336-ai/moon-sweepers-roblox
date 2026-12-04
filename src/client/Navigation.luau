local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local Navigation = {}

Navigation.labels = { Sweep = "Dust field", Sell = "Deposit", Upgrade = "Tools", Backpack = "Backpack", Drone = "Kestrel Mk I" }
Navigation.icons = { Sweep = "✦", Sell = "↓", Upgrade = "↑", Backpack = "▣", Drone = "◇" }

function Navigation.target(player)
	local step = player:GetAttribute("MoonShopWaypoint")
		or (if player:GetAttribute("MoonCargoFull") then "Sell" else player:GetAttribute("MoonOnboarding"))
	local target = if Navigation.labels[step] then shared:GetAttribute("Guide" .. step) else nil
	return step, target
end

function Navigation.distance(from, to)
	local dx, dz = from.X - to.X, from.Z - to.Z
	return math.round(math.sqrt(dx * dx + dz * dz) * Rules.MetresPerStud)
end

return Navigation
