--!nocheck
-- Expedition Prestige: the optional long-term reset. One config, so the plan
-- the player reads and the reset the server runs cannot disagree.
local Prestige = {}

-- Lifetime work, never current cash, so a reset cannot loop back to itself.
Prestige.require = {
	relics = 30, -- total extractions over the profile's whole life
	cashEarned = 7500, -- lifetime cash earned, not the cash on hand
}

Prestige.startingCash = 250
Prestige.maxLevel = 20

-- Every level adds these. Nothing is taken away from the player's collection.
Prestige.perLevel = {
	researchMult = 0.15, -- +15% research points
	sellMult = 0.05, -- +5% sale value
	luck = 0.01, -- +1% luck on rarity rolls
	startingCash = 200, -- extra starting cash after the reset
	slotsEvery = 2, -- one extra museum slot every two levels
}
Prestige.maxLuck = 0.15

-- The reset swaps progression for a permanent bonus. The relic records, the
-- discovery catalogue, the museum and the lifetime stats never reset.
Prestige.resets = {
	"Cash goes back to the prestige starting cash.",
	"Research points and research projects reset.",
	"Equipment goes back to the starting scanner and excavator.",
	"Outpost stations go back to level 1.",
	"Regions relock and you return to the Meadowlands outpost.",
	"Contract slots clear. The completed count stays.",
	"Surveyed sites and shortcuts reset.",
}

Prestige.keeps = {
	"Every relic in your backpack and on display.",
	"Your discovery catalogue and collection record.",
	"Lifetime stats, best quality and best rarity.",
	"Museum displays, favourite and locked relics.",
	"Daily and weekly goals.",
	"Prestige level and tokens.",
	"Settings, tutorial status and achievements.",
}

return Prestige
