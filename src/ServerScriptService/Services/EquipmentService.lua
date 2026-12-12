--!nocheck
-- EquipmentService: validates and applies equipment purchases.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Config.Equipment)
local Outpost = require(ReplicatedStorage.Config.Outpost)
local Stats = require(ReplicatedStorage.Shared.Stats)
local PlayerData = require(script.Parent.PlayerDataService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local TutorialService = require(script.Parent.TutorialService)

local EquipmentService = {}

local function requirementText(player, def)
	local data = PlayerData.Get(player)
	if def.requiresResearch and not (data.research.completed[def.requiresResearch]) then
		local Research = require(ReplicatedStorage.Config.Research)
		local node = Research.get(def.requiresResearch)
		return "Requires research: " .. (node and node.name or def.requiresResearch)
	end
	if def.requiresStation then
		local level = data.outpost.stations[def.requiresStation.station] or 1
		if level < def.requiresStation.level then
			local station = Outpost.get(def.requiresStation.station)
			return string.format("Requires %s level %d.", station and station.name or def.requiresStation.station, def.requiresStation.level)
		end
	end
	if def.requires and not data.equipment.owned[def.requires] then
		local previous = Equipment.get(def.requires)
		return "Requires " .. (previous and previous.name or def.requires) .. " first."
	end
	return nil
end

local function purchase(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local def = Equipment.get(payload.id)
	if not def then
		return { ok = false, error = "Unknown upgrade." }
	end
	if data.equipment.owned[def.id] then
		return { ok = false, error = "You already own that upgrade." }
	end
	local blocked = requirementText(player, def)
	if blocked then
		return { ok = false, error = blocked }
	end
	if data.cash < def.cost then
		return { ok = false, error = string.format("Not enough cash ($%d needed).", def.cost) }
	end
	if not PlayerData.SpendCash(player, def.cost) then
		return { ok = false, error = "Purchase could not be completed." }
	end
	data.equipment.owned[def.id] = true
	PlayerData.MarkDirty(player)
	ObjectiveService.track(player, { kind = "upgrade" })
	TutorialService.advance(player, "upgrade")
	local stats = Stats.compute(data)
	PlayerData.PushState(player)
	PlayerData.Toast(player, def.name .. " installed.", "success")
	return { ok = true, data = { stats = stats, cash = data.cash } }
end

function EquipmentService.Handle(player, action, payload)
	if action == "BuyEquipment" then
		return purchase(player, payload)
	end
	return { ok = false, error = "Unknown equipment action." }
end

return EquipmentService
