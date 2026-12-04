local CameraToggle = {}

function CameraToggle.bind(player, button, inputService, modes, shortcut, text)
	local minimum = player.CameraMinZoomDistance
	local thirdPersonMinimum = math.clamp(4, minimum, player.CameraMaxZoomDistance)

	local function render()
		local firstPerson = player.CameraMode == modes.LockFirstPerson
		local label = if firstPerson then text.thirdPerson else text.firstPerson
		button.Text = if inputService.TouchEnabled then label else string.format("%s (%s)", label, shortcut.Name)
	end

	local function toggle()
		if player.CameraMode == modes.LockFirstPerson then
			player.CameraMinZoomDistance = thirdPersonMinimum
			player.CameraMode = modes.Classic
		else
			player.CameraMode = modes.LockFirstPerson
			player.CameraMinZoomDistance = minimum
		end
	end

	player.CameraMinZoomDistance = thirdPersonMinimum
	player.CameraMode = modes.Classic
	player:GetPropertyChangedSignal("CameraMode"):Connect(render)
	button.Activated:Connect(toggle)
	inputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == shortcut and not inputService:GetFocusedTextBox() then
			toggle()
		end
	end)
	render()
end

return CameraToggle
