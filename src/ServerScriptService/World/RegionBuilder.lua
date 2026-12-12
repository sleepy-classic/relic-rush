--!nocheck
-- RegionBuilder: builds a region from its config entry. The art pass lives in
-- RegionArt and LandmarkKit; this file keeps the gameplay wiring: the travel
-- prompt, the maze shortcut record, hazards and the discovery sites.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Regions = require(ReplicatedStorage.Config.Regions)
local WorldState = require(script.Parent.WorldState)
local SiteBuilder = require(script.Parent.SiteBuilder)
local RegionArt = require(script.Parent.RegionArt)
local BuildKit = require(script.Parent.BuildKit)

local RegionBuilder = {}
local returnHandler = nil

local function folder(name, parent)
	local existing = parent and parent:FindFirstChild(name) or Workspace:FindFirstChild(name)
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = parent or Workspace
	return created
end

local function localSites(regionId, def)
	local center = def.center or Vector3.new(0, 0, 0)
	local out = {}
	for _, site in ipairs(WorldState.listByRegion[regionId] or {}) do
		if site.planX and site.planZ then
			table.insert(out, { x = site.planX, z = site.planZ, id = site.id, type = site.type })
		else
			table.insert(out, { x = site.position.X - center.X, z = site.position.Z - center.Z, id = site.id, type = site.type })
		end
	end
	return out
end

function RegionBuilder.SetReturnHandler(handler)
	returnHandler = handler
end

-- A hanging lamp over the travel beam: the prompt is the only interactive
-- thing here, so it sits on a part the player can see.
local function attachPrompt(beam, def)
	if not beam then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Travel"
	prompt.ObjectText = "Return to Outpost"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = beam
	prompt.Triggered:Connect(function(player)
		if returnHandler then
			returnHandler(player, def.id)
		end
	end)
end

local function buildHazard(model, def, palette)
	if def.id == "voltic" then
		for _, circle in ipairs(def.blocked or {}) do
			local pool = BuildKit.part(model, "HeatPool", Vector3.new(circle.radius * 2, 0.6, circle.radius * 2), CFrame.new(def.center.X + circle.x, 0.3, def.center.Z + circle.z), "NeonAmber", {
				canCollide = false,
			})
			pool.Color = palette.glow
			pool.Transparency = 0.2
			local post = BuildKit.part(model, "HeatSignPost", Vector3.new(0.5, 7, 0.5), CFrame.new(def.center.X + circle.x + 3, 3.5, def.center.Z + circle.z), "MetalDark", {})
			local board = BuildKit.part(model, "HeatSign", Vector3.new(5.6, 2.2, 0.4), CFrame.new(def.center.X + circle.x + 3, 7.4, def.center.Z + circle.z) * CFrame.Angles(0, math.rad(-90), 0), "WoodPlanks", {})
			BuildKit.signFace(board, Enum.NormalId.Front, "HEAT · COOLANT DRAIN", { color = palette.glow })
			post.Name = "HeatSignPost"
		end
	elseif def.lowGravity then
		local zone = def.lowGravity
		local disc = BuildKit.part(model, "LowGravityPad", Vector3.new(zone.radius * 2, 0.4, zone.radius * 2), CFrame.new(def.center.X + zone.x, 0.4, def.center.Z + zone.z), "Crystal", {
			canCollide = false,
		})
		disc.Transparency = 0.55
		local post = BuildKit.part(model, "GravitySignPost", Vector3.new(0.5, 7, 0.5), CFrame.new(def.center.X + zone.x + 8, 3.5, def.center.Z + zone.z), "MetalDark", {})
		local board = BuildKit.part(model, "GravitySign", Vector3.new(6.4, 2.4, 0.4), CFrame.new(def.center.X + zone.x + 8, 7.6, def.center.Z + zone.z) * CFrame.Angles(0, math.rad(-90), 0), "WoodPlanks", {})
		BuildKit.signFace(board, Enum.NormalId.Front, "LOW GRAVITY ZONE", { color = palette.glow })
		post.Name = "GravitySignPost"
	end
end

function RegionBuilder.Build(regionId)
	local def = Regions.get(regionId)
	if not def or not def.available or not def.gate then
		return nil
	end
	local regionsFolder = folder("Regions", Workspace)
	local existing = regionsFolder:FindFirstChild(def.name)
	if existing then
		existing:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = def.name
	model.Parent = regionsFolder

	local art = RegionArt.Build(model, def, localSites(regionId, def)) or {}
	attachPrompt(art.gate, def)
	if def.shortcut and art.shortcutGate then
		WorldState.shortcutParts[regionId] = { part = art.shortcutGate, open = false }
	end
	buildHazard(model, def, def.palette)

	-- Discovery sites for this region. Each type has its own diggable prop.
	local siteFolder = folder("DiscoverySites", Workspace)
	for _, site in ipairs(WorldState.listByRegion[regionId] or {}) do
		site.model = SiteBuilder.Build(site, siteFolder)
	end

	if def.shortcut and WorldState.shortcuts[regionId] then
		RegionBuilder.OpenShortcut(regionId)
	end
	return model
end

function RegionBuilder.OpenShortcut(regionId)
	WorldState.shortcuts[regionId] = true
	local record = WorldState.shortcutParts[regionId]
	if not record or not record.part or not record.part.Parent then
		return
	end
	record.open = true
	record.part.CanCollide = false
	record.part.Transparency = 0.85
	local face = record.part:FindFirstChild("SignFace")
	local label = face and face:FindFirstChild("Text")
	if label then
		label.Text = "VINE GATE · OPEN"
	end
end

function RegionBuilder.BuildAll()
	for _, regionId in ipairs(Regions.order) do
		if regionId ~= "meadowlands" then
			RegionBuilder.Build(regionId)
		end
	end
end

return RegionBuilder
