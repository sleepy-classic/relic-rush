--!nocheck
-- Coolant: the Voltic Basin heat hazard. A player in the basin loses coolant
-- over time; heat gear slows the loss. Everywhere else it refills. Pure maths,
-- so the server can validate actions and the client can draw an estimate.
local root = script.Parent.Parent
local Balance = require(root.Config.Balance)

local Coolant = {}

function Coolant.rate(regionId, hasHeatGear)
	if regionId ~= "voltic" then
		return Balance.Coolant.regenPerSecond
	end
	if hasHeatGear then
		return -Balance.Coolant.drainWithGear
	end
	return -Balance.Coolant.drainPerSecond
end

-- Value after elapsed seconds in a region.
function Coolant.advance(value, regionId, hasHeatGear, elapsed)
	local current = tonumber(value) or Balance.Coolant.max
	local rate = Coolant.rate(regionId, hasHeatGear)
	local nextValue = current + rate * math.max(0, elapsed or 0)
	if nextValue < 0 then
		nextValue = 0
	elseif nextValue > Balance.Coolant.max then
		nextValue = Balance.Coolant.max
	end
	return nextValue
end

-- Advance a profile's coolant to now and store it. Mutates data.
function Coolant.apply(data, regionId, hasHeatGear, now)
	local stamp = now or os.time()
	local last = data.coolantAt or stamp
	local elapsed = math.max(0, stamp - last)
	data.coolant = Coolant.advance(data.coolant, regionId, hasHeatGear, elapsed)
	data.coolantAt = stamp
	return data.coolant
end

function Coolant.spend(value, amount)
	local current = tonumber(value) or Balance.Coolant.max
	return math.max(0, current - math.max(0, amount or 0))
end

function Coolant.isEmpty(value)
	return (tonumber(value) or 0) <= 0.01
end

return Coolant
