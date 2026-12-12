--!nocheck
-- Weather: the Dustfall Desert sandstorm rule. Pure maths on a clock so the
-- server, the client and the tests agree. Other regions have no weather.
local root = script.Parent.Parent
local Balance = require(root.Config.Balance)

local Weather = {}

-- Returns active, secondsLeft, nextStartSeconds.
function Weather.sandstorm(now)
	local cycle = Balance.Weather.sandstormCycle
	local duration = Balance.Weather.sandstormDuration
	local position = now % cycle
	if position < 0 then
		position = position + cycle
	end
	if position < duration then
		return true, duration - position, 0
	end
	return false, 0, cycle - position
end

function Weather.isStormRegion(regionId)
	return regionId == "desert"
end

function Weather.forRegion(regionId, now)
	if not Weather.isStormRegion(regionId) then
		return nil
	end
	local active, secondsLeft, nextStart = Weather.sandstorm(now)
	return {
		type = "sandstorm",
		name = "Sandstorm",
		active = active,
		secondsLeft = math.floor(secondsLeft + 0.5),
		nextStart = math.floor(nextStart + 0.5),
		rangeMultiplier = active and Balance.Weather.scanRangeMultiplier or 1,
		batteryMultiplier = active and Balance.Weather.batteryMultiplier or 1,
		luckBonus = active and Balance.Weather.luckBonus or 0,
	}
end

return Weather
