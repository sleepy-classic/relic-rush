--!nocheck
-- RegionProgress: sites surveyed, relics found and family sets completed for
-- one region. Pure: services and the map screen both call it.
local root = script.Parent.Parent
local Relics = require(root.DataDefinitions.Relics)
local Balance = require(root.Config.Balance)

local RegionProgress = {}

function RegionProgress.empty()
	return { surveyed = {}, finds = 0, families = {} }
end

function RegionProgress.forRegion(data, regionId, sitesTotal, sitesListed)
	local pool = Relics.byRegion[regionId] or {}
	local progress = (data.regionProgress and data.regionProgress[regionId]) or {}
	local surveyed = progress.surveyed or {}
	local surveyedCount = 0
	for _ in pairs(surveyed) do
		surveyedCount = surveyedCount + 1
	end

	local discovered = data.discovered or {}
	local found = 0
	local familyTotals = {}
	local familyFound = {}
	for _, relic in ipairs(pool) do
		familyTotals[relic.family] = (familyTotals[relic.family] or 0) + 1
		if discovered[relic.id] then
			found = found + 1
			familyFound[relic.family] = (familyFound[relic.family] or 0) + 1
		end
	end

	local setsTotal = 0
	local setsCompleted = 0
	local families = {}
	for _, family in ipairs({ "instrument", "expedition", "fossil", "meteor", "crystal", "machine", "culture", "anomaly" }) do
		local total = familyTotals[family] or 0
		if total >= Balance.RegionProgress.setMinimum then
			setsTotal = setsTotal + 1
			local got = math.min(familyFound[family] or 0, total)
			local complete = got >= total
			if complete then
				setsCompleted = setsCompleted + 1
			end
			table.insert(families, { id = family, found = got, total = total, complete = complete })
		end
	end

	return {
		surveyed = surveyedCount,
		sitesTotal = sitesTotal or 0,
		sitesListed = sitesListed or sitesTotal or 0,
		found = found,
		poolSize = #pool,
		setsCompleted = setsCompleted,
		setsTotal = setsTotal,
		families = families,
	}
end

return RegionProgress
