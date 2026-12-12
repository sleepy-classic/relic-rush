--!nocheck
-- WorldState: the server's truth for every discovery site and region gate.
-- Meadowlands keeps its hand-placed plan. The five expansion regions use the
-- deterministic planner so every server and the data tests agree.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Config.Regions)
local Balance = require(ReplicatedStorage.Config.Balance)
local Equipment = require(ReplicatedStorage.Config.Equipment)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)
local RegionPlanner = require(ReplicatedStorage.Shared.RegionPlanner)

local WorldState = {}
WorldState.sites = {}
WorldState.byId = {}
WorldState.listByRegion = {}
WorldState.shortcutParts = {}
WorldState.shortcuts = {}
WorldState.onShortcut = nil

local SITE_PLAN = {
	{ "fields", "surface", -60, -70 },
	{ "fields", "buried", -140, -95 },
	{ "fields", "structure", -196, -186 },
	{ "fields", "fossil", -70, -205 },
	{ "fields", "crystal", -228, -66 },
	{ "fields", "cache", 18, -150 },
	{ "fields", "buried", -112, -252 },
	{ "fields", "surface", -18, -262 },
	{ "fields", "anomaly", -250, -150 },
	{ "fields", "structure", -190, -292 },
	{ "fields", "crystal", -40, -330 },
	{ "fields", "fossil", 92, -258 },
	{ "creek", "buried", 108, 96 },
	{ "creek", "structure", 196, 132 },
	{ "creek", "crystal", 262, 214 },
	{ "creek", "cache", 128, 232 },
	{ "creek", "fossil", 60, 176 },
	{ "creek", "surface", 232, 66 },
	{ "creek", "anomaly", 300, 128 },
	{ "creek", "structure", 88, 300 },
	{ "creek", "buried", 180, 318 },
	{ "creek", "crystal", 300, 302 },
	{ "creek", "cache", 358, 208 },
	{ "creek", "fossil", 30, 96 },
}

local function register(site)
	local index = #WorldState.sites + 1
	WorldState.sites[index] = site
	WorldState.byId[site.id] = site
	WorldState.listByRegion[site.region] = WorldState.listByRegion[site.region] or {}
	table.insert(WorldState.listByRegion[site.region], site)
end

for index, plan in ipairs(SITE_PLAN) do
	register({
		id = string.format("site_%02d", index),
		region = "meadowlands",
		zone = plan[1],
		type = plan[2],
		position = Vector3.new(plan[3], 0, plan[4]),
		active = true,
		claimedBy = 0,
		claimExpiry = 0,
		respawnAt = 0,
		model = nil,
	})
end

for _, regionId in ipairs(Regions.order) do
	local def = Regions.get(regionId)
	if def and def.available and def.gate then
		for _, planned in ipairs(RegionPlanner.plan(def)) do
			register({
				id = planned.id,
				region = regionId,
				zone = planned.zone,
				type = planned.type,
				position = Regions.world(def, planned.x, planned.z, 0),
				active = true,
				claimedBy = 0,
				claimExpiry = 0,
				respawnAt = 0,
				deep = planned.deep,
				requires = planned.requires,
				planX = planned.x,
				planZ = planned.z,
				model = nil,
			})
		end
	end
end

function WorldState.get(siteId)
	return WorldState.byId[siteId]
end

function WorldState.refresh(now)
	for _, site in ipairs(WorldState.sites) do
		if not site.active and site.respawnAt > 0 and now >= site.respawnAt then
			site.active = true
			site.respawnAt = 0
			site.claimedBy = 0
			site.claimExpiry = 0
			if WorldState.onRefresh then
				WorldState.onRefresh(site)
			end
		end
		if site.claimedBy ~= 0 and site.claimExpiry > 0 and now >= site.claimExpiry then
			site.claimedBy = 0
			site.claimExpiry = 0
		end
	end
end

-- True when the player owns the equipment a deep site asks for.
function WorldState.canUseSite(stats, site)
	if not site.requires then
		return true
	end
	local def = Equipment.get(site.requires)
	if not def then
		return false
	end
	for flag in pairs(def.flags or {}) do
		if stats and stats.flags and stats.flags[flag] then
			return true
		end
	end
	return false
end

function WorldState.siteRequirementName(site)
	if not site.requires then
		return nil
	end
	local def = Equipment.get(site.requires)
	return def and def.name or site.requires
end

function WorldState.ZoneUnlocked(data, zoneId)
	local region = Regions.get(data.region or "meadowlands")
	if not region then
		return false
	end
	if not region.zones then
		return true
	end
	if not region.zones[zoneId] then
		return false
	end
	local def = region.zones[zoneId]
	if def.lockedByDefault == false then
		return true
	end
	return (data.zoneUnlocks or {})[zoneId] == true
end

-- Sites the player can see on the scanner display for their region and zones.
-- Deep sites stay listed but marked locked until the gear is owned.
function WorldState.ClientSites(data, stats)
	local out = {}
	local region = data.region or "meadowlands"
	local list = WorldState.listByRegion[region] or {}
	for _, site in ipairs(list) do
		if WorldState.ZoneUnlocked(data, site.zone) then
			local unlocked = WorldState.canUseSite(stats, site)
			table.insert(out, {
				id = site.id,
				type = site.type,
				x = site.position.X,
				z = site.position.Z,
				zone = site.zone,
				active = site.active,
				claimedBy = site.claimedBy,
				claimExpiry = site.claimExpiry,
				deep = site.deep == true,
				locked = not unlocked,
				requires = site.requires,
				requiresName = WorldState.siteRequirementName(site),
			})
		end
	end
	return out
end

function WorldState.countSites(regionId)
	return #(WorldState.listByRegion[regionId] or {})
end

function WorldState.Deplete(site, seconds)
	site.active = false
	site.claimedBy = 0
	site.claimExpiry = 0
	site.respawnAt = os.time() + (seconds or Balance.Sites.respawnSeconds)
end

function WorldState.OpenShortcut(regionId)
	WorldState.shortcuts[regionId] = true
	if WorldState.onShortcut then
		WorldState.onShortcut(regionId)
	end
end

WorldState.onRefresh = nil

return WorldState
