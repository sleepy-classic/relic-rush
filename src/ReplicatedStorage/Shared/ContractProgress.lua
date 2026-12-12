--!nocheck
-- ContractProgress: pure matching and progress for field contracts. Each
-- player owns their own slot list, so two players holding the same shared
-- contract each make progress from their own actions.
local ContractProgress = {}

function ContractProgress.matches(template, event)
	if type(template) ~= "table" or type(event) ~= "table" then
		return false
	end
	if template.region and event.region and event.region ~= template.region then
		return false
	end
	if template.kind == "survey" then
		return event.kind == "survey"
	elseif template.kind == "sell" then
		return event.kind == "sell"
	elseif template.kind == "family" then
		return event.kind == "relic" and event.family == template.filter.family
	elseif template.kind == "region" then
		return event.kind == "relic" and event.region == template.filter.region
	elseif template.kind == "quality" then
		return event.kind == "relic" and (event.quality or 0) >= (template.filter.quality or 0)
	elseif template.kind == "rarity" then
		return event.kind == "relic" and (event.rarityTier or 0) >= (template.filter.rarityTier or 1)
	elseif template.kind == "site" then
		return event.kind == "relic" and event.siteType == template.filter.siteType
	end
	return false
end

-- Applies one event to a slot list. Returns the number of slots that moved
-- and the templates that just became complete, so the caller can toast once.
function ContractProgress.apply(slots, getTemplate, event)
	local changed = 0
	local completed = {}
	for _, slot in ipairs(slots or {}) do
		local template = getTemplate and getTemplate(slot.templateId)
		if template and not slot.claimed and slot.progress < template.target then
			if ContractProgress.matches(template, event) then
				local amount = math.max(1, math.floor(tonumber(event.amount) or 1))
				slot.progress = math.min(template.target, slot.progress + amount)
				changed = changed + 1
				if slot.progress >= template.target then
					table.insert(completed, template)
				end
			end
		end
	end
	return changed, completed
end

return ContractProgress
