--!nocheck
-- MeadowlandsBuilder: builds the starter region from parts only.
-- No uploaded meshes, no images, no terrain: chunky blocks and clear
-- silhouettes. Roughly 300 parts, all anchored.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldState = require(script.Parent.WorldState)
local SiteBuilder = require(script.Parent.SiteBuilder)

local MeadowlandsBuilder = {}
local random = Random.new(3187)
local talkHandler = nil

local GRASS = Color3.fromRGB(96, 132, 78)
local GRASS_DARK = Color3.fromRGB(76, 110, 66)
local STONE = Color3.fromRGB(126, 128, 132)
local STONE_DARK = Color3.fromRGB(92, 96, 102)
local SAND = Color3.fromRGB(196, 178, 138)
local WOOD = Color3.fromRGB(112, 82, 54)
local AMBER = Color3.fromRGB(242, 166, 59)
local TEAL = Color3.fromRGB(63, 208, 201)
local SLATE = Color3.fromRGB(46, 53, 62)

local function part(parent, name, size, cframe, color, material)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = material or Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = true
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = parent
	return instance
end

local function noCollide(instance)
	instance.CanCollide = false
	return instance
end

local function billboard(instance, text, color, sizeY, offset)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(240, sizeY or 40)
	gui.StudsOffset = offset or Vector3.new(0, 6, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 220
	gui.Parent = instance
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Arcade
	label.TextSize = 16
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.5
	label.Text = text
	label.Parent = gui
	return label
end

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

local function hill(parent, x, z, radius)
	local height = 8 + random:NextNumber() * 16
	local size = Vector3.new(radius * 2, height, radius * 2)
	local rock = part(parent, "Hill", size, CFrame.new(x, height / 2 - 1, z) * CFrame.Angles(0, math.rad(random:NextInteger(0, 90)), 0), GRASS_DARK, Enum.Material.Ground)
	rock.CanCollide = true
	rock.Shape = Enum.PartType.Ball
	return rock
end

local function tree(parent, x, z)
	local trunk = part(parent, "Trunk", Vector3.new(2, 12, 2), CFrame.new(x, 6, z) * CFrame.Angles(0, math.rad(random:NextInteger(0, 45)), 0), WOOD, Enum.Material.Wood)
	noCollide(part(parent, "Canopy", Vector3.new(11, 7, 11), CFrame.new(x, 13, z) * CFrame.Angles(0, math.rad(random:NextInteger(0, 45)), 0), GRASS, Enum.Material.Grass))
	noCollide(part(parent, "CanopyTop", Vector3.new(7, 5, 7), CFrame.new(x, 17, z), Color3.fromRGB(112, 148, 88), Enum.Material.Grass))
	trunk.CanCollide = true
end

local function ruin(parent, x, z, rotation)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotation), 0)
	part(parent, "RuinFloor", Vector3.new(24, 1, 24), base * CFrame.new(0, 0.5, 0), STONE_DARK, Enum.Material.Slate)
	for index = 1, 4 do
		local angle = (index - 1) * 90
		local offset = Vector3.new(math.cos(math.rad(angle)) * 9, 0, math.sin(math.rad(angle)) * 9)
		local height = 7 + random:NextNumber() * 8
		local pillar = part(parent, "Pillar", Vector3.new(2.4, height, 2.4), base * CFrame.new(offset.X, height / 2 + 1, offset.Z), STONE, Enum.Material.Concrete)
		pillar.CanCollide = true
	end
	local lintel = part(parent, "Lintel", Vector3.new(17, 1.4, 2.2), base * CFrame.new(-4, 9.2, -9), STONE, Enum.Material.Concrete)
	lintel.CanCollide = false
	local plaque = part(parent, "Plaque", Vector3.new(4, 2.2, 0.4), base * CFrame.new(0, 3, 12.6), AMBER, Enum.Material.Neon)
	plaque.CanCollide = false
	billboard(plaque, "FIELD RUIN " .. tostring(rotation), AMBER, 34, Vector3.new(0, 3, 0))
end

