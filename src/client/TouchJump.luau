local TouchJump = {}

function TouchJump.observe(playerGui, changed)
	local button
	local connections = {}
	local function update()
		local touch = playerGui:FindFirstChild("TouchGui")
		local jump = touch and touch:FindFirstChild("JumpButton", true)
		if jump ~= button then
			for _, connection in connections do
				connection:Disconnect()
			end
			table.clear(connections)
			button = jump
			if jump then
				for _, property in {"AbsolutePosition", "AbsoluteSize", "Visible"} do
					table.insert(connections, jump:GetPropertyChangedSignal(property):Connect(changed))
				end
			end
			changed()
		end
	end
	local function onDescendant(instance)
		if instance.Name == "JumpButton" or instance.Name == "TouchGui" then
			task.defer(update)
		end
	end
	playerGui.DescendantAdded:Connect(onDescendant)
	playerGui.DescendantRemoving:Connect(onDescendant)
	task.defer(update)
	return function(origin)
		if button and button.Visible and button.AbsoluteSize.X > 0 then
			local position, size = button.AbsolutePosition - origin, button.AbsoluteSize
			return {left = position.X, right = position.X + size.X, top = position.Y, bottom = position.Y + size.Y}
		end
		return nil
	end
end

return TouchJump
