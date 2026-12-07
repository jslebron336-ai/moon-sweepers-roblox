--!strict
local Moon = { completionReward = 1000 }

export type Snapshot = { string }

function Moon.decode(raw: any, totals: { number }): Snapshot?
	if type(raw) ~= "table" or #raw ~= #totals then return nil end
	local snapshot = {}
	for i, total in totals do
		local row = raw[i]
		if type(row) ~= "string" or #row ~= total or string.find(row, "[^01]") then return nil end
		snapshot[i] = row
	end
	return snapshot
end

function Moon.encode(tiles: { { remaining: number } }): string
	local cells = table.create(#tiles)
	for i, tile in tiles do
		cells[i] = if tile.remaining == 0 then "1" else "0"
	end
	return table.concat(cells)
end

function Moon.same(a: Snapshot?, b: Snapshot?): boolean
	if a == b then return true end
	if not a or not b then return false end
	for i, row in a do
		if row ~= b[i] then return false end
	end
	return #a == #b
end

function Moon.percent(cleaned: number, total: number): number
	return if total > 0 then math.floor(cleaned * 100 / total) else 0
end

return Moon
