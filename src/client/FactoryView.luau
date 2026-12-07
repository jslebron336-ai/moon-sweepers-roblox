local UserInputService = game:GetService("UserInputService")
local Style = require(script.Parent.ButtonStyle)
local Layout = require(script.Parent.MobileActionLayout)
local FactoryControls = require(script.Parent.FactoryControls)
local Art = require(script.Parent.MenuArt)
local make, rgb, vec = Style.make, Color3.fromRGB, Vector3.new
local View = {}

local function marker(name, size, color, transparency)
	local item = Instance.new("Part")
	item.Name, item.Size, item.Color, item.Transparency = name, size, color, transparency
	item.Material = Enum.Material.Neon
	item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = true, false, false, false, false
	return item
end

local function label(parent, y, height, size)
	local item = make("TextLabel", parent, {
		Position = UDim2.new(0, 5, 0, y), Size = UDim2.new(1, -10, 0, height), BackgroundTransparency = 1,
		TextColor3 = rgb(230, 243, 255), Font = Enum.Font.SourceSansBold, TextScaled = true, TextWrapped = true,
	})
	make("UITextSizeConstraint", item, { MaxTextSize = size })
	return item
end

function View.mount(player, shared, T, touch, mouse)
	local Factory = require(shared:WaitForChild("Factory"))
	local B = Factory.Balance
	local yard = workspace:WaitForChild("Lunar Factory")
	local buildings = yard:WaitForChild("Buildings")
	local port = yard:WaitForChild("Belt In")
	local action = shared:WaitForChild("FactoryAction")
	local buildingRay = RaycastParams.new()
	buildingRay.FilterType = Enum.RaycastFilterType.Include
	buildingRay.FilterDescendantsInstances = { buildings }
	local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "Factory Builder", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false,
	})
	local card = make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = Style.ink, BorderSizePixel = 0 })
	make("UICorner", card, { CornerRadius = UDim.new(0, 10) })
	make("UIStroke", card, { Color = rgb(105, 247, 210), Transparency = 0.4 })
	local title, detail, status = label(card, 3, 21, 17), label(card, 24, 30, 15), label(card, 55, 22, 14)
	local icon = Art.image(card, nil, UDim2.fromOffset(4, 9), UDim2.fromOffset(55, 55))
	local function fit()
		local size = gui.AbsoluteSize
		local short = touch and Layout.shortLandscape(size.X, size.Y)
		icon.Visible = not short
		local line = Layout.factoryLineHeight
		title.Position = UDim2.fromOffset(if short then 4 else 60, if short then 0 else 3)
		title.Size = UDim2.new(1, if short then -8 else -65, 0, if short then line else 21)
		detail.Position = UDim2.fromOffset(if short then 4 else 60, if short then line else 24)
		detail.Size = UDim2.new(1, if short then -8 else -65, 0, if short then line else 30)
		status.Position = UDim2.fromOffset(if short then 4 else 60, if short then 2 * line else 55)
		status.Size = UDim2.new(1, if short then -8 else -65, 0, if short then line else 22)
		if short then
			local rect = Layout.landscape(size.X, size.Y, nil, false, false).factory
			card.Position = UDim2.fromOffset(rect.x + rect.width / 2, rect.y + rect.height)
			card.Size = UDim2.fromOffset(rect.width, rect.height)
			return
		end
		if touch then
			local center, width = Layout.hammerRow(size.X)
			card.Position, card.Size = UDim2.new(0, center, 1, -Layout.hammerBottom - Layout.hammerHeight - 7), UDim2.fromOffset(width, 80)
		else
			card.Position, card.Size = UDim2.new(0.5, 0, 1, -82), UDim2.new(1, -32, 0, 80)
		end
	end
	make("UISizeConstraint", card, { MaxSize = Vector2.new(470, 80) })
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local sign = make("BillboardGui", port, {
		Size = UDim2.fromOffset(160, 53), StudsOffsetWorldSpace = vec(0, 3, 0), MaxDistance = B.reach * 2,
	})
	local body = make("Frame", sign, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.ink, BackgroundTransparency = 0.12 })
	make("UICorner", body, { CornerRadius = UDim.new(0, 8) })
	label(body, 1, 24, 20).Text = T("Belt In")
	local delivered = label(body, 26, 22, 15)
	local function updatePort()
		delivered.Text = T("%d units delivered", port:GetAttribute("Delivered") or 0)
	end
	port:GetAttributeChangedSignal("Delivered"):Connect(updatePort)
	updatePort()

	local previews = Instance.new("Folder")
	previews.Name = "Factory placement preview"
	local green, amber, blue = rgb(80, 246, 179), rgb(255, 169, 98), rgb(116, 183, 255)
	local ghost = marker("Snapped footprint", vec(B.cell - 0.15, 0.12, B.cell - 0.15), green, 0.56)
	local arrows, rangeTiles = {}, {}
	for i = 1, 3 do arrows[i] = marker("Output direction", vec(0.72, 0.13, 1.7), green, 0.2) end
	local selection, rotation = 1, 0
	local selected, target
	local controls = {}
	function controls.switch()
		selection = selection % #B.order + 1
	end
	function controls.refresh()
		selected, target = nil, nil
		if not gui.Enabled then previews.Parent = nil return end
		previews.Parent = workspace
		for _, item in previews:GetChildren() do item.Parent = nil end
		local kind = B.order[selection]
		icon.Image = Art.content(Art.factory[kind])
		local spec = B.buildings[kind]
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local origin = yard:GetAttribute("GridOrigin")
		local camera = workspace.CurrentCamera
		title.Text = T("Place %s · %d CR", T(spec.name), spec.price)
		detail.Text = if spec.supply then T("%d power · %d-tile range", spec.supply, spec.range)
			elseif kind == "Crusher" then T("%d dust → sand · %d power · %d CR each", spec.recipe.Dust, spec.demand, B.values.Sand)
			elseif kind == "Press" then T("%d dust + %d sand → blocks · %d power · %d CR each", spec.recipe.Dust, spec.recipe.Sand, spec.demand, B.values.Blocks)
			else T("Moves up to %d units per cycle", B.throughput)
		local gamepad = FactoryControls.isGamepad(UserInputService:GetLastInputType().Name)
		status.Text = T(if gamepad then "[↑] Sockets · [→] Switch · [↓] Rotate · [←] Remove · [RT] Place"
			elseif touch then "Aim at the grid or an existing building." else "[G] Sockets · [Q] Switch · [R] Rotate · [X] Remove")
		status.TextColor3 = rgb(230, 243, 255)
		if not root or not camera or not origin then return end
		local ray = if touch or gamepad then camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
			else mouse.UnitRay
		if math.abs(ray.Direction.Y) < 0.001 then return end
		local distance = (origin.Y - ray.Origin.Y) / ray.Direction.Y
		if distance < 0 then return end
		local intersection = workspace:Raycast(ray.Origin, ray.Direction * distance, buildingRay)
		local model = intersection and intersection.Instance:FindFirstAncestorOfClass("Model")
		local hit = (if model and model.PrimaryPart then model.PrimaryPart.Position else ray.Origin + ray.Direction * distance) - origin
		local col, row = Factory.cell(hit.X, hit.Z)
		local build = { zone = 0, kind = kind, column = col, row = row, rotation = rotation }
		if not Factory.validBuild(build) then return end
		local x, z = Factory.delta(col, row)
		local point = origin + vec(x, 0, z)
		local inRange = (point - root.Position).Magnitude <= B.reach
		for _, model in buildings:GetChildren() do
			if model:GetAttribute("Column") == col and model:GetAttribute("Row") == row then
				target = model
				break
			end
		end
		if target then
			build.kind, build.rotation = target:GetAttribute("Kind"), target:GetAttribute("Rotation")
			spec = B.buildings[build.kind]
			if not spec or build.rotation == nil then target = nil return end
			icon.Image = Art.content(Art.factory[build.kind])
			title.Text = T(spec.name)
			if spec.supply then
				detail.Text = T("%d power · %d-tile range", spec.supply, spec.range)
				status.Text = T("%d / %d power available", target:GetAttribute("Power") or 0, spec.supply)
			else
				local dust, sand, blocks = target:GetAttribute("InputDust") or 0, target:GetAttribute("InputSand") or 0, target:GetAttribute("InputBlocks") or 0
				detail.Text = T("Dust %d · Sand %d · Blocks %d", dust, sand, blocks)
				if spec.recipe then
					local power = target:GetAttribute("Power") or 0
					status.Text = T("%s %d/%d · %d/%d power", T(spec.product), target:GetAttribute("Output") or 0, spec.output, power, spec.demand)
					status.TextColor3 = if power < spec.demand then amber else green
				else
					status.Text = T("%d/%d stored · %d sent", dust + sand + blocks, spec.capacity, target:GetAttribute("Sent") or 0)
				end
			end
			if target:GetAttribute("Owner") ~= player.UserId then inRange = false end
		elseif inRange then
			selected = build
		end
		ghost.Color, ghost.Position, ghost.Parent = if inRange then green else amber, point + vec(0, 0.04, 0), previews
		for i, direction in Factory.outputs(build) do
			local dx, dz = Factory.direction(direction)
			local arrow = arrows[i]
			arrow.Color = ghost.Color
			arrow.CFrame = CFrame.new(point + vec(dx * B.cell / 2, 0.14, -dz * B.cell / 2)) * CFrame.Angles(0, direction * math.pi / 2, 0)
			arrow.Parent = previews
		end
		if spec.range then
			local index = 0
			for dx = -spec.range, spec.range do
				local span = spec.range - math.abs(dx)
				for _, dz in (if span == 0 then { 0 } else { -span, span }) do
					if col + dx < 1 or col + dx > B.columns or row + dz < 1 or row + dz > B.rows then continue end
					index += 1
					local tile = rangeTiles[index]
					if not tile then
						tile = marker("Solar coverage boundary", vec(B.cell - 0.4, 0.10, B.cell - 0.4), blue, 0.75)
						rangeTiles[index] = tile
					end
					tile.Position, tile.Parent = point + vec(dx * B.cell, 0.04, -dz * B.cell), previews
				end
			end
		end
		if not inRange then target = nil end
	end
	function controls.enable(enabled)
		gui.Enabled = enabled
		controls.refresh()
	end
	function controls.place()
		controls.refresh()
		if selected then action:FireServer("Place", selected.kind, selected.column, selected.row, selected.rotation) end
	end
	local function edit(verb)
		action:FireServer(verb, target:GetAttribute("Kind"), target:GetAttribute("Column"), target:GetAttribute("Row"), target:GetAttribute("Rotation"), target)
	end
	function controls.rotate()
		controls.refresh()
		if target then edit("Rotate") else rotation = (rotation + 1) % 4 end
	end
	function controls.remove()
		controls.refresh()
		if target then edit("Remove") end
	end
	return controls
end

return View
