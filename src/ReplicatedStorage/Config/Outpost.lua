--!nocheck
-- Outpost stations. Levels 1-4 each, cash upgrades, stat bonuses and a visible
-- part change in the personal plot.
local Outpost = {}

Outpost.order = {
	"research_lab",
	"appraisal_desk",
	"storage_vault",
	"tool_workshop",
	"power_station",
	"transport_garage",
	"museum_gallery",
	"planning_room",
}

Outpost.defs = {
	research_lab = {
		id = "research_lab", name = "Research Lab", color = Color3.fromRGB(96, 208, 190),
		blurb = "Raises research yield when you research a relic.",
		levels = {
			{ cost = 0, mods = {}, text = "Basic bench and a notebook." },
			{ cost = 2500, mods = { researchMult = 0.05 }, text = "+5% research points." },
			{ cost = 14000, mods = { researchMult = 0.10 }, text = "+10% research points." },
			{ cost = 72000, mods = { researchMult = 0.18 }, text = "+18% research points." },
		},
	},
	appraisal_desk = {
		id = "appraisal_desk", name = "Appraisal Desk", color = Color3.fromRGB(232, 176, 92),
		blurb = "Better pricing on every sale.",
		levels = {
			{ cost = 0, mods = {}, text = "A folding table and a lamp." },
			{ cost = 2000, mods = { sellMult = 0.04 }, text = "+4% sale value." },
			{ cost = 11000, mods = { sellMult = 0.09 }, text = "+9% sale value." },
			{ cost = 60000, mods = { sellMult = 0.15 }, text = "+15% sale value." },
		},
	},
	storage_vault = {
		id = "storage_vault", name = "Storage Vault", color = Color3.fromRGB(140, 168, 200),
		blurb = "Carry capacity and display slots.",
		levels = {
			{ cost = 0, mods = {}, text = "A single crate." },
			{ cost = 3000, mods = { carry = 4, museumSlots = 1 }, text = "Carry +4, display +1." },
			{ cost = 16000, mods = { carry = 8, museumSlots = 2 }, text = "Carry +8, display +2." },
			{ cost = 80000, mods = { carry = 14, museumSlots = 4 }, text = "Carry +14, display +4." },
		},
	},
	tool_workshop = {
		id = "tool_workshop", name = "Tool Workshop", color = Color3.fromRGB(196, 160, 120),
		blurb = "Sharpens every extraction.",
		levels = {
			{ cost = 0, mods = {}, text = "A vise and a whetstone." },
			{ cost = 4000, mods = { qualityBonus = 2, stabilityBonus = 4 }, text = "Quality +2, stability +4." },
			{ cost = 20000, mods = { qualityBonus = 4, stabilityBonus = 8 }, text = "Quality +4, stability +8." },
			{ cost = 95000, mods = { qualityBonus = 7, stabilityBonus = 12 }, text = "Quality +7, stability +12." },
		},
	},
	power_station = {
		id = "power_station", name = "Power Station", color = Color3.fromRGB(232, 208, 96),
		blurb = "Battery size and recharge rate.",
		levels = {
			{ cost = 0, mods = {}, text = "One hand-cranked cell." },
			{ cost = 3500, mods = { batteryMax = 25, batteryRegen = 1 }, text = "Battery +25, recharge +1/s." },
			{ cost = 18000, mods = { batteryMax = 45, batteryRegen = 2 }, text = "Battery +45, recharge +2/s." },
			{ cost = 90000, mods = { batteryMax = 75, batteryRegen = 3 }, text = "Battery +75, recharge +3/s." },
		},
	},
	transport_garage = {
		id = "transport_garage", name = "Transport Garage", color = Color3.fromRGB(160, 176, 196),
		blurb = "Condition bonus from a smoother ride home.",
		levels = {
			{ cost = 0, mods = {}, text = "A hand cart." },
			{ cost = 6000, mods = { conditionBonus = 3 }, text = "Condition +3." },
			{ cost = 28000, mods = { conditionBonus = 6, carry = 3 }, text = "Condition +6, carry +3." },
			{ cost = 130000, mods = { conditionBonus = 10, carry = 6 }, text = "Condition +10, carry +6." },
		},
	},
	museum_gallery = {
		id = "museum_gallery", name = "Museum Gallery", color = Color3.fromRGB(226, 132, 168),
		blurb = "More display plinths and a small sale bonus.",
		levels = {
			{ cost = 0, mods = {}, text = "One shelf by the door." },
			{ cost = 5000, mods = { museumSlots = 3 }, text = "Display +3." },
			{ cost = 24000, mods = { museumSlots = 6, sellMult = 0.02 }, text = "Display +6, sale +2%." },
			{ cost = 110000, mods = { museumSlots = 10, sellMult = 0.05 }, text = "Display +10, sale +5%." },
		},
	},
	planning_room = {
		id = "planning_room", name = "Expedition Planning Room", color = Color3.fromRGB(120, 200, 150),
		blurb = "Contract rewards grow with a proper planning room.",
		levels = {
			{ cost = 0, mods = {}, text = "A map nailed to a board." },
			{ cost = 4500, mods = { contractBonus = 0.05 }, text = "+5% contract cash." },
			{ cost = 22000, mods = { contractBonus = 0.10 }, text = "+10% contract cash." },
			{ cost = 100000, mods = { contractBonus = 0.18 }, text = "+18% contract cash." },
		},
	},
}

Outpost.maxLevel = 4

function Outpost.get(id)
	return Outpost.defs[id]
end

function Outpost.levelInfo(id, level)
	local def = Outpost.defs[id]
	if not def then
		return nil
	end
	return def.levels[Util_clamp(level or 1, 1, #def.levels)]
end

function Util_clamp(value, low, high)
	if value < low then
		return low
	elseif value > high then
		return high
	end
	return value
end

return Outpost
