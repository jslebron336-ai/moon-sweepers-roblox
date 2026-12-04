local StationOcclusion = {}

function StationOcclusion.insideBay(deckLocal, deckSize, ceiling, frontEdge)
	return math.abs(deckLocal.X) < deckSize.X / 2
		and deckLocal.Z > -deckSize.Z / 2 and deckLocal.Z < frontEdge
		and deckLocal.Y > -2 and deckLocal.Y < deckSize.Y / 2 + ceiling
end

local function clip(from, to, halfSize, first, last)
	local delta = to - from
	if math.abs(delta) < 0.00001 then
		return first, last, math.abs(from) <= halfSize
	end
	local a, b = (-halfSize - from) / delta, (halfSize - from) / delta
	first, last = math.max(first, math.min(a, b)), math.min(last, math.max(a, b))
	return first, last, first <= last
end

function StationOcclusion.crosses(from, to, halfSize)
	local first, last, hit = clip(from.X, to.X, halfSize.X, 0, 1)
	if not hit then return false end
	first, last, hit = clip(from.Y, to.Y, halfSize.Y, first, last)
	if not hit then return false end
	local _, _, crosses = clip(from.Z, to.Z, halfSize.Z, first, last)
	return crosses
end

return StationOcclusion
