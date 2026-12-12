--!nocheck
-- EventReward: pays one event reward per cycle, once per player. The profile
-- keeps a small paid table, so a rejoin or a late push cannot pay twice.
local EventReward = {}

local MAX_HISTORY = 8

function EventReward.key(cycleKey)
	return "c" .. tostring(math.floor(tonumber(cycleKey) or 0))
end

function EventReward.paid(data, cycleKey)
	if type(data) ~= "table" or type(data.events) ~= "table" then
		return false
	end
	if type(data.events.paid) ~= "table" then
		return false
	end
	return data.events.paid[EventReward.key(cycleKey)] ~= nil
end

-- Returns { eventId, cash, research, cycleKey } once, or nil and a reason.
function EventReward.claim(data, cycleKey, def)
	if type(data) ~= "table" or type(def) ~= "table" or type(def.reward) ~= "table" then
		return nil, "no_event"
	end
	if type(data.events) ~= "table" then
		data.events = {}
	end
	if type(data.events.paid) ~= "table" then
		data.events.paid = {}
	end
	local key = EventReward.key(cycleKey)
	if data.events.paid[key] then
		return nil, "already_paid"
	end
	local total = 0
	for _ in pairs(data.events.paid) do
		total = total + 1
	end
	if total >= MAX_HISTORY then
		-- Only the last few cycles matter for a replay check.
		data.events.paid = {}
	end
	data.events.paid[key] = def.id
	data.events.lastEvent = def.id
	data.events.lastPaidCycle = math.floor(tonumber(cycleKey) or 0)
	local cash = math.max(0, math.floor(tonumber(def.reward.cash) or 0))
	local research = math.max(0, math.floor(tonumber(def.reward.research) or 0))
	return {
		eventId = def.id,
		cash = cash,
		research = research,
		cycleKey = math.floor(tonumber(cycleKey) or 0),
	}
end

return EventReward
