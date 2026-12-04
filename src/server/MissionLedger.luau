local MissionLedger = {}

local daySeconds = 24 * 60 * 60
local trackedDays = 2
local bonuses = { 10, 12, 14, 16, 18, 20, 25 }

function MissionLedger.day(now)
	return math.floor(now / daySeconds)
end

function MissionLedger.snapshot(record, day)
	record = record or {}
	local claimed = record.day == day
	local streak = record.streak or 0
	local nextStreak = if record.day == day - 1 then streak + 1 else 1
	local rewardDay = if claimed then streak else nextStreak
	return {
		claimed = claimed,
		streak = if claimed or record.day == day - 1 then streak else 0,
		bonus = bonuses[math.clamp(rewardDay, 1, #bonuses)],
	}
end

function MissionLedger.claim(record, day)
	record = record or {}
	if not record.day or record.day < day then
		record.streak = if record.day == day - 1 then record.streak + 1 else 1
		record.day = day
	end
	return record
end

function MissionLedger.addDust(record, session, cumulative, day)
	record = record or {}
	record.sessions = record.sessions or {}
	for id, entry in record.sessions do
		if entry.day < day - trackedDays then
			record.sessions[id] = nil
		end
	end
	local previous = record.sessions[session]
	local previousTotal = previous and previous.dust or 0
	local added = math.max(0, cumulative - previousTotal)
	record.sessions[session] = { dust = math.max(cumulative, previousTotal), day = day }
	record.dust = (record.dust or 0) + added
	return record
end

return MissionLedger
