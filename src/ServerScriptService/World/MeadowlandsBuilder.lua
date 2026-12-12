--!nocheck
-- MeadowlandsBuilder: puts the region together. The ground comes from
-- TerrainBuilder, the shared outpost from OutpostSite and the dig sites from
-- SiteBuilder. This file no longer builds a flat slab or floating text.
local Workspace = game:GetService("Workspace")

local WorldState = require(script.Parent.WorldState)
local SiteBuilder = require(script.Parent.SiteBuilder)
local TerrainBuilder = require(script.Parent.TerrainBuilder)
local OutpostSite = require(script.Parent.OutpostSite)

local MeadowlandsBuilder = {}
local talkHandler = nil

local function folder(name)
	local existing = Workspace:FindFirstChild(name)
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = Workspace
	return created
end

function MeadowlandsBuilder.SetTalkHandler(handler)
	talkHandler = handler
end

function MeadowlandsBuilder.Build()
	local regionsFolder = folder("Regions")
	local existing = regionsFolder:FindFirstChild("Meadowlands")
	if existing then
		existing:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "Meadowlands"
	model.Parent = regionsFolder

	local terrain, spots = TerrainBuilder.Build(model, WorldState.sites)
	terrain.Name = "Terrain"
	OutpostSite.Build(model, talkHandler, spots)

	-- Discovery sites sit on the flattened ground beside the path.
	local siteFolder = folder("DiscoverySites")
	for _, site in ipairs(WorldState.sites) do
		site.model = SiteBuilder.Build(site, siteFolder)
	end
	WorldState.onRefresh = function(site)
		SiteBuilder.Refresh(site)
	end

	return model
end

return MeadowlandsBuilder
