local HudOccluders = {}
local objects = {}
local jumpRect = {}

function HudOccluders.add(gui)
	local rect = {}
	objects[gui] = rect
	gui.Destroying:Once(function()
		objects[gui] = nil
	end)
end

local function shown(gui)
	while gui do
		if gui:IsA("GuiObject") and not gui.Visible then
			return false
		elseif gui:IsA("ScreenGui") then
			return gui.Enabled and gui.Parent ~= nil
		end
		gui = gui.Parent
	end
	return false
end

local function readRect(bounds, gui, rect)
	local size = gui.AbsoluteSize
	if size.X > 0 and size.Y > 0 and shown(gui) then
		local position = gui.AbsolutePosition
		rect[1], rect[2], rect[3], rect[4] = position.X, position.Y, size.X, size.Y
		table.insert(bounds, rect)
	end
end

function HudOccluders.read(bounds, playerGui)
	table.clear(bounds)
	for gui, rect in objects do
		readRect(bounds, gui, rect)
	end
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local controls = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = controls and controls:FindFirstChild("JumpButton")
	if jump and jump:IsA("GuiObject") then
		readRect(bounds, jump, jumpRect)
	end
end

return HudOccluders
