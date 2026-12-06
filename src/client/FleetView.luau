local Style = require(script.Parent.ButtonStyle)
local make, rgb = Style.make, Color3.fromRGB
local View = {}
local colors = { rgb(91, 237, 210), rgb(255, 176, 92), rgb(136, 185, 255), rgb(229, 151, 251) }

function View.label(parent, text, size)
	return make("TextLabel", parent, {
		Size = UDim2.new(1, 0, 0, size + 5), BackgroundTransparency = 1, Text = text,
		TextColor3 = rgb(230, 242, 252), Font = Enum.Font.SourceSansBold, TextSize = size, TextTruncate = Enum.TextTruncate.AtEnd,
	})
end

function View.bar(parent, bay, spec, T)
	local bar = make("Frame", parent, { Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = rgb(57, 75, 101), BorderSizePixel = 0 })
	local names = {}
	local entries = bay:WaitForChild("Contributors"):GetChildren()
	table.sort(entries, function(a, b) return a.Name < b.Name end)
	local offset = 0
	for i, entry in entries do
		local share = entry.Value / spec.price
		local color = colors[(i - 1) % #colors + 1]
		make("Frame", bar, {
			Position = UDim2.fromScale(offset, 0), Size = UDim2.fromScale(share, 1),
			BackgroundColor3 = color, BorderSizePixel = 0,
		})
		offset += share
		if T then
			local name = View.label(parent, (entry:GetAttribute("ContributorName") or entry.Name) .. "  ·  " .. T("%d CR", entry.Value), 14)
			name.TextXAlignment, name.TextColor3 = Enum.TextXAlignment.Left, color
			table.insert(names, name)
		end
	end
	return bar, names
end

return View