local function buildOutpost(parent)
	local base = CFrame.new(0, 0, 0)
	part(parent, "OutpostFloor", Vector3.new(64, 1, 64), base * CFrame.new(0, 0.5, 0), SLATE, Enum.Material.Slate)
	for cornerX = -1, 1, 2 do
		for cornerZ = -1, 1, 2 do
			part(parent, "OutpostTrim", Vector3.new(30, 0.3, 0.6), base * CFrame.new(cornerX * 16, 1.1, cornerZ * 30.5), AMBER, Enum.Material.Metal)
		end
	end

	-- Tent
	local tent = Instance.new("Model")
	tent.Name = "Tent"
	tent.Parent = parent
	part(tent, "TentBody", Vector3.new(16, 7, 14), base * CFrame.new(-20, 4.2, -18), Color3.fromRGB(120, 104, 78), Enum.Material.Fabric)
	noCollide(part(tent, "TentRoof", Vector3.new(18, 1, 16), base * CFrame.new(-20, 8, -18) * CFrame.Angles(0, 0, math.rad(5)), Color3.fromRGB(142, 122, 90), Enum.Material.Fabric))
	noCollide(part(tent, "TentDoor", Vector3.new(6, 5, 0.4), base * CFrame.new(-20, 3, -11), Color3.fromRGB(54, 48, 38), Enum.Material.Fabric))

	-- Workbench
	local benchModel = Instance.new("Model")
	benchModel.Name = "Workbench"
	benchModel.Parent = parent
	part(benchModel, "BenchTop", Vector3.new(12, 0.8, 5), base * CFrame.new(16, 3.4, -16), WOOD, Enum.Material.Wood)
	part(benchModel, "BenchLegA", Vector3.new(0.8, 3, 0.8), base * CFrame.new(11, 1.9, -16), SLATE, Enum.Material.Metal)
	part(benchModel, "BenchLegB", Vector3.new(0.8, 3, 0.8), base * CFrame.new(21, 1.9, -16), SLATE, Enum.Material.Metal)
	noCollide(part(benchModel, "Tool", Vector3.new(2.4, 0.5, 0.6), base * CFrame.new(16, 4, -16) * CFrame.Angles(0, math.rad(24), 0), AMBER, Enum.Material.Metal))

	-- Crates and display shelf
	for index = 1, 3 do
		part(parent, "Crate" .. index, Vector3.new(4, 4, 4), base * CFrame.new(-24 + index * 4, 2.6 + (index - 1) * 0.4, 20), Color3.fromRGB(126, 96, 62), Enum.Material.Wood)
	end
	part(parent, "Shelf", Vector3.new(12, 0.5, 3), base * CFrame.new(20, 4.5, 18), STONE_DARK, Enum.Material.Metal)
	noCollide(part(parent, "ShelfRelic", Vector3.new(1.8, 1.8, 1.8), base * CFrame.new(18, 5.6, 18) * CFrame.Angles(math.rad(20), math.rad(30), 0), TEAL, Enum.Material.Neon))

	-- Beacon and sign
	local pole = part(parent, "BeaconPole", Vector3.new(0.8, 22, 0.8), base * CFrame.new(0, 11, -26), SLATE, Enum.Material.Metal)
	pole.CanCollide = false
	local lamp = part(parent, "BeaconLamp", Vector3.new(3, 3, 3), base * CFrame.new(0, 22, -26) * CFrame.Angles(math.rad(45), 0, math.rad(45)), AMBER, Enum.Material.Neon)
	lamp.CanCollide = false
	local sign = part(parent, "Sign", Vector3.new(18, 7, 0.8), base * CFrame.new(0, 6, 30), Color3.fromRGB(28, 34, 41), Enum.Material.Metal)
	sign.CanCollide = false
	billboard(sign, "RELIC RUSH\nFIELD OUTPOST", AMBER, 64, Vector3.new(0, 1, 0))

	-- NPC: Ranger Arden
	local npcFolder = folder("NPCs")
	local npc = Instance.new("Model")
	npc.Name = "RangerArden"
	npc.Parent = npcFolder
	local torso = part(npc, "Torso", Vector3.new(3.6, 4.2, 2.2), base * CFrame.new(6, 3.2, -10), Color3.fromRGB(52, 78, 74), Enum.Material.Fabric)
	local head = part(npc, "Head", Vector3.new(2.2, 2.2, 2.2), base * CFrame.new(6, 6.5, -10), Color3.fromRGB(214, 176, 142), Enum.Material.SmoothPlastic)
	noCollide(part(npc, "Hat", Vector3.new(3.2, 0.5, 3.2), base * CFrame.new(6, 7.7, -10), AMBER, Enum.Material.Fabric))
	part(npc, "LegA", Vector3.new(1.2, 3, 1.2), base * CFrame.new(5, 1.2, -10), Color3.fromRGB(42, 48, 54), Enum.Material.Fabric)
	part(npc, "LegB", Vector3.new(1.2, 3, 1.2), base * CFrame.new(7, 1.2, -10), Color3.fromRGB(42, 48, 54), Enum.Material.Fabric)
	npc.PrimaryPart = torso
	billboard(head, "RANGER ARDEN", TEAL, 34, Vector3.new(0, 2.4, 0))

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Talk"
	prompt.ObjectText = "Ranger Arden"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso
	prompt.Triggered:Connect(function(player)
		if talkHandler then
			talkHandler(player, { command = "talk" })
		end
	end)

	-- Zone gates: signs that name the two dig zones.
	local fieldsSign = part(parent, "FieldsSign", Vector3.new(1, 6, 10), base * CFrame.new(-52, 4, -60), STONE_DARK, Enum.Material.Metal)
	noCollide(fieldsSign)
	billboard(fieldsSign, "SURVEY FIELDS", TEAL, 32, Vector3.new(0, 2, 0))
	local creekSign = part(parent, "CreekSign", Vector3.new(1, 6, 10), base * CFrame.new(66, 4, 70), STONE_DARK, Enum.Material.Metal)
	noCollide(creekSign)
	billboard(creekSign, "CREEK DIG", AMBER, 32, Vector3.new(0, 2, 0))
