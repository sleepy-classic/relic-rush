--!nocheck
-- Field contract templates. ContractService tracks progress and pays once.
-- Kinds: family, survey, quality, region, sell, rarity, site.
local Contracts = {}

Contracts.templates = {
	{
		id = "contract_instruments",
		title = "Instrument Survey",
		desc = "Recover 3 Ancient Instruments for the archive.",
		kind = "family",
		filter = { family = "instrument" },
		target = 3,
		reward = { cash = 520, research = 30 },
	},
	{
		id = "contract_fossils",
		title = "Fossil Bed Sweep",
		desc = "Recover 3 fossils and specimens from any bed.",
		kind = "family",
		filter = { family = "fossil" },
		target = 3,
		reward = { cash = 480, research = 28 },
	},
	{
		id = "contract_survey",
		title = "Signal Line",
		desc = "Survey 5 signals in Meadowlands.",
		kind = "survey",
		filter = {},
		target = 5,
		reward = { cash = 380, research = 22 },
	},
	{
		id = "contract_quality",
		title = "Presentation Grade",
		desc = "Recover 2 relics at quality 70 or better.",
		kind = "quality",
		filter = { quality = 70 },
		target = 2,
		reward = { cash = 700, research = 45 },
	},
	{
		id = "contract_region",
		title = "Meadowlands Records",
		desc = "Recover 6 relics anywhere in Meadowlands.",
		kind = "region",
		filter = { region = "meadowlands" },
		target = 6,
		reward = { cash = 620, research = 40 },
	},
	{
		id = "contract_sell",
		title = "Outpost Delivery",
		desc = "Sell 5 relics at the outpost.",
		kind = "sell",
		filter = {},
		target = 5,
		reward = { cash = 340, research = 18 },
	},
	{
		id = "contract_exceptional",
		title = "Museum Request",
		desc = "Recover 1 Exceptional or better relic.",
		kind = "rarity",
		filter = { rarityTier = 4 },
		target = 1,
		reward = { cash = 1100, research = 70 },
	},
	{
		id = "contract_buried",
		title = "Deep Deposit Work",
		desc = "Complete 4 extractions at buried deposits.",
		kind = "site",
		filter = { siteType = "buried" },
		target = 4,
		reward = { cash = 560, research = 34 },
	},

	-- Regional contracts (Milestone 3). template.region also filters progress.
	{
		id = "desert_survey",
		title = "Dustfall Line",
		desc = "Survey 5 signals in Dustfall Desert.",
		kind = "survey",
		region = "desert",
		filter = {},
		target = 5,
		reward = { cash = 520, research = 30 },
	},
	{
		id = "desert_caches",
		title = "Sealed Caches",
		desc = "Open 3 damaged research caches in Dustfall Desert.",
		kind = "site",
		region = "desert",
		filter = { siteType = "cache" },
		target = 3,
		reward = { cash = 700, research = 42 },
	},
	{
		id = "desert_fossils",
		title = "Dune Fossils",
		desc = "Recover 4 fossils in Dustfall Desert.",
		kind = "family",
		region = "desert",
		filter = { family = "fossil" },
		target = 4,
		reward = { cash = 650, research = 38 },
	},

	{
		id = "frost_survey",
		title = "Snow Line",
		desc = "Survey 5 signals in Frostline.",
		kind = "survey",
		region = "frostline",
		filter = {},
		target = 5,
		reward = { cash = 620, research = 36 },
	},
	{
		id = "frost_specimens",
		title = "Cold Storage",
		desc = "Recover 4 fossils and specimens in Frostline.",
		kind = "family",
		region = "frostline",
		filter = { family = "fossil" },
		target = 4,
		reward = { cash = 780, research = 46 },
	},
	{
		id = "frost_crystals",
		title = "Ice-Locked Seams",
		desc = "Recover 3 relics from crystal seams in Frostline.",
		kind = "site",
		region = "frostline",
		filter = { siteType = "crystal" },
		target = 3,
		reward = { cash = 840, research = 50 },
	},

	{
		id = "overgrown_survey",
		title = "Temple Roads",
		desc = "Survey 5 signals in Overgrown Ruins.",
		kind = "survey",
		region = "overgrown",
		filter = {},
		target = 5,
		reward = { cash = 760, research = 44 },
	},
	{
		id = "overgrown_machines",
		title = "Salvage the Works",
		desc = "Recover 4 mechanical relics in Overgrown Ruins.",
		kind = "family",
		region = "overgrown",
		filter = { family = "machine" },
		target = 4,
		reward = { cash = 920, research = 56 },
	},
	{
		id = "overgrown_chambers",
			title = "Hidden Chambers",
		desc = "Recover 3 relics from ancient structures in Overgrown Ruins.",
		kind = "site",
		region = "overgrown",
		filter = { siteType = "structure" },
		target = 3,
		reward = { cash = 880, research = 52 },
	},

	{
		id = "voltic_crystals",
		title = "Mineral Field",
		desc = "Recover 4 crystal relics in Voltic Basin.",
		kind = "family",
		region = "voltic",
		filter = { family = "crystal" },
		target = 4,
		reward = { cash = 1150, research = 68 },
	},
	{
		id = "voltic_anomaly",
		title = "Heat Signatures",
		desc = "Recover 3 relics from unstable anomalies in Voltic Basin.",
		kind = "site",
		region = "voltic",
		filter = { siteType = "anomaly" },
		target = 3,
		reward = { cash = 1250, research = 72 },
	},
	{
		id = "voltic_quality",
		title = "Clean Cuts",
		desc = "Recover 3 relics at quality 75 or better in Voltic Basin.",
		kind = "quality",
		region = "voltic",
		filter = { quality = 75 },
		target = 3,
		reward = { cash = 1350, research = 80 },
	},

	{
		id = "astral_survey",
		title = "Crater Sweep",
		desc = "Survey 6 signals in Astral Crater.",
		kind = "survey",
		region = "astral",
		filter = {},
		target = 6,
		reward = { cash = 1400, research = 85 },
	},
	{
		id = "astral_anomaly",
		title = "Signal Studies",
		desc = "Recover 4 anomaly fragments in Astral Crater.",
		kind = "family",
		region = "astral",
		filter = { family = "anomaly" },
		target = 4,
		reward = { cash = 1750, research = 105 },
	},
	{
		id = "astral_exotic",
		title = "Outside the Catalogue",
		desc = "Recover 1 Mythic or better relic in Astral Crater.",
		kind = "rarity",
		region = "astral",
		filter = { rarityTier = 6 },
		target = 1,
		reward = { cash = 2400, research = 140 },
	},
}

Contracts.maxActive = 3

function Contracts.get(id)
	for _, template in ipairs(Contracts.templates) do
		if template.id == id then
			return template
		end
	end
	return nil
end

-- Templates offered in a region first, then the rest of the board.
function Contracts.forRegion(regionId)
	local localList = {}
	local rest = {}
	for _, template in ipairs(Contracts.templates) do
		if template.region == regionId then
			table.insert(localList, template.id)
		else
			table.insert(rest, template.id)
		end
	end
	return localList, rest
end

return Contracts
