local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local Rules = require(shared:WaitForChild("Rules"))
local StationApproach = require(script.Parent.StationApproach)
local Navigation = {}

Navigation.labels = { Sweep = "Dust field", Sell = "Deposit", Upgrade = "Tools", Backpack = "Backpack", Drone = "Kestrel Mk I" }
local arrow = "rbxasset://textures/ui/MenuBar/arrow_up.png"
Navigation.icons = {
	Sweep = "rbxasset://textures/ui/PlayerList/StarIcon@2x.png",
	Sell = arrow,
	Upgrade = arrow,
	Backpack = "rbxasset://textures/ui/Backpack/Backpack@2x.png",
	Drone = "rbxasset://textures/ui/Settings/MenuBarIcons/GameSettingsTab@2x.png",
}

function Navigation.position(step, rootPosition)
	local key = if Navigation.labels[step] then "Guide" .. step else nil
	local target = key and shared:GetAttribute(key)
	local door = key and shared:GetAttribute(key .. "Door")
	if typeof(target) == "Vector3" and typeof(door) == "Vector3" and rootPosition
		and not StationApproach.inside(door.X, door.Z, target.X, target.Z, rootPosition.X, rootPosition.Z) then
		return door, false
	end
	return target, true
end

function Navigation.target(player, rootPosition)
	local step = player:GetAttribute("MoonShopWaypoint")
		or (if player:GetAttribute("MoonCargoFull") then "Sell" else player:GetAttribute("MoonOnboarding"))
	local target, final = Navigation.position(step, rootPosition)
	return step, target, final
end

function Navigation.distance(from, to)
	local dx, dz = from.X - to.X, from.Z - to.Z
	return math.round(math.sqrt(dx * dx + dz * dz) * Rules.MetresPerStud)
end

return Navigation
