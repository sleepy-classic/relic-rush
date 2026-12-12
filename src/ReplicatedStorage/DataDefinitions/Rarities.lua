--!nocheck
-- The eight rarity tiers. Weights are out of 10000 and are the published base
-- chances for a standard survey. A region may use a subset of tiers; the
-- scanner never rolls a tier the current region cannot supply.
local Rarities = {}

Rarities.order = {
	"standard",
	"unusual",
	"rare",
	"exceptional",
	"legendary",
	"mythic",
	"exotic",
	"unknown",
}

Rarities.defs = {
	standard = {
		id = "standard",
		name = "Standard",
		tier = 1,
		weight = 5800,
		color = Color3.fromRGB(151, 164, 176),
		valueMultiplier = 1.0,
		researchMultiplier = 1.0,
		blurb = "Common field finds. Useful for early cash, contracts and research.",
	},
	unusual = {
		id = "unusual",
		name = "Unusual",
		tier = 2,
		weight = 2400,
		color = Color3.fromRGB(94, 197, 148),
		valueMultiplier = 1.35,
		researchMultiplier = 1.2,
		blurb = "Well preserved pieces with readable markings.",
	},
	rare = {
		id = "rare",
		name = "Rare",
		tier = 3,
		weight = 1200,
		color = Color3.fromRGB(84, 154, 232),
		valueMultiplier = 1.9,
		researchMultiplier = 1.5,
		blurb = "Catalogue-worthy finds. Appraisers take notice.",
	},
	exceptional = {
		id = "exceptional",
		name = "Exceptional",
		tier = 4,
		weight = 450,
		color = Color3.fromRGB(168, 120, 240),
		valueMultiplier = 3.1,
		researchMultiplier = 2.0,
		blurb = "Museum grade. Research value climbs quickly.",
	},
	legendary = {
		id = "legendary",
		name = "Legendary",
		tier = 5,
		weight = 130,
		color = Color3.fromRGB(242, 166, 59),
		valueMultiplier = 5.6,
		researchMultiplier = 3.2,
		blurb = "Region-defining discoveries. Display these.",
	},
	mythic = {
		id = "mythic",
		name = "Mythic",
		tier = 6,
		weight = 16,
		color = Color3.fromRGB(240, 104, 82),
		valueMultiplier = 11.0,
		researchMultiplier = 5.5,
		blurb = "Names in expedition logs. The outpost talks about them.",
	},
	exotic = {
		id = "exotic",
		name = "Exotic",
		tier = 7,
		weight = 3,
		color = Color3.fromRGB(255, 92, 154),
		valueMultiplier = 24.0,
		researchMultiplier = 9.0,
		blurb = "Outside every known catalogue. Confirm before you sell.",
	},
	unknown = {
		id = "unknown",
		name = "Unknown",
		tier = 8,
		weight = 1,
		color = Color3.fromRGB(226, 236, 246),
		valueMultiplier = 46.0,
		researchMultiplier = 15.0,
		blurb = "No classification exists. Instruments behave oddly near it.",
	},
}

Rarities.byTier = {}
for _, id in ipairs(Rarities.order) do
	Rarities.byTier[Rarities.defs[id].tier] = Rarities.defs[id]
end

function Rarities.get(id)
	return Rarities.defs[id]
end

function Rarities.index(id)
	return Rarities.defs[id] and Rarities.defs[id].tier or 0
end

-- Published percentage text for a weight table, e.g. 0.15% or 58%.
function Rarities.formatChance(weight, total)
	if not total or total <= 0 then
		return "0%"
	end
	local percent = weight / total * 100
	if percent >= 10 then
		return string.format("%d%%", math.floor(percent + 0.5))
	elseif percent >= 1 then
		return string.format("%.1f%%", percent)
	elseif percent >= 0.1 then
		return string.format("%.2f%%", percent)
	end
	return string.format("%.3f%%", percent)
end

return Rarities
