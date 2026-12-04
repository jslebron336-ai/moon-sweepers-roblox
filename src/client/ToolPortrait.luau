local ToolPortrait = {}

function ToolPortrait.mount(parent, position, size)
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Position, image.Size = position, size
	image.ScaleType = Enum.ScaleType.Fit
	image.Parent = parent
	local viewport = Instance.new("ViewportFrame")
	viewport.BackgroundTransparency = 1
	viewport.Position, viewport.Size = position, size
	viewport.Ambient = Color3.fromRGB(180, 190, 212)
	viewport.LightColor = Color3.fromRGB(255, 239, 205)
	viewport.Parent = parent
	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local model, current, texture
	return function(tool)
		local nextTexture = tool and tool.TextureId or ""
		if tool == current and nextTexture == texture then
			return
		end
		current, texture = tool, nextTexture
		image.Image = nextTexture
		if model then
			model:Destroy()
			model = nil
		end
		local handle = tool and tool:FindFirstChild("Handle")
		if nextTexture ~= "" or not handle or not handle:IsA("BasePart") then
			return
		end
		model = Instance.new("Model")
		local angle = if tool:GetAttribute("MoonBuildHammer") then CFrame.Angles(0, 0.35, -0.55)
			else CFrame.Angles(-0.85, -0.65, -0.4)
		for _, source in tool:GetChildren() do
			if source:IsA("BasePart") and source.Transparency < 1 then
				local part = source:Clone()
				for _, child in part:GetChildren() do
					if not child:IsA("DataModelMesh") then
						child:Destroy()
					end
				end
				part.Anchored = true
				part.LocalTransparencyModifier = 0
				part.CFrame = angle * handle.CFrame:ToObjectSpace(source.CFrame)
				part.Parent = model
			end
		end
		local center, bounds = model:GetBoundingBox()
		if bounds.Magnitude == 0 then
			model:Destroy()
			model, current = nil, nil
			return
		end
		camera.CFrame = CFrame.new(center.Position + Vector3.new(0, 0, bounds.Magnitude * 1.65), center.Position)
		model.Parent = viewport
	end
end

return ToolPortrait
