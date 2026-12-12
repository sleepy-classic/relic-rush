--!nocheck
-- RelicRoll: pure probability and quality math. The server calls this; the
-- test harness calls the same functions, so the published odds and the real
-- rolls cannot drift apart.
local root = script.Parent.Parent
local Rarities = require(root.DataDefinitions.Rarities)
local Relics = require(root.DataDefinitions.Relics)
local SiteTypes = require(root.DataDefinitions.SiteTypes)
local Balance = require(root.Config.Balance)

local RelicRoll = {}

-- Luck exponent: higher tiers get the multiplier, tier 1 never changes.
function RelicRoll.adjustWeights(weights, luck)
	local list = {}
	local total = 0
	local factor = 1 + math.max(0, luck or 0)
	for id, weight in pairs(weights or {}) do
		local def = Rarities.defs[id]
		if def and weight > 0 then
			local adjusted = weight * (factor ^ (def.tier - 1))
			table.insert(list, { id = id, weight = adjusted })
			total = total + adjusted
		end
	end
	return list, total
end

function RelicRoll.rollRarity(random, weights, luck)
	local list, total = RelicRoll.adjustWeights(weights, luck)
	if total <= 0 then
		return "standard"
	end
	local roll = random:NextNumber() * total
	local acc = 0
	for _, entry in ipairs(list) do
		acc = acc + entry.weight
		if roll <= acc then
			return entry.id
		end
	end
	return list[#list].id
end

-- Falls one tier at a time until the region has a candidate, so a roll always
-- produces a relic.
function RelicRoll.pickDefinition(random, regionId, siteType, rarityId)
	local tier = Rarities.defs[rarityId] and Rarities.defs[rarityId].tier or 1
	while tier >= 1 do
		local tierDef = Rarities.byTier[tier]
		if tierDef then
			local candidates = Relics.candidates(regionId, siteType, tierDef.id)
			if candidates and #candidates > 0 then
				return candidates[random:NextInteger(1, #candidates)], tierDef.id
			end
		end
		tier = tier - 1
	end
	return Relics.list[1], Relics.list[1].rarity
end

function RelicRoll.rollQuality(random, siteType, bonusQuality)
	local siteDef = SiteTypes.get(siteType)
	local quality = Balance.Quality.baseLow
		+ random:NextNumber() * (Balance.Quality.baseHigh - Balance.Quality.baseLow)
		+ (bonusQuality or 0)
		+ (siteDef and siteDef.qualityBonus or 0)
	return math.clamp(math.floor(quality + 0.5), Balance.Quality.min, Balance.Quality.max)
end

function RelicRoll.rollCondition(random, stabilityBonus)
	local condition = Balance.Quality.conditionLow
		+ random:NextNumber() * (Balance.Quality.conditionHigh - Balance.Quality.conditionLow)
		+ (stabilityBonus or 0) * 0.5
	return math.clamp(math.floor(condition + 0.5), Balance.Quality.min, Balance.Quality.max)
end

return RelicRoll
