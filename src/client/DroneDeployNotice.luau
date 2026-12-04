local DroneDeployNotice = {}

function DroneDeployNotice.showError(note, message, fromRGB)
	note.Text = message
	note.TextColor3 = fromRGB(255, 187, 111)
end

return DroneDeployNotice
