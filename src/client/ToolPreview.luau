local ToolPreview = {}

function ToolPreview.model(tool, existingParts)
	local handle = tool and tool:FindFirstChild("Handle")
	if not handle then
		return nil
	end
	local model = Instance.new("Model")
	for _, source in tool:GetChildren() do
		if source:IsA("BasePart") then
			if existingParts then
				existingParts[source] = source.LocalTransparencyModifier
			end
			local part = source:Clone()
			part:ClearAllChildren()
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.CastShadow = false
			part.LocalTransparencyModifier = 0
			part.CFrame = handle.CFrame:ToObjectSpace(source.CFrame)
			part.Parent = model
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

function ToolPreview.icon(parent, position, size)
	local view = Instance.new("ViewportFrame")
	view.Position, view.Size = position, size
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(204, 214, 238)
	view.LightColor = Color3.fromRGB(255, 242, 212)
	view.Parent = parent
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	camera.Parent = view
	view.CurrentCamera = camera
	local displayed, model, childAdded
	local function render(tool)
		if model then model:Destroy() end
		model = ToolPreview.model(tool)
		if model then
			local bounds, dimensions = model:GetBoundingBox()
			local direction = if tool:GetAttribute("MoonBuildHammer") then Vector3.new(0.35, 0.3, 1)
				else Vector3.new(0.85, 0.78, 0.55)
			camera.CFrame = CFrame.lookAt(bounds.Position + direction.Unit * dimensions.Magnitude * 1.75, bounds.Position)
				* CFrame.Angles(0, 0, math.rad(-15))
			model.Parent = view
		end
	end
	return function(tool)
		if displayed == tool then return end
		displayed = tool
		if childAdded then
			childAdded:Disconnect()
			childAdded = nil
		end
		if tool then
			childAdded = tool.ChildAdded:Connect(function(child)
				if child:IsA("BasePart") and displayed == tool then
					render(tool)
				end
			end)
		end
		render(tool)
	end
end

return ToolPreview
