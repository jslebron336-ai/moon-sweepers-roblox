local Factory = {}

Factory.Balance = {
	columns = 9, rows = 7, cell = 6, portColumn = 5, portOffsetZ = -10.9,
	limit = 36, tick = 0.6, actionDelay = 0.15, reach = 24, loadReach = 9, throughput = 2,
	materials = { "Dust", "Sand", "Blocks" },
	values = { Sand = 8, Blocks = 25 },
	order = { "Belt", "Splitter", "Merger", "Crusher", "Press", "Solar1", "Solar2", "Solar3" },
	buildings = {
		Belt = { name = "Conveyor Belt", price = 6, capacity = 8 },
		Splitter = { name = "Belt Splitter", price = 16, capacity = 8 },
		Merger = { name = "Belt Merger", price = 16, capacity = 8 },
		Crusher = { name = "Regolith Crusher", price = 90, capacity = 12, output = 8, demand = 2,
			recipe = { Dust = 2 }, product = "Sand" },
		Press = { name = "Basalt Block Press", price = 180, capacity = 12, output = 8, demand = 4,
			recipe = { Dust = 2, Sand = 2 }, product = "Blocks" },
		Solar1 = { name = "Scout Solar Panel", price = 30, supply = 2, range = 2 },
		Solar2 = { name = "Horizon Solar Panel", price = 65, supply = 4, range = 3 },
		Solar3 = { name = "Helios Solar Array", price = 125, supply = 8, range = 4 },
	},
}

local B = Factory.Balance
local directions = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }

local function integer(value, min, max)
	return type(value) == "number" and value >= min and value <= max and value % 1 == 0
end

