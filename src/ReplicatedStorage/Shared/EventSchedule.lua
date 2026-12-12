--!nocheck
-- EventSchedule: one server event at a time on a fixed clock. Pure maths on
-- os.time(), so the server, the HUD countdown and the tests agree.
local EventSchedule = {}

-- Returns the phase for a timestamp:
--   cycleKey   the clock index, used to pay each event once
--   eventIndex which event in the list runs this cycle
--   active     true during the event window
--   secondsLeft time until the phase changes (end of event, or next start)
--   nextStart  seconds until the next event begins
function EventSchedule.at(stamp, cycleSeconds, activeSeconds, eventCount)
	stamp = tonumber(stamp) or 0
	local cycle = math.max(60, math.floor(tonumber(cycleSeconds) or 600))
	local active = math.clamp(math.floor(tonumber(activeSeconds) or 180), 1, cycle)
	local count = math.max(1, math.floor(tonumber(eventCount) or 1))

	local cycleKey = math.floor(stamp / cycle)
	local offset = stamp - cycleKey * cycle
	local isActive = offset < active
	local eventIndex = (cycleKey % count) + 1

	local secondsLeft, nextStart
	if isActive then
		secondsLeft = active - offset
		nextStart = cycle - offset
	else
		secondsLeft = cycle - offset
		nextStart = cycle - offset
	end

	return {
		cycleKey = cycleKey,
		eventIndex = eventIndex,
		active = isActive,
		secondsLeft = math.floor(secondsLeft + 0.5),
		nextStart = math.floor(nextStart + 0.5),
		startedAt = cycleKey * cycle,
		endsAt = cycleKey * cycle + active,
	}
end

return EventSchedule
