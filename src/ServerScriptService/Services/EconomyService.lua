--!nocheck
-- EconomyService: the sell / research / display decision. All three are
-- server-authoritative and pay once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Relics = require(ReplicatedStorage.DataDefinitions.Relics)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Valuation = require(ReplicatedStorage.Shared.Valuation)
local PlayerData = require(script.Parent.PlayerDataService)
local RelicService = require(script.Parent.RelicService)
local ContractService = require(script.Parent.ContractService)
local EventService = require(script.Parent.EventService)
local GoalService = require(script.Parent.GoalService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local TutorialService = require(script.Parent.TutorialService)

local EconomyService = {}

local function findOwned(data, uid)
	if type(uid) ~= "string" or #uid > 40 then
		return nil
	end
	local record = data.relics[uid]
	if not record then
		return nil
	end
	for _, candidate in ipairs(data.inventory) do
		if candidate == uid then
			return record
		end
	end
	return nil
end

local function freeSlot(data, slots)
	local used = {}
	for _, relic in pairs(data.relics) do
		if relic.displaySlot then
			used[relic.displaySlot] = true
		end
	end
	for slot = 1, slots do
		if not used[slot] then
			return slot
		end
	end
	return nil
end

local function decide(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local choice = payload.choice
	if choice ~= "sell" and choice ~= "research" and choice ~= "display" then
		return { ok = false, error = "Unknown choice." }
	end
	local record = findOwned(data, payload.uid)
	if not record then
		return { ok = false, error = "Relic is not in your backpack." }
	end
	local def = Relics.get(record.id)
	if not def then
		return { ok = false, error = "Unknown relic." }
	end
	local stats = Stats.compute(data)

	if choice == "sell" then
		if record.locked then
			return { ok = false, error = "This relic is locked. Unlock it first." }
		end
		if #data.inventory <= 0 then
			return { ok = false, error = "Backpack is empty." }
		end
		local breakdown = Valuation.breakdown(record, def, stats.sellMult)
		if not RelicService.removeFromInventory(data, record.uid) then
			return { ok = false, error = "Relic is not in your backpack." }
		end
		data.relics[record.uid] = nil
		data.stats.sold = data.stats.sold + 1
		PlayerData.GrantCash(player, breakdown.total)
		ContractService.track(player, { kind = "sell", amount = 1 })
		GoalService.track(player, { kind = "sell", amount = 1 })
		ObjectiveService.track(player, { kind = "sell" })
		TutorialService.advance(player, "sell")
		PlayerData.PushState(player)
		return { ok = true, data = { choice = "sell", cash = breakdown.total, breakdown = breakdown } }

	elseif choice == "research" then
		if record.locked then
			return { ok = false, error = "This relic is locked. Unlock it first." }
		end
		local points = Valuation.researchPoints(record, def, stats.researchMult)
		-- The Research Convoy event doubles research for its window.
		points = math.floor(points * EventService.ResearchMultiplier() + 0.5)
		if not RelicService.removeFromInventory(data, record.uid) then
			return { ok = false, error = "Relic is not in your backpack." }
		end
		data.relics[record.uid] = nil
		data.stats.researched = data.stats.researched + 1
		PlayerData.GrantResearch(player, points)
		GoalService.track(player, { kind = "research", amount = 1 })
		ObjectiveService.track(player, { kind = "research" })
		TutorialService.advance(player, "research")
		PlayerData.PushState(player)
		return { ok = true, data = { choice = "research", research = points } }

	elseif choice == "display" then
		local slots = stats.museumSlots
		if slots <= 0 then
			return { ok = false, error = "No display slots. Upgrade the Museum Gallery." }
		end
		local slot = freeSlot(data, slots)
		if not slot then
			return { ok = false, error = "Every display slot is full." }
		end
		record.displaySlot = slot
		if not RelicService.removeFromInventory(data, record.uid) then
			record.displaySlot = nil
			return { ok = false, error = "Relic is not in your backpack." }
		end
		data.stats.displayed = data.stats.displayed + 1
		GoalService.track(player, { kind = "display", amount = 1 })
		PlayerData.PushState(player)
		return { ok = true, data = { choice = "display", slot = slot } }
	end
	return { ok = false, error = "Unknown choice." }
end

local function removeDisplay(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local slot = tonumber(payload.slot)
	if not slot or slot < 1 or slot > 64 then
		return { ok = false, error = "Invalid slot." }
	end
	local stats = Stats.compute(data)
	if #data.inventory >= stats.carry then
		return { ok = false, error = "Backpack full. Make room first." }
	end
	for _, relic in pairs(data.relics) do
		if relic.displaySlot == slot then
			relic.displaySlot = nil
			table.insert(data.inventory, relic.uid)
			PlayerData.MarkDirty(player)
			PlayerData.PushState(player)
			return { ok = true }
		end
	end
	return { ok = false, error = "That display slot is empty." }
end

local function toggleLock(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local record = findOwned(data, payload.uid)
	if not record then
		record = data.relics[payload.uid]
	end
	if not record then
		return { ok = false, error = "Relic not found." }
	end
	record.locked = not record.locked
	PlayerData.MarkDirty(player)
	PlayerData.PushState(player)
	return { ok = true, data = { locked = record.locked } }
end

local function toggleFavourite(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local relicId = payload.relicId
	if type(relicId) ~= "string" or #relicId > 40 or not Relics.get(relicId) then
		return { ok = false, error = "Unknown relic." }
	end
	local record = data.discovered[relicId]
	if not record then
		return { ok = false, error = "You have not found that relic yet." }
	end
	record.favourite = not record.favourite
	PlayerData.MarkDirty(player)
	PlayerData.PushState(player)
	return { ok = true, data = { favourite = record.favourite } }
end

function EconomyService.Handle(player, action, payload)
	if action == "Decide" then
		return decide(player, payload)
	elseif action == "RemoveDisplay" then
		return removeDisplay(player, payload)
	elseif action == "Lock" then
		return toggleLock(player, payload)
	elseif action == "Favourite" then
		return toggleFavourite(player, payload)
	end
	return { ok = false, error = "Unknown economy action." }
end

return EconomyService
