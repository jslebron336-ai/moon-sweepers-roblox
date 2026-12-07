local shared = game:GetService("ReplicatedStorage"):WaitForChild("MoonSweepers")
local make = require(script.Parent.ButtonStyle).make
local Art = table.clone(require(shared:WaitForChild("MenuArtIds")))

function Art.content(id)
	return if id then string.format("rbxassetid://%.0f", id) else ""
end

function Art.image(parent, id, position, size)
	return make("ImageLabel", parent, {
		Name = "Menu icon", Image = Art.content(id), Position = position, Size = size,
		BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Active = false,
	})
end

return Art