end

local function buildCreek(parent)
	local water = part(parent, "CreekWater", Vector3.new(150, 1.2, 120), CFrame.new(214, 0.2, 224), Color3.fromRGB(52, 108, 130), Enum.Material.Water)
	water.CanCollide = false
	water.Transparency = 0.25
	local bank = part(parent, "CreekBank", Vector3.new(210, 1, 170), CFrame.new(200, 0.5, 220), Color3.fromRGB(120, 132, 96), Enum.Material.Ground)
	bank.CanCollide = true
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

	-- Ground and edge hills
	local ground = part(model, "Ground", Vector3.new(820, 4, 820), CFrame.new(0, -2, 0), GRASS, Enum.Material.Grass)
	ground.CanCollide = true

	local hillSpots = {
		{ -330, -280 }, { -300, 40 }, { -260, 300 }, { 20, -340 }, { 330, -200 },
		{ 330, 20 }, { 300, 320 }, { -40, 330 }, { -180, -330 }, { 140, -320 },
	}
	for _, spot in ipairs(hillSpots) do
		hill(model, spot[1], spot[2], 34 + random:NextNumber() * 18)
	end

	-- Paved path from the outpost to the creek
	for step = 1, 12 do
		local t = step / 12
		local x = 26 + t * 120
		local z = 30 + t * 126
		local tile = part(model, "Path", Vector3.new(9, 0.4, 9), CFrame.new(x, 0.3, z) * CFrame.Angles(0, math.rad(t * 30), 0), SAND, Enum.Material.Sand)
		tile.CanCollide = false
	end

	-- Ruins and trees
	ruin(model, -186, -182, 12)
	ruin(model, 196, 132, 48)
	ruin(model, 262, 300, 76)
	ruin(model, -110, -252, 28)
	for index = 1, 26 do
		local angle = random:NextNumber() * math.pi * 2
		local radius = 110 + random:NextNumber() * 270
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		if math.abs(x) > 40 or math.abs(z) > 40 then
			tree(model, x, z)
		end
	end

	buildCreek(model)
	buildOutpost(model)

	-- Border posts make the region readable from a distance.
	for post = 0, 7 do
		local angle = math.rad(post * 45)
		local x = math.cos(angle) * 395
		local z = math.sin(angle) * 395
		local pole = part(model, "BorderPost", Vector3.new(1.4, 26, 1.4), CFrame.new(x, 13, z), SLATE, Enum.Material.Metal)
		pole.CanCollide = false
		local lamp = part(model, "BorderLamp", Vector3.new(2.4, 2.4, 2.4), CFrame.new(x, 26, z) * CFrame.Angles(math.rad(45), 0, math.rad(45)), AMBER, Enum.Material.Neon)
		lamp.CanCollide = false
	end

	-- Discovery sites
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
