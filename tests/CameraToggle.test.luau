local CameraToggle = require("../src/client/CameraToggle")

local function signal()
	local callbacks = {}
	return {
		Connect = function(_, callback)
			table.insert(callbacks, callback)
		end,
		Fire = function(_, ...)
			for _, callback in callbacks do
				callback(...)
			end
		end,
	}
end

local modes = { Classic = "Classic", LockFirstPerson = "LockFirstPerson" }
local shortcut = { Name = "V" }

local function setup(touch, minimum, maximum)
	local changed = signal()
	local props = {
		CameraMode = modes.Classic,
		CameraMinZoomDistance = minimum,
		CameraMaxZoomDistance = maximum,
		GetPropertyChangedSignal = function(_, property)
			assert(property == "CameraMode")
			return changed
		end,
	}
	local player = setmetatable({}, {
		__index = props,
		__newindex = function(_, key, value)
			local previous = props[key]
			props[key] = value
			if key == "CameraMode" and previous ~= value then
				changed:Fire()
			end
		end,
	})
	local button = { Activated = signal() }
	local input = { TouchEnabled = touch, InputBegan = signal() }
	function input:GetFocusedTextBox()
		return self.focusedTextBox
	end
	CameraToggle.bind(player, button, input, modes, shortcut, {
		firstPerson = "1st Person",
		thirdPerson = "3rd Person",
	})
	return player, button, input
end

do
	local player, button, input = setup(false, 0.5, 128)
	assert(player.CameraMode == modes.Classic and button.Text == "1st Person (V)")
	button.Activated:Fire()
	assert(player.CameraMode == modes.LockFirstPerson and button.Text == "3rd Person (V)")
	assert(player.CameraMinZoomDistance == 0.5)
	input.InputBegan:Fire({ KeyCode = shortcut }, true)
	input.focusedTextBox = {}
	input.InputBegan:Fire({ KeyCode = shortcut }, false)
	input.focusedTextBox = nil
	input.InputBegan:Fire({ KeyCode = { Name = "B" } }, false)
	assert(player.CameraMode == modes.LockFirstPerson)
	input.InputBegan:Fire({ KeyCode = shortcut }, false)
	assert(player.CameraMode == modes.Classic and button.Text == "1st Person (V)")
	assert(player.CameraMinZoomDistance == 4 and player.CameraMaxZoomDistance == 128)
end

do
	local player, button = setup(true, 0.5, 3)
	assert(player.CameraMode == modes.Classic and button.Text == "1st Person")
	button.Activated:Fire()
	assert(player.CameraMode == modes.LockFirstPerson and button.Text == "3rd Person")
	player.Character = {}
	assert(player.CameraMode == modes.LockFirstPerson)
	button.Activated:Fire()
	assert(player.CameraMode == modes.Classic and button.Text == "1st Person")
	assert(player.CameraMinZoomDistance == 3 and player.CameraMaxZoomDistance == 3)
end

print("Moon Sweepers camera toggle: all assertions passed")
