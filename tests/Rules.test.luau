local Rules = require("../src/shared/Rules")

local dust = 0
local credits = 0
local tool = 1
local pack = 1

local function firstTrip()
	local tile = 4
	local capacity = Rules.Packs[pack].capacity
	while dust < capacity do
		local collected = Rules.collect(dust, capacity, tile)
		dust += collected
	end
	assert(dust == 18)
	assert(Rules.collect(dust, capacity, tile) == 0)
	credits += Rules.sale(dust)
	dust = 0
end

assert(Rules.collect(17, 18, 4) == 1, "Partial collection leaves dust on a tile")
assert(Rules.collect(5, 18, 2) == 2, "Collection cannot exceed a tile's dust")
firstTrip()
assert(credits == 36)
local level, balance, reason = Rules.purchase(tool, credits, Rules.Tools)
assert(level == 1 and balance == 36 and reason == "NEED 4 MORE CR")

firstTrip()
tool, credits, reason = Rules.purchase(tool, credits, Rules.Tools)
assert(tool == 2 and credits == 32 and reason == nil)
assert(Rules.Tools[tool].tiles > Rules.Tools[1].tiles and Rules.Tools[tool].reach > Rules.Tools[1].reach)

firstTrip()
pack, credits, reason = Rules.purchase(pack, credits, Rules.Packs)
assert(pack == 2 and credits == 8 and reason == nil)
assert(Rules.Packs[pack].capacity == 40)

level, balance, reason = Rules.purchase(#Rules.Tools, 1_000, Rules.Tools)
assert(level == #Rules.Tools and balance == 1_000 and reason == "MAX LEVEL")
print("Moon Sweepers economy: all assertions passed")
