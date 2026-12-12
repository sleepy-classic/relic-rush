--!nocheck
-- Prestige: pure maths for Expedition Prestige. The server, the preview panel
-- and the data tests all call this module, so the numbers shown are the
-- numbers applied. apply() never touches a relic record, the discovery
-- catalogue, the museum or the lifetime stats.
local root = script.Parent.Parent
local Config = require(root.Config.Prestige)
local Equipment = require(root.Config.Equipment)
local Outpost = require(root.Config.Outpost)

local Prestige = {}

function Prestige.count(data)
	local value = data and data.prestige and data.prestige.count
	return math.clamp(math.floor(tonumber(value) or 0), 0, Config.maxLevel)
end

-- The permanent bonus a player at this level carries into every run.
function Prestige.bonusFor(level)
	level = math.clamp(math.floor(tonumber(level) or 0), 0, Config.maxLevel)
	local per = Config.perLevel
	return {
		level = level,
		researchMult = level * per.researchMult,
		sellMult = level * per.sellMult,
		luck = math.min(level * per.luck, Config.maxLuck),
		museumSlots = math.floor(level / per.slotsEvery),
		startingCash = Config.startingCash + level * per.startingCash,
	}
end

function Prestige.requirement(data)
	local stats = (data and data.stats) or {}
	local relics = math.max(0, math.floor(tonumber(stats.extractions) or 0))
	local cash = math.max(0, math.floor(tonumber(stats.cashEarned) or 0))
	local need = Config.require
	return {
		met = relics >= need.relics and cash >= need.cashEarned,
		relics = relics,
		relicsNeed = need.relics,
		cashEarned = cash,
		cashNeed = need.cashEarned,
	}
end

local function countRelics(data)
	local relics, displayed, discovered = 0, 0, 0
	for _, relic in pairs((data and data.relics) or {}) do
		relics = relics + 1
		if relic.displaySlot then
			displayed = displayed + 1
		end
	end
	for _ in pairs((data and data.discovered) or {}) do
		discovered = discovered + 1
	end
	return relics, displayed, discovered
end

-- Everything the confirm screen must show before a player commits.
function Prestige.preview(data)
	local level = Prestige.count(data)
	local requirement = Prestige.requirement(data)
	local relics, displayed, discovered = countRelics(data)
	local nextLevel = math.min(level + 1, Config.maxLevel)
	return {
		available = requirement.met and level < Config.maxLevel,
		level = level,
		nextLevel = nextLevel,
		requirement = requirement,
		current = Prestige.bonusFor(level),
		bonus = Prestige.bonusFor(nextLevel),
		resets = Config.resets,
		keeps = Config.keeps,
		relics = relics,
		displayed = displayed,
		discovered = discovered,
		tokens = (data and data.prestige and data.prestige.tokens) or 0,
	}
end

local function startingKit()
	local owned = {}
	for id, def in pairs(Equipment.defs) do
		if def.ownedAtStart then
			owned[id] = true
		end
	end
	return owned
end

-- Runs the reset. Fails before changing anything when the requirement is not
-- met, and stops if a displayed relic would disappear.
function Prestige.apply(data, stamp)
	if type(data) ~= "table" then
		return { ok = false, error = "Profile not ready." }
	end
	local requirement = Prestige.requirement(data)
	if not requirement.met then
		return {
			ok = false,
			error = string.format("Prestige needs %d relics recovered and $%d earned.",
				requirement.relicsNeed, requirement.cashNeed),
		}
	end
	local level = Prestige.count(data)
	if level >= Config.maxLevel then
		return { ok = false, error = "Maximum prestige reached." }
	end
	local keptRelics, keptDisplayed = countRelics(data)
	local nextLevel = level + 1
	local bonus = Prestige.bonusFor(nextLevel)

	-- Progression resets.
	data.cash = bonus.startingCash
	data.researchPoints = 0
	data.research = { completed = {} }
	data.equipment = { owned = startingKit() }
	data.outpost = type(data.outpost) == "table" and data.outpost or {}
	data.outpost.stations = {}
	for _, id in ipairs(Outpost.order) do
		data.outpost.stations[id] = 1
	end
	data.regions = { meadowlands = true }
	data.zoneUnlocks = { fields = true }
	data.region = "meadowlands"
	data.regionProgress = {}
	data.shortcuts = {}
	local completedContracts = (data.contracts and data.contracts.completed) or 0
	data.contracts = { slots = {}, offers = {}, completed = completedContracts, lastAbandon = 0 }
	data.prestige = {
		count = nextLevel,
		tokens = ((data.prestige and data.prestige.tokens) or 0) + 1,
		lastAt = math.floor(tonumber(stamp) or 0),
	}

	-- The collection must not move. If it did, say so instead of reporting a
	-- clean reset.
	local _, stillDisplayed = countRelics(data)
	if stillDisplayed ~= keptDisplayed then
		return { ok = false, error = "A displayed relic would leave the museum. Prestige stopped." }
	end

	return {
		ok = true,
		level = nextLevel,
		bonus = bonus,
		tokens = data.prestige.tokens,
		relics = keptRelics,
		displayed = keptDisplayed,
	}
end

return Prestige
