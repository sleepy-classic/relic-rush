--!nocheck
-- OutpostService: station upgrades, display slots and the parts that show it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outpost = require(ReplicatedStorage.Config.Outpost)
local Stats = require(ReplicatedStorage.Shared.Stats)
local PlayerData = require(script.Parent.PlayerDataService)
local OutpostBuilder = require(script.Parent.Parent.World.OutpostBuilder)

local OutpostService = {}

local function upgrade(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local def = Outpost.get(payload.id)
	if not def then
		return { ok = false, error = "Unknown station." }
	end
	local level = data.outpost.stations[def.id] or 1
	if level >= #def.levels then
		return { ok = false, error = "This station is fully upgraded." }
	end
	local nextInfo = def.levels[level + 1]
	if data.cash < nextInfo.cost then
		return { ok = false, error = string.format("Not enough cash ($%d needed).", nextInfo.cost) }
	end
	if not PlayerData.SpendCash(player, nextInfo.cost) then
		return { ok = false, error = "Upgrade could not be completed." }
	end
	data.outpost.stations[def.id] = level + 1
	PlayerData.MarkDirty(player)
	local stats = Stats.compute(data)
	OutpostBuilder.Refresh(player, def.id)
	PlayerData.PushState(player)
	PlayerData.Toast(player, string.format("%s is now level %d.", def.name, level + 1), "success")
	return { ok = true, data = { level = level + 1, stats = stats, cash = data.cash } }
end

function OutpostService.Handle(player, action, payload)
	if action == "BuyStation" then
		return upgrade(player, payload)
	end
	return { ok = false, error = "Unknown outpost action." }
end

return OutpostService
