--!nocheck
-- Balance: one file for every economy and pacing number.
-- Tuning notes are written next to the numbers so tuning does not need code
-- changes in the services.
local Balance = {}

Balance.StartingCash = 250
Balance.StartingResearch = 0
Balance.ProfileVersion = 2

-- Stat breakdown. Every upgrade, research node and outpost station adds to
-- these numbers; nothing is multiplied except the two explicit multipliers.
Balance.BaseStats = {
	scanRange = 95, -- studs
	scanCooldown = 3.0, -- seconds between scans
	batteryMax = 100,
	batteryRegen = 4, -- per second
	batteryCost = 9, -- per scan
	carry = 8, -- relics in the backpack
	qualityBonus = 0,
	conditionBonus = 0,
	tolerance = 0.17, -- half-width of the extraction hit window (0-1 bar)
	stabilityBonus = 0,
	luck = 0, -- shifts rarity weights upward
	sellMult = 1,
	researchMult = 1,
	museumSlots = 3,
}

Balance.Scan = {
	claimSeconds = 150, -- a scanned site stays yours this long
	sitesPerRegion = 24,
	beaconRadius = 400, -- sites sent to the client (display only)
}

Balance.Extraction = {
	baseRounds = 3,
	carefulRounds = 2,
	roundSeconds = 1.55,
	maxSecondsSlack = 1.2, -- grace before a round times out
	hitQuality = 9, -- quality points for a perfect hit
	goodQuality = 5,
	missStabilityLoss = 16,
	carefulQualityBonus = 4, -- per extra round completed
	minimumTolerance = 0.12,
	maximumTolerance = 0.34,
}

Balance.Sites = {
	respawnSeconds = 180,
	interactDistance = 26,
}

Balance.Quality = {
	min = 5,
	max = 100,
	baseLow = 32,
	baseHigh = 66,
	siteMultiplier = 1.0,
	conditionLow = 52,
	conditionHigh = 88,
}

Balance.Economy = {
	sellConfirmThreshold = 2500, -- show the full calculation above this value
	museumSellBonusPerSet = 0.005, -- tiny bonus per completed family set
	researchKeepsRecord = true, -- researched relics are consumed, record stays
}

Balance.Contracts = {
	slots = 3,
	offers = 4,
	abandonCooldown = 20,
}

Balance.Regions = {
	travelCooldown = 2,
}

Balance.Save = {
	autosaveSeconds = 120,
	retries = 4,
	retryBaseDelay = 1.2,
	lockTimeout = 90,
	shutdownBudget = 25,
}

Balance.Tutorial = {
	cashReward = 150,
	researchReward = 15,
	firstZoneUnlockCost = 0,
}

Balance.Luck = {
	maxTier = 8,
	softCap = 0.9, -- luck beyond this does almost nothing
}

return Balance
