--!nocheck
-- Research tree: permanent knowledge bought with research points.
local Research = {}

Research.order = {
	"survey_1", "survey_2", "survey_3", "survey_4",
	"extract_1", "extract_2", "extract_3", "extract_4",
	"field_1", "archive_1", "archive_2", "archive_3", "archive_4", "archive_5",
	"region_dustfall", "region_frostline", "region_overgrown", "region_voltic", "region_astral",
}

Research.branches = {
	{ id = "survey", name = "Survey" },
	{ id = "extract", name = "Extraction" },
	{ id = "field", name = "Fieldcraft" },
	{ id = "archive", name = "Archives" },
	{ id = "regions", name = "Expedition Routes" },
}

Research.defs = {
	survey_1 = { id = "survey_1", name = "Signal Cartography", branch = "survey", cost = 40,
		mods = { scanRange = 20 }, desc = "Map signal falloff. Scanner range +20 studs.",
		requires = {} },
	survey_2 = { id = "survey_2", name = "Wide Sweep", branch = "survey", cost = 120,
		mods = { scanCooldown = -0.5 }, desc = "Sweep the band faster. Scan cooldown -0.5s.",
		requires = { "survey_1" } },
	survey_3 = { id = "survey_3", name = "Deep Listening", branch = "survey", cost = 400,
		mods = { scanRange = 40, batteryMax = 20 }, desc = "Read weak returns. Range +40, battery +20.",
		requires = { "survey_2" } },
	survey_4 = { id = "survey_4", name = "Anomaly Theory", branch = "survey", cost = 1500,
		mods = { luck = 0.05 }, flags = { siteFamilyPreview = true },
		desc = "Preview a site's relic family before you commit. +5% luck.",
		requires = { "survey_3" } },

	extract_1 = { id = "extract_1", name = "Soil Reading", branch = "extract", cost = 50,
		mods = { tolerance = 0.03 }, desc = "Read soil before cutting. Timing window +0.03.",
		requires = {} },
	extract_2 = { id = "extract_2", name = "Steady Hands", branch = "extract", cost = 150,
		mods = { stabilityBonus = 8 }, desc = "Misses cost less stability (+8 stability).",
		requires = { "extract_1" } },
	extract_3 = { id = "extract_3", name = "Core Sampling", branch = "extract", cost = 500,
		mods = { qualityBonus = 6 }, desc = "Take a cleaner core. Quality +6.",
		requires = { "extract_2" } },
	extract_4 = { id = "extract_4", name = "Resonance Control", branch = "extract", cost = 1800,
		mods = { tolerance = 0.05, qualityBonus = 6 }, desc = "Window +0.05 and quality +6.",
		requires = { "extract_3" } },

	field_1 = { id = "field_1", name = "Field Kit Discipline", branch = "field", cost = 90,
		mods = { carry = 3 }, desc = "Pack tighter. Carry 3 more relics.",
		requires = {} },

	archive_1 = { id = "archive_1", name = "Rarity Index", branch = "archive", cost = 60,
		mods = { luck = 0.03 }, desc = "Know what to look for. +3% luck.",
		requires = {} },
	archive_2 = { id = "archive_2", name = "Appraisal Charts", branch = "archive", cost = 200,
		mods = { sellMult = 0.06 }, desc = "Price finds properly. Sale value +6%.",
		requires = { "archive_1" } },
	archive_3 = { id = "archive_3", name = "Deep Provenance", branch = "archive", cost = 700,
		mods = { researchMult = 0.12 }, desc = "Context raises research yield. +12% research points.",
		requires = { "archive_2" } },
	archive_4 = { id = "archive_4", name = "Lost Catalogues", branch = "archive", cost = 2200,
		mods = { luck = 0.05, sellMult = 0.08 }, desc = "+5% luck and +8% sale value.",
		requires = { "archive_3" } },
	archive_5 = { id = "archive_5", name = "Unknown Class", branch = "archive", cost = 6000,
		mods = { luck = 0.06 }, flags = { fullOddsTable = true },
		desc = "Exact per-site odds in the catalogue. +6% luck.",
		requires = { "archive_4" } },

	region_dustfall = { id = "region_dustfall", name = "Dustfall Route", branch = "regions", cost = 250,
		mods = {}, reveals = "desert",
		desc = "Chart the dune road. Reveals Dustfall Desert and makes its gate usable.",
		requires = { "archive_1" } },
	region_frostline = { id = "region_frostline", name = "Frostline Route", branch = "regions", cost = 450,
		mods = {}, reveals = "frostline",
		desc = "Mark the snow passes. Reveals Frostline.",
		requires = { "region_dustfall" } },
	region_overgrown = { id = "region_overgrown", name = "Overgrown Route", branch = "regions", cost = 800,
		mods = {}, reveals = "overgrown",
		desc = "Trace the temple roads. Reveals Overgrown Ruins.",
		requires = { "region_frostline" } },
	region_voltic = { id = "region_voltic", name = "Voltic Route", branch = "regions", cost = 1400,
		mods = {}, reveals = "voltic",
		desc = "Map the geothermal shelf. Reveals Voltic Basin.",
		requires = { "region_overgrown" } },
	region_astral = { id = "region_astral", name = "Astral Route", branch = "regions", cost = 2400,
		mods = {}, reveals = "astral",
		desc = "Plot the crater approach. Reveals Astral Crater.",
		requires = { "region_voltic", "archive_4" } },
}

Research.count = #Research.order

function Research.get(id)
	return Research.defs[id]
end

function Research.requirementsMet(node, completed)
	for _, id in ipairs(node.requires or {}) do
		if not completed[id] then
			return false
		end
	end
	return true
end

return Research
