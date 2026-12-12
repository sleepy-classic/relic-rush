--!nocheck
-- Server events: one event at a time, on a fixed clock every server shares.
-- Each event changes luck or research, and pays a reward when it ends.
local Events = {}

-- Six minutes of calm, then a three and a half minute event. The clock is
-- derived from os.time(), so every server and the tests agree on the schedule.
Events.cycleSeconds = 600
Events.activeSeconds = 210
Events.tickSeconds = 2

Events.list = {
	{
		id = "meteor_shower",
		name = "Meteor Shower",
		short = "METEOR",
		desc = "Anomaly fragments fall across the regions. Every find rolls with more luck.",
		effect = "Luck +12% on every relic roll.",
		luckBonus = 0.12,
		researchMult = 1,
		reward = { cash = 420, research = 30 },
	},
	{
		id = "relic_rush",
		name = "Relic Rush",
		short = "RUSH",
		desc = "Signal noise sharpens. Clean cuts come easier while the rush lasts.",
		effect = "Luck +8% and +6 quality on every find.",
		luckBonus = 0.08,
		qualityBonus = 6,
		researchMult = 1,
		reward = { cash = 360, research = 26 },
	},
	{
		id = "sandstorm_surge",
		name = "Sandstorm Surge",
		short = "SURGE",
		desc = "A dry front lifts the old caches toward the surface.",
		effect = "Luck +6% on every relic roll.",
		luckBonus = 0.06,
		researchMult = 1,
		reward = { cash = 300, research = 22 },
	},
	{
		id = "research_convoy",
		name = "Research Convoy",
		short = "CONVOY",
		desc = "A shared shipment reaches the outpost. Research from every relic pays double.",
		effect = "Research points doubled.",
		luckBonus = 0,
		researchMult = 2,
		reward = { cash = 260, research = 60 },
	},
}

function Events.get(id)
	for _, def in ipairs(Events.list) do
		if def.id == id then
			return def
		end
	end
	return nil
end

return Events
