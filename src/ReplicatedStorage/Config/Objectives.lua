--!nocheck
-- Objective chain: one small goal is always on screen. Each step advances by
-- itself when the player does the thing, and pays a tiny reward once.
local Objectives = {}

Objectives.steps = {
	{
		id = "obj_survey",
		title = "Survey a site",
		text = "Stand near a site and press SCAN.",
		kind = "scan",
		reward = { cash = 40, research = 4 },
	},
	{
		id = "obj_find",
		title = "Find your first relic",
		text = "Press DIG at your site, then finish the dig.",
		kind = "relic",
		reward = { cash = 60, research = 6 },
	},
	{
		id = "obj_sell",
		title = "Sell a relic",
		text = "Use SELL on the relic card to take the cash.",
		kind = "sell",
		reward = { cash = 80, research = 8 },
	},
	{
		id = "obj_study",
		title = "Unlock Research",
		text = "Open LAB and research a relic or a project.",
		kind = "research",
		reward = { cash = 80, research = 10 },
	},
	{
		id = "obj_zone",
		title = "Open the Creek",
		text = "Open MAP and unlock the Creek Dig zone.",
		kind = "zone",
		reward = { cash = 100, research = 10 },
	},
	{
		id = "obj_gear",
		title = "Upgrade your kit",
		text = "Open GEAR and buy one upgrade.",
		kind = "upgrade",
		reward = { cash = 120, research = 12 },
	},
}

Objectives.finishReward = { cash = 150, research = 15 }

return Objectives
