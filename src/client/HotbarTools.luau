local Tools = {}
Tools.slots = { "MoonSweeper", "MoonBuildHammer" }

function Tools.find(player, attribute)
	local function find(parent)
		if not parent then return nil end
		for _, item in parent:GetChildren() do
			if item:IsA("Tool") and item:GetAttribute(attribute) then return item end
		end
		return nil
	end
	return find(player.Character) or find(player:FindFirstChildOfClass("Backpack"))
end

function Tools.cycle(player)
	local first
	for _, attribute in Tools.slots do
		local tool = Tools.find(player, attribute)
		if tool then
			if not first then first = attribute end
			if tool.Parent ~= player.Character then return attribute end
		end
	end
	return first
end

function Tools.watch(player, refresh)
	local characterConnections, backpackConnections = {}, {}
	local function bind(instance, connections)
		for _, connection in connections do connection:Disconnect() end
		table.clear(connections)
		if instance then
			connections[1] = instance.ChildAdded:Connect(refresh)
			connections[2] = instance.ChildRemoved:Connect(refresh)
		end
		refresh()
	end
	local function backpackChanged(child)
		if child:IsA("Backpack") then bind(player:FindFirstChildOfClass("Backpack"), backpackConnections) end
	end
	player.ChildAdded:Connect(backpackChanged)
	player.ChildRemoved:Connect(backpackChanged)
	player.CharacterAdded:Connect(function(character) bind(character, characterConnections) end)
	player.CharacterRemoving:Connect(function() bind(nil, characterConnections) end)
	bind(player.Character, characterConnections)
	bind(player:FindFirstChildOfClass("Backpack"), backpackConnections)
end

return Tools
