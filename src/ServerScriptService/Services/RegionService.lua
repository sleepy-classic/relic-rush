--!nocheck
-- RegionService: unlock a region, travel between regions, open zones and go
-- back to the outpost. Every check is server-side; the pad only sends a name.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Config.Regions)
local Equipment = require(ReplicatedStorage.Config.Equipment)
local Research = require(ReplicatedStorage.Config.Research)
local Stats = require(ReplicatedStorage.Shared.Stats)
local WorldState = require(script.Parent.Parent.World.WorldState)
local PlayerData = require(script.Parent.PlayerDataService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local TutorialService = require(script.Parent.TutorialService)

local RegionService = {}
local lastTravel = {}
local lastUnlock = {}

local function travel(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local regionId = payload.regionId
	if type(regionId) ~= "string" or #regionId > 24 then
		return { ok = false, error = "Invalid region." }
	end
	local def = Regions.get(regionId)
	if not def then
		return { ok = false, error = "Unknown region." }
	end
	if not def.available then
		return { ok = false, error = def.name .. " is not open yet." }
	end
	if not data.regions[regionId] then
		return { ok = false, error = "Unlock " .. def.name .. " first." }
	end
	if data.region ~= regionId then
		local stats = Stats.compute(data)
		local stamp = os.clock()
		local cooldown = math.max(1.5, stats.travelCooldown or 6)
		local last = lastTravel[player.UserId] or 0
		if stamp - last < cooldown then
			return { ok = false, error = string.format("Pad recharging (%.1fs).", cooldown - (stamp - last)) }
		end
		lastTravel[player.UserId] = stamp
		data.region = regionId
		PlayerData.MarkDirty(player)
		PlayerData.Teleport(player, def.spawn)
		if def.hazard == "heat" then
			PlayerData.Toast(player, "Heat rising. Watch your coolant.", "warn")
		elseif def.id == "frostline" then
			PlayerData.Toast(player, "Cold air. The far cliffs need a Thermal Field Suit.", "info")
		elseif def.id == "desert" then
			PlayerData.Toast(player, "Dust on the wind. Sandstorms cut scan range.", "info")
		end
	else
		PlayerData.Teleport(player, def.spawn)
	end
	PlayerData.PushState(player)
	PlayerData.Toast(player, "Welcome to " .. def.name .. ".", "info")
	return { ok = true }
end

local function unlock(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local regionId = payload.regionId
	local def = Regions.get(regionId)
	if not def or not def.available or not def.unlock then
		return { ok = false, error = "Unknown region." }
	end
	if data.regions[regionId] then
		return { ok = false, error = def.name .. " is already open." }
	end
	local stamp = os.clock()
	local last = lastUnlock[player.UserId] or 0
	if stamp - last < 1.5 then
		return { ok = false, error = "Wait a moment." }
	end
	local unlockDef = def.unlock
	if unlockDef.research and not (data.research.completed[unlockDef.research] == true) then
		local node = Research.get(unlockDef.research)
		return { ok = false, error = "Research " .. (node and node.name or unlockDef.research) .. " first." }
	end
	if unlockDef.equipment and not (data.equipment.owned[unlockDef.equipment] == true) then
		local gear = Equipment.get(unlockDef.equipment)
		return { ok = false, error = "Buy " .. (gear and gear.name or unlockDef.equipment) .. " first." }
	end
	if data.cash < (unlockDef.cash or 0) then
		return { ok = false, error = "Need $" .. tostring(unlockDef.cash) .. " cash." }
	end
	lastUnlock[player.UserId] = stamp
	if (unlockDef.cash or 0) > 0 and not PlayerData.SpendCash(player, unlockDef.cash) then
		return { ok = false, error = "Not enough cash." }
	end
	data.regions[regionId] = true
	data.regionProgress = data.regionProgress or {}
	data.regionProgress[regionId] = data.regionProgress[regionId] or { surveyed = {}, finds = 0 }
	PlayerData.MarkDirty(player)
	PlayerData.PushState(player)
	PlayerData.Toast(player, def.name .. " is open. The transport pad is ready.", "success")
	return { ok = true }
end

local function unlockZone(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local regionDef = Regions.get(data.region)
	local zoneId = payload.zoneId
	if type(zoneId) ~= "string" or not regionDef or not regionDef.zones or not regionDef.zones[zoneId] then
		return { ok = false, error = "Unknown zone." }
	end
	local zone = regionDef.zones[zoneId]
	if data.zoneUnlocks[zoneId] then
		return { ok = false, error = "That zone is already open." }
	end
	if zone.lockedByDefault == false then
		data.zoneUnlocks[zoneId] = true
		PlayerData.PushState(player)
		return { ok = true }
	end
	if not data.tutorial.done then
		return { ok = false, error = "Finish the tutorial steps first." }
	end
	data.zoneUnlocks[zoneId] = true
	ObjectiveService.track(player, { kind = "zone" })
	TutorialService.advance(player, "zone")
	PlayerData.MarkDirty(player)
	PlayerData.PushState(player)
	PlayerData.Toast(player, zone.name .. " is open. New sites are on the scanner.", "success")
	return { ok = true }
end

local function returnToOutpost(player)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	data.region = "meadowlands"
	PlayerData.MarkDirty(player)
	PlayerData.Teleport(player, Regions.spawnWorld(Regions.get("meadowlands")))
	PlayerData.PushState(player)
	return { ok = true }
end

function RegionService.Handle(player, action, payload)
	if action == "Travel" then
		return travel(player, payload)
	elseif action == "UnlockRegion" then
		return unlock(player, payload)
	elseif action == "UnlockZone" then
		return unlockZone(player, payload)
	elseif action == "ReturnToOutpost" then
		return returnToOutpost(player)
	end
	return { ok = false, error = "Unknown region action." }
end

function RegionService.clear(player)
	lastTravel[player.UserId] = nil
	lastUnlock[player.UserId] = nil
end

return RegionService
