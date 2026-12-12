--!nocheck
-- Stats: the single place that turns owned equipment, completed research and
-- outpost levels into the numbers the services use. Pure: no Roblox services,
-- so the test harness can run it.
local root = script.Parent.Parent
local Balance = require(root.Config.Balance)
local Equipment = require(root.Config.Equipment)
local Research = require(root.Config.Research)
local Outpost = require(root.Config.Outpost)
local Prestige = require(root.Shared.Prestige)

local Stats = {}

local function addMods(target, mods)
	if not mods then
		return
	end
	for key, value in pairs(mods) do
		if type(value) == "number" then
			if key == "contractBonus" then
				target.contractBonus = (target.contractBonus or 0) + value
			else
				target[key] = (target[key] or 0) + value
			end
		end
	end
end

-- Returns a fresh table. Deliberately additive so a UI can show deltas.
function Stats.compute(data)
	local result = {}
	local flags = {}
	for key, value in pairs(Balance.BaseStats) do
		result[key] = value
	end
	result.contractBonus = 0

	if data then
		local owned = (data.equipment and data.equipment.owned) or {}
		for id in pairs(owned) do
			local def = Equipment.get(id)
			if def then
				addMods(result, def.mods)
				for flag in pairs(def.flags or {}) do
					flags[flag] = true
				end
			end
		end

		local completed = (data.research and data.research.completed) or {}
		for id in pairs(completed) do
			local node = Research.get(id)
			if node then
				addMods(result, node.mods)
				for flag in pairs(node.flags or {}) do
					flags[flag] = true
				end
			end
		end

		local stations = (data.outpost and data.outpost.stations) or {}
		for id, level in pairs(stations) do
			local def = Outpost.get(id)
			if def then
				local info = def.levels[math.clamp(level or 1, 1, #def.levels)]
				if info then
					addMods(result, info.mods)
				end
			end
		end

		-- Expedition Prestige: the permanent bonus a reset buys.
		local prestige = Prestige.bonusFor(Prestige.count(data))
		result.researchMult = (result.researchMult or 1) + prestige.researchMult
		result.sellMult = (result.sellMult or 1) + prestige.sellMult
		result.luck = (result.luck or 0) + prestige.luck
		result.museumSlots = (result.museumSlots or 0) + prestige.museumSlots
	end

	-- Soft caps keep late-game numbers sane.
	result.luck = math.min(result.luck or 0, Balance.Luck.softCap)
	result.tolerance = math.clamp(result.tolerance or 0.17, Balance.Extraction.minimumTolerance, Balance.Extraction.maximumTolerance)
	result.scanCooldown = math.max(0.7, result.scanCooldown or 3)
	result.batteryCost = math.max(2, result.batteryCost or 9)
	result.batteryMax = math.max(20, result.batteryMax or 100)
	result.batteryRegen = math.max(0.5, result.batteryRegen or 4)
	result.carry = math.max(1, math.floor(result.carry or 8))
	result.travelCooldown = math.max(Balance.Regions.fastTravelCooldown, result.travelCooldown or Balance.Regions.travelCooldown)
	result.museumSlots = math.max(0, math.floor(result.museumSlots or 3))
	result.flags = flags
	return result
end

-- Stats after hypothetically buying one equipment upgrade. Used by the shop
-- comparison so the player sees the exact delta before paying.
function Stats.withEquipment(data, equipmentId)
	local copy = {
		equipment = { owned = {} },
		research = { completed = {} },
		outpost = { stations = {} },
	}
	if data then
		for id in pairs((data.equipment and data.equipment.owned) or {}) do
			copy.equipment.owned[id] = true
		end
		for id in pairs((data.research and data.research.completed) or {}) do
			copy.research.completed[id] = true
		end
		for id, level in pairs((data.outpost and data.outpost.stations) or {}) do
			copy.outpost.stations[id] = level
		end
	end
	copy.equipment.owned[equipmentId] = true
	return Stats.compute(copy)
end

function Stats.sellMultiplier(data)
	return Stats.compute(data).sellMult
end

function Stats.researchMultiplier(data)
	return Stats.compute(data).researchMult
end

return Stats
