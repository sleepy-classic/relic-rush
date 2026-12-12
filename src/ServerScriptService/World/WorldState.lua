--!nocheck
-- WorldState: the server's truth for every discovery site.
-- Built once at server start from a fixed seed so all servers agree.
-- A site is active, claimed by one player for a while, then depletes and
-- respawns on a timer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Config.Regions)
local Balance = require(ReplicatedStorage.Config.Balance)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)

local WorldState = {}
WorldState.sites = {}
WorldState.byId = {}
WorldState.listByRegion = {}

local SITE_PLAN = {
	-- zone, type, x, z  (hand placed so sites sit near landmarks, not in walls)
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

local function makeSite(index, plan)
	local site = {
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
	}
	WorldState.sites[index] = site
	WorldState.byId[site.id] = site
	WorldState.listByRegion.meadowlands = WorldState.listByRegion.meadowlands or {}
	table.insert(WorldState.listByRegion.meadowlands, site)
	return site
end

for index, plan in ipairs(SITE_PLAN) do
	makeSite(index, plan)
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

-- Sites the player can see on the scanner display for their region and zones.
function WorldState.ClientSites(data)
	local out = {}
	local region = data.region or "meadowlands"
	local list = WorldState.listByRegion[region] or {}
	for _, site in ipairs(list) do
		if WorldState.ZoneUnlocked(data, site.zone) then
			table.insert(out, {
				id = site.id,
				type = site.type,
				x = site.position.X,
				z = site.position.Z,
				zone = site.zone,
				active = site.active,
				claimedBy = site.claimedBy,
				claimExpiry = site.claimExpiry,
			})
		end
	end
	return out
end

function WorldState.ZoneUnlocked(data, zoneId)
	local zone = Regions.get(data.region or "meadowlands")
	if not zone or not zone.zones or not zone.zones[zoneId] then
		return false
	end
	local def = zone.zones[zoneId]
	if def.lockedByDefault == false then
		return true
	end
	return (data.zoneUnlocks or {})[zoneId] == true
end

function WorldState.Deplete(site, seconds)
	site.active = false
	site.claimedBy = 0
	site.claimExpiry = 0
	site.respawnAt = os.time() + (seconds or Balance.Sites.respawnSeconds)
end

-- Called by the world builder so the model can be dimmed when a site depletes.
WorldState.onRefresh = nil

return WorldState
