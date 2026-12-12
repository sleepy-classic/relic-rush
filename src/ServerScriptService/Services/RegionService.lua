--!nocheck
-- RegionService: travel, zone unlocks and returning to the outpost.
-- Only regions with available = true can be entered. The others are real data
-- waiting for the world expansion milestone; travel returns a clear message.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Config.Regions)
local PlayerData = require(script.Parent.PlayerDataService)
local TutorialService = require(script.Parent.TutorialService)

local RegionService = {}

local function travel(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local regionId = payload.regionId
	if type(regionId) ~= "string" then
		return { ok = false, error = "Invalid region." }
	end
	local def = Regions.get(regionId)
	if not def then
		return { ok = false, error = "Unknown region." }
	end
	if not def.available then
		return { ok = false, error = string.format("%s is not built yet. %s.", def.name, def.note or "Coming later") }
	end
	if not data.regions[regionId] then
		return { ok = false, error = "Region locked." }
	end
	data.region = regionId
	PlayerData.MarkDirty(player)
	PlayerData.Teleport(player, def.spawn)
	PlayerData.PushState(player)
	PlayerData.Toast(player, "Welcome to " .. def.name .. ".", "info")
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
	if data.tutorial.step < 7 then
		return { ok = false, error = "Finish the tutorial steps first." }
	end
	data.zoneUnlocks[zoneId] = true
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
	local def = Regions.get(data.region)
	if not def then
		return { ok = false, error = "Unknown region." }
	end
	PlayerData.Teleport(player, def.spawn)
	return { ok = true }
end

function RegionService.Handle(player, action, payload)
	if action == "Travel" then
		return travel(player, payload)
	elseif action == "UnlockZone" then
		return unlockZone(player, payload)
	elseif action == "ReturnToOutpost" then
		return returnToOutpost(player)
	end
	return { ok = false, error = "Unknown region action." }
end

return RegionService