function Factory.validBuild(build)
	return type(build) == "table" and build.zone == 0 and B.buildings[build.kind] ~= nil
		and integer(build.column, 1, B.columns) and integer(build.row, 1, B.rows)
		and integer(build.rotation, 0, #directions - 1)
end

function Factory.canEdit(node, owner, model)
	return model ~= nil and node ~= nil and node.owner == owner and node.model == model
end

function Factory.key(column, row)
	return row * (B.columns + 1) + column
end

function Factory.cell(x, z)
	return math.round(x / B.cell) + B.portColumn, math.round(-z / B.cell)
end

function Factory.delta(column, row)
	return (column - B.portColumn) * B.cell, -row * B.cell
end

function Factory.direction(turns)
	local direction = directions[turns % #directions + 1]
	return direction[1], direction[2]
end

function Factory.outputs(build)
	local rotation = build.rotation
	if B.buildings[build.kind].supply then return {} end
	if build.kind == "Splitter" then return { rotation - 1, rotation, rotation + 1 } end
	return { rotation }
end

function Factory.quantity(buffer)
	local total = 0
	for _, material in B.materials do total += buffer[material] or 0 end
	return total
end

function Factory.room(node, material)
	local spec = B.buildings[node.build.kind]
	if not spec.capacity or (spec.recipe and not spec.recipe[material]) then return 0 end
	if spec.recipe then
		local kinds = 0
		for _ in spec.recipe do kinds += 1 end
		return math.floor(spec.capacity / kinds) - (node.input[material] or 0)
	end
	return spec.capacity - Factory.quantity(node.input)
end

function Factory.copyCargo(kind, cargo, salvage)
	local spec = B.buildings[kind]
	if not spec or not spec.capacity or type(cargo) ~= "table" then return nil end
	local copy = { input = {}, output = {} }
	local node = { build = { kind = kind }, input = copy.input }
	for _, material in B.materials do
		local input = if type(cargo.input) == "table" then cargo.input[material] else nil
		local output = if type(cargo.output) == "table" then cargo.output[material] else nil
		local limit = Factory.room(node, material)
		if salvage and (not spec.recipe or spec.recipe[material]) then limit = 2 ^ 53 - 1 end
		copy.input[material] = if integer(input, 0, limit) then input else 0
		limit = if material ~= spec.product then 0 elseif salvage then 2 ^ 53 - 1 else spec.output
		copy.output[material] = if integer(output, 0, limit) then output else 0
	end
	if Factory.quantity(copy.input) + Factory.quantity(copy.output) > 0 then return copy end
	return nil
end

function Factory.copySalvage(stock)
	local copy = {}
	if type(stock) == "table" then
		for _, kind in B.order do copy[kind] = Factory.copyCargo(kind, stock[kind], true) end
	end
	return copy
end

function Factory.sameCargo(left, right)
	for _, field in { "input", "output" } do
		local a, b = left and left[field], right and right[field]
		for _, material in B.materials do
			if (a and a[material] or 0) ~= (b and b[material] or 0) then return false end
		end
	end
	return true
end

function Factory.salvage(stock, node)
	if Factory.quantity(node.input) == 0 and (not node.output or Factory.quantity(node.output) == 0) then
		return false
	end
	local kind = node.build.kind
	local saved = stock[kind] or { input = {}, output = {} }
	for _, material in B.materials do
		saved.input[material] = (saved.input[material] or 0) + (node.input[material] or 0)
		saved.output[material] = (saved.output[material] or 0) + (node.output and node.output[material] or 0)
	end
	stock[kind] = saved
	return true
end

function Factory.restoreCargo(stock, node)
	local kind = node.build.kind
	local saved = stock[kind]
	if not saved then return end
	for _, material in B.materials do
		local input = math.min(saved.input[material], Factory.room(node, material))
		node.input[material] = (node.input[material] or 0) + input
		saved.input[material] -= input
		if node.output then
			local output = math.min(saved.output[material], B.buildings[kind].output - Factory.quantity(node.output))
			node.output[material] = (node.output[material] or 0) + output
			saved.output[material] -= output
		end
	end
	if Factory.quantity(saved.input) + Factory.quantity(saved.output) == 0 then stock[kind] = nil end
end

local function accepts(build, side)
	local relative = (side - build.rotation) % #directions
	if relative == 0 then return false end
	if build.kind == "Splitter" or build.kind == "Crusher" then return relative == 2 end
	return true
end

local function covers(source, node)
	return source.owner == node.owner and math.abs(node.build.column - source.build.column)
		+ math.abs(node.build.row - source.build.row) <= B.buildings[source.build.kind].range
end

function Factory.step(nodes, phase)
	local ordered, left, available, transfers = {}, {}, {}, {}
	for key, node in nodes do
		table.insert(ordered, key)
		local spec = B.buildings[node.build.kind]
		left[key] = spec.supply
		node.power, node.made, node.sent = spec.supply or 0, 0, 0
		available[key] = table.clone(node.output or node.input)
	end
	table.sort(ordered)

	local idle = {}
	for _, key in ordered do
		local node = nodes[key]
		local sources, total = {}, 0
		local spec = B.buildings[node.build.kind]
		if not spec.demand then continue end
		local ready = Factory.quantity(node.output) < spec.output
		for material, units in spec.recipe do
			if (node.input[material] or 0) < units then ready = false break end
		end
		if not ready then
			table.insert(idle, node)
			continue
		end
		for _, sourceKey in ordered do
			local supply = left[sourceKey]
			if supply and supply > 0 and covers(nodes[sourceKey], node) then
				table.insert(sources, sourceKey)
				total += supply
			end
		end
		node.power = math.min(total, spec.demand)
		if total < spec.demand then continue end
		local need = spec.demand
		for _, sourceKey in sources do
			local used = math.min(need, left[sourceKey])
			left[sourceKey] -= used
			nodes[sourceKey].power = left[sourceKey]
			need -= used
			if need == 0 then break end
		end
		for material, units in spec.recipe do node.input[material] -= units end
		node.output[spec.product] = (node.output[spec.product] or 0) + 1
		node.made = 1
	end
	for _, node in idle do
		local total = 0
		for sourceKey, supply in left do
			if covers(nodes[sourceKey], node) then
				total += supply
			end
		end
		node.power = math.min(total, B.buildings[node.build.kind].demand)
	end

	for index = 1, #ordered do
		local key = ordered[(index + phase - 1) % #ordered + 1]
		local node = nodes[key]
		local build = node.build
		local exits = Factory.outputs(build)
		if #exits == 0 then continue end
		local buffer = node.output or node.input
		for _ = 1, B.throughput do
			local moved = false
			for i = 1, #exits do
				local exitIndex = ((node.cursor or 0) + i - 1) % #exits + 1
				local exit = exits[exitIndex]
				local dx, dz = Factory.direction(exit)
				local col, row = build.column + dx, build.row + dz
				if col < 1 or col > B.columns then continue end
				local port = row == 0
				local to = nodes[Factory.key(col, row)]
				if not port and (not to or to.owner ~= node.owner or not accepts(to.build, exit + 2)) then continue end
				local material
				for _, candidate in B.materials do
					if (available[key][candidate] or 0) > 0 and (port or Factory.room(to, candidate) > 0) then
						material = candidate
						break
					end
				end
				if not material then continue end
				buffer[material] -= 1
				available[key][material] -= 1
				if not port then to.input[material] = (to.input[material] or 0) + 1 end
				table.insert(transfers, { from = node, to = to, portColumn = if port then col else nil, material = material })
				node.cursor, node.sent, moved = exitIndex, node.sent + 1, true
				break
			end
			if not moved then break end
		end
	end
	return transfers
end

return Factory
