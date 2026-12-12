--!nocheck
-- Daily and weekly goals. Small, repeatable targets with a cash and research
-- reward. Core progression never depends on a streak: these only add on top.
-- Kinds match the events the services already send: relic, scan, sell,
-- research, display, contract.
local Goals = {}

Goals.periods = { "daily", "weekly" }

Goals.daily = {
	{ id = "daily_field_work", title = "Field Work", desc = "Recover 5 relics.", kind = "relic", target = 5,
		reward = { cash = 350, research = 20 } },
	{ id = "daily_signal_sweep", title = "Signal Sweep", desc = "Survey 12 signals.", kind = "scan", target = 12,
		reward = { cash = 250, research = 15 } },
	{ id = "daily_cash_out", title = "Cash Out", desc = "Sell 3 relics at the outpost.", kind = "sell", target = 3,
		reward = { cash = 300, research = 12 } },
	{ id = "daily_gallery", title = "Gallery Day", desc = "Put 1 relic on display.", kind = "display", target = 1,
		reward = { cash = 200, research = 25 } },
}

Goals.weekly = {
	{ id = "weekly_field_work", title = "Week of Digs", desc = "Recover 30 relics.", kind = "relic", target = 30,
		reward = { cash = 2500, research = 150 } },
	{ id = "weekly_cash_out", title = "Week of Sales", desc = "Sell 15 relics.", kind = "sell", target = 15,
		reward = { cash = 1800, research = 110 } },
	{ id = "weekly_contracts", title = "Contract Runner", desc = "Complete 4 field contracts.", kind = "contract", target = 4,
		reward = { cash = 2200, research = 140 } },
	{ id = "weekly_research", title = "Lab Week", desc = "Research 10 relics.", kind = "research", target = 10,
		reward = { cash = 1600, research = 90 } },
}

function Goals.listFor(period)
	if period == "daily" then
		return Goals.daily
	elseif period == "weekly" then
		return Goals.weekly
	end
	return {}
end

function Goals.get(period, id)
	for _, def in ipairs(Goals.listFor(period)) do
		if def.id == id then
			return def
		end
	end
	return nil
end

return Goals
