local HudTextFit = {}

function HudTextFit.fit(text, width, height, maxSize, measure)
	for size = maxSize, 1, -1 do
		local textWidth, textHeight = measure(text, size)
		if textWidth <= width and textHeight <= height then
			return text, size
		end
		local lines, line = {}, ""
		for word in text:gmatch("%S+") do
			local nextLine = if line == "" then word else line .. " " .. word
			if measure(nextLine, size) > width and line ~= "" then
				table.insert(lines, line)
				line = word
			else
				line = nextLine
			end
		end
		table.insert(lines, line)
		if #lines > 1 then
			local wrapped = table.concat(lines, "\n")
			textWidth, textHeight = measure(wrapped, size)
			if textWidth <= width and textHeight <= height then
				return wrapped, size
			end
		end
	end
	return text, 1
end

function HudTextFit.apply(button, text, width, height, maxSize)
	local service = game:GetService("TextService")
	local font = button.Font
	local bounds = Vector2.new(10000, 10000)
	button.Text, button.TextSize = HudTextFit.fit(text, width, height, maxSize, function(value, size)
		local measured = service:GetTextSize(value, size, font, bounds)
		return measured.X, measured.Y
	end)
end

return HudTextFit
