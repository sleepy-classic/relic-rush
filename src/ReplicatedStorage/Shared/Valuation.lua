--!nocheck
-- Valuation: the single price and research formula. The server awards with it
-- and the client previews with it, so the numbers on screen are the numbers
-- the server uses.
local Valuation = {}

function Valuation.qualityMultiplier(quality)
	local q = math.clamp(quality or 1, 1, 100)
	return 0.55 + (q / 100) * 0.85 -- 0.5585 .. 1.40
end

function Valuation.conditionMultiplier(condition)
	local c = math.clamp(condition or 1, 1, 100)
	return 0.50 + (c / 100) * 0.80 -- 0.508 .. 1.30
end

function Valuation.breakdown(relic, def, sellMult)
	local base = def and def.baseValue or 0
	local qMult = Valuation.qualityMultiplier(relic.quality)
	local cMult = Valuation.conditionMultiplier(relic.condition)
	local mult = sellMult or 1
	local total = math.floor(base * qMult * cMult * mult + 0.5)
	return {
		base = base,
		quality = relic.quality,
		condition = relic.condition,
		qualityMultiplier = qMult,
		conditionMultiplier = cMult,
		sellMultiplier = mult,
		total = math.max(1, total),
	}
end

function Valuation.sellPrice(relic, def, sellMult)
	return Valuation.breakdown(relic, def, sellMult).total
end

function Valuation.researchPoints(relic, def, researchMult)
	local base = def and def.research or 0
	local qMult = 0.70 + (math.clamp(relic.quality or 1, 1, 100) / 100) * 0.60
	local total = base * qMult * (researchMult or 1)
	return math.max(1, math.floor(total + 0.5))
end

-- Appraisal letter used on the decicion card.
function Valuation.grade(quality, condition)
	local score = (quality or 0) * 0.6 + (condition or 0) * 0.4
	if score >= 92 then
		return "S"
	elseif score >= 82 then
		return "A"
	elseif score >= 70 then
		return "B"
	elseif score >= 55 then
		return "C"
	elseif score >= 35 then
		return "D"
	end
	return "E"
end

return Valuation
