--!strict
local MoonSlots = { count = 3, partySize = 4 }
type Member = { slot: number, ticket: string }
type Room = { host: number, serverId: string, accessCode: string, members: { [string]: Member } }

function MoonSlots.valid(slot: unknown): boolean
	return type(slot) == "number" and slot >= 1 and slot <= MoonSlots.count and slot % 1 == 0
end

function MoonSlots.key(userId: number, slot: number): string
	assert(MoonSlots.valid(slot))
	local prefix = "player_" .. userId
	return if slot == 1 then prefix else prefix .. "_moon_" .. slot
end

function MoonSlots.roomCode(value: unknown): string?
	if type(value) ~= "string" or #value > 24 then
		return nil
	end
	local code = string.match(string.upper(value), "^%s*([0-9A-F]+)%s*$")
	return if code and #code == 8 then code else nil
end

function MoonSlots.admit(room: Room, userId: number, slot: number, ticket: string, isHostFriend: boolean): Room?
	if not MoonSlots.valid(slot) or (userId ~= room.host and not isHostFriend) then
		return nil
	end
	local id = tostring(userId)
	if userId == room.host and room.members[id] and room.members[id].slot ~= slot then
		return nil
	end
	if not room.members[id] then
		local count = 0
		for _ in room.members do
			count += 1
		end
		if count >= MoonSlots.partySize then
			return nil
		end
	end
	local updated = table.clone(room)
	updated.members = table.clone(room.members)
	updated.members[id] = { slot = slot, ticket = ticket }
	return updated
end

function MoonSlots.arrivalSlot(room: Room?, userId: number, serverId: string, ticket: string): number?
	if not room or room.serverId ~= serverId then
		return nil
	end
	local member = room and room.members[tostring(userId)]
	if member and member.ticket == ticket and MoonSlots.valid(member.slot) then
		return member.slot
	end
	return nil
end

return MoonSlots
