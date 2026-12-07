local Controls = {
	gamepad = {
		Grid = "DPadUp",
		Switch = "DPadRight",
		Rotate = "DPadDown",
		Remove = "DPadLeft",
		Place = "ButtonR2",
	},
}

function Controls.isGamepad(inputTypeName)
	return string.sub(inputTypeName, 1, 7) == "Gamepad"
end

return Controls
