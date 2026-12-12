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

return Contracts
