--!nocheck
-- RegionBuilder: builds any region from its config entry using parts only.
-- Each region gets a ground plate, border posts, a spawn pad, a return gate,
-- its own landmark set and scattered props. Nothing is uploaded or meshed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Regions = require(ReplicatedStorage.Config.Regions)
local WorldState = require(script.Parent.WorldState)
local SiteBuilder = require(script.Parent.SiteBuilder)

local RegionBuilder = {}
local returnHandler = nil

local function part(parent, name, size, cframe, color, material, collide)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = material or Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = collide ~= false
	instance.CanQuery = collide ~= false
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = parent
	return instance
end

local function billboard(host, text, color, distance)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 44)
	gui.StudsOffset = Vector3.new(0, 6, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = distance or 260
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Arcade
	label.TextSize = 15
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.45
	label.Text = text
	label.Parent = gui
	return label
end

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

local function makeRandom(seed)
	local state = (seed % 2147483647)
	if state <= 0 then
		state = state + 2147483646
	end
	return Random.new(state)
end

-- Landmarks ----------------------------------------------------------------
local landmarks = {}

landmarks.dune = function(model, palette, landmark, base)
	local width = landmark.scale * 0.9
	for index = 1, 3 do
		local size = Vector3.new(width - index * 8, 12 + index * 5, width * 0.7 - index * 6)
		local mound = part(model, "Dune", size, base * CFrame.new(index * 6 - 8, size.Y * 0.25, index * 4 - 4), palette.base, Enum.Material.Sand, false)
		mound.Shape = Enum.PartType.Ball
	end
	part(model, "DuneCrest", Vector3.new(width * 0.5, 2, 6), base * CFrame.new(0, 2.5, 0), palette.accent, Enum.Material.Sandstone, false)
end

landmarks.ruin = function(model, palette, landmark, base)
	local width = landmark.scale
	part(model, "RuinFloor", Vector3.new(width, 1, width), base * CFrame.new(0, 0.6, 0), palette.dark, Enum.Material.Slate)
	for index = 1, 6 do
		local angle = math.rad(index * 60)
		local x = math.cos(angle) * width * 0.36
		local z = math.sin(angle) * width * 0.36
		local height = 6 + (index % 3) * 3
		part(model, "Pillar", Vector3.new(2.2, height, 2.2), base * CFrame.new(x, height / 2 + 1, z), palette.accent, Enum.Material.Concrete)
	end
	part(model, "Lintel", Vector3.new(width * 0.7, 1.4, 2.4), base * CFrame.new(0, 10, 0), palette.dark, Enum.Material.Concrete, false)
	part(model, "Altar", Vector3.new(4, 2, 4), base * CFrame.new(0, 2, 0), palette.glow, Enum.Material.Neon, false)
end

landmarks.wall = function(model, palette, landmark, base)
	local width = landmark.scale * 1.6
	for index = -1, 1 do
		local height = 10 + (index + 1) * 3
		part(model, "CanyonWall", Vector3.new(width / 3, height, 6), base * CFrame.new(index * (width / 3 + 2), height / 2, 0), palette.dark, Enum.Material.Sandstone)
	end
	part(model, "CanyonFloor", Vector3.new(width + 8, 0.6, 12), base * CFrame.new(0, 0.4, 0), palette.base, Enum.Material.Sand, false)
end

landmarks.tower = function(model, palette, landmark, base)
	local height = 20 + landmark.scale
	part(model, "TowerBase", Vector3.new(8, 2, 8), base * CFrame.new(0, 1, 0), palette.dark, Enum.Material.Metal)
	part(model, "TowerLeg", Vector3.new(1.6, height, 1.6), base * CFrame.new(0, height / 2, 0), palette.accent, Enum.Material.Metal)
	part(model, "TowerArm", Vector3.new(10, 1, 1), base * CFrame.new(0, height * 0.8, 0), palette.dark, Enum.Material.Metal, false)
	part(model, "TowerLamp", Vector3.new(2.4, 2.4, 2.4), base * CFrame.new(0, height + 1, 0), palette.glow, Enum.Material.Neon, false)
end

landmarks.field = function(model, palette, landmark, base)
	local random = makeRandom(landmark.x * 31 + landmark.z * 17 + 7)
	for index = 1, 6 do
		local angle = random:NextNumber() * math.pi * 2
		local radius = random:NextNumber() * landmark.scale
		local height = 3 + random:NextNumber() * 6
		local spike = part(model, "FieldShard", Vector3.new(1.2, height, 1.2), base * CFrame.new(math.cos(angle) * radius, height / 2, math.sin(angle) * radius) * CFrame.Angles(0, angle, math.rad(8)), palette.glow, Enum.Material.Neon, false)
		spike.CanCollide = false
	end
	part(model, "FieldRing", Vector3.new(landmark.scale * 2, 0.3, landmark.scale * 2), base * CFrame.new(0, 0.3, 0), palette.dark, Enum.Material.Slate, false)
end

landmarks.spire = function(model, palette, landmark, base)
	for index = 1, 5 do
		local angle = math.rad(index * 72)
		local radius = 10 + (index % 3) * 8
		local height = 14 + (index % 4) * 7
		part(model, "IceSpire", Vector3.new(4 - index * 0.3, height, 4 - index * 0.3), base * CFrame.new(math.cos(angle) * radius, height / 2, math.sin(angle) * radius) * CFrame.Angles(0, angle, math.rad(6)), palette.base, Enum.Material.Ice)
		part(model, "SpireTip", Vector3.new(1, 3, 1), base * CFrame.new(math.cos(angle) * radius, height + 1, math.sin(angle) * radius), palette.glow, Enum.Material.Neon, false)
	end
end

landmarks.hut = function(model, palette, landmark, base)
	local size = landmark.scale
	part(model, "HutFloor", Vector3.new(size, 1, size), base * CFrame.new(0, 0.6, 0), palette.dark, Enum.Material.WoodPlanks)
	part(model, "HutWallA", Vector3.new(size, 7, 1), base * CFrame.new(0, 4, size / 2), palette.accent, Enum.Material.WoodPlanks)
	part(model, "HutWallB", Vector3.new(size, 7, 1), base * CFrame.new(0, 4, -size / 2), palette.accent, Enum.Material.WoodPlanks)
	part(model, "HutWallC", Vector3.new(1, 7, size), base * CFrame.new(size / 2, 4, 0), palette.accent, Enum.Material.WoodPlanks)
	part(model, "HutWallD", Vector3.new(1, 7, size * 0.4), base * CFrame.new(-size / 2, 4, size * 0.3), palette.accent, Enum.Material.WoodPlanks)
	part(model, "HutRoof", Vector3.new(size + 2, 1, size + 2), base * CFrame.new(0, 8, 0), palette.dark, Enum.Material.Metal)
	part(model, "HutLamp", Vector3.new(1.4, 1.4, 1.4), base * CFrame.new(0, 6.5, size / 2 + 0.8), palette.glow, Enum.Material.Neon, false)
end

landmarks.cave = function(model, palette, landmark, base)
	local size = landmark.scale
	part(model, "CaveMouth", Vector3.new(size, size * 0.8, 3), base * CFrame.new(0, size * 0.4, size * 0.5), palette.dark, Enum.Material.Rock, false)
	part(model, "CavePillarA", Vector3.new(4, size, 4), base * CFrame.new(-size * 0.5, size * 0.5, size * 0.5), palette.base, Enum.Material.Rock)
	part(model, "CavePillarB", Vector3.new(4, size, 4), base * CFrame.new(size * 0.5, size * 0.5, size * 0.5), palette.base, Enum.Material.Rock)
	part(model, "CaveTop", Vector3.new(size + 6, 3, 5), base * CFrame.new(0, size, size * 0.5), palette.dark, Enum.Material.Rock)
	part(model, "CaveGlow", Vector3.new(3, 3, 3), base * CFrame.new(0, 2, size * 0.2), palette.glow, Enum.Material.Neon, false)
end

landmarks.shrine = function(model, palette, landmark, base)
	local size = landmark.scale
	part(model, "ShrineBase", Vector3.new(size, 1.4, size), base * CFrame.new(0, 0.8, 0), palette.dark, Enum.Material.Slate)
	for index = 1, 4 do
		local x = (index % 2 == 0) and size * 0.34 or -size * 0.34
		local z = (index < 3) and size * 0.34 or -size * 0.34
		part(model, "ShrinePost", Vector3.new(1.6, size * 0.7, 1.6), base * CFrame.new(x, size * 0.35 + 1, z), palette.accent, Enum.Material.Concrete)
	end
	part(model, "ShrineRoof", Vector3.new(size * 0.9, 1, size * 0.9), base * CFrame.new(0, size * 0.7 + 1, 0), palette.dark, Enum.Material.Slate, false)
	part(model, "ShrineLight", Vector3.new(2, 2, 2), base * CFrame.new(0, size * 0.4, 0), palette.glow, Enum.Material.Neon, false)
end

landmarks.temple = function(model, palette, landmark, base)
	local size = landmark.scale
	for step = 1, 3 do
		local width = size + step * 8
		part(model, "TempleStep", Vector3.new(width, 2, width), base * CFrame.new(0, step * 1, 0), palette.dark, Enum.Material.Slate)
	end
	for index = 1, 4 do
		local x = (index % 2 == 0) and size * 0.4 or -size * 0.4
		local z = (index < 3) and size * 0.4 or -size * 0.4
		part(model, "TemplePillar", Vector3.new(3, 16, 3), base * CFrame.new(x, 10, z), palette.accent, Enum.Material.Concrete)
	end
	part(model, "TempleLintel", Vector3.new(size * 1.1, 2, 3), base * CFrame.new(0, 19, -size * 0.4), palette.dark, Enum.Material.Concrete, false)
	part(model, "TempleDoor", Vector3.new(6, 10, 1), base * CFrame.new(0, 7, -size * 0.4), palette.dark, Enum.Material.Slate, false)
	part(model, "TempleGlow", Vector3.new(3, 1, 3), base * CFrame.new(0, 6, -size * 0.4 - 0.8), palette.glow, Enum.Material.Neon, false)
end

landmarks.arch = function(model, palette, landmark, base)
	local size = landmark.scale
	part(model, "ArchLegA", Vector3.new(3, size, 3), base * CFrame.new(-size * 0.5, size / 2, 0), palette.accent, Enum.Material.Concrete)
	part(model, "ArchLegB", Vector3.new(3, size, 3), base * CFrame.new(size * 0.5, size / 2, 0), palette.accent, Enum.Material.Concrete)
	part(model, "ArchBeam", Vector3.new(size + 6, 3, 4), base * CFrame.new(0, size, 0), palette.dark, Enum.Material.Concrete, false)
	part(model, "ArchVine", Vector3.new(1, size * 0.7, 1), base * CFrame.new(-size * 0.3, size * 0.5, 1.4), palette.glow, Enum.Material.Grass, false)
end

landmarks.columns = function(model, palette, landmark, base)
	for index = 1, 6 do
		local angle = math.rad(index * 60)
		local height = 8 + (index % 4) * 6
		local column = part(model, "BasaltColumn", Vector3.new(4, height, 4), base * CFrame.new(math.cos(angle) * 14, height / 2, math.sin(angle) * 14), palette.dark, Enum.Material.Basalt)
		column.CanCollide = true
		part(model, "ColumnCap", Vector3.new(4.6, 0.6, 4.6), base * CFrame.new(math.cos(angle) * 14, height + 0.3, math.sin(angle) * 14), palette.accent, Enum.Material.Basalt, false)
	end
	part(model, "ColumnVent", Vector3.new(6, 1, 6), base * CFrame.new(0, 0.6, 0), palette.glow, Enum.Material.Neon, false)
end

landmarks.vent = function(model, palette, landmark, base)
	local size = landmark.scale
	part(model, "VentCone", Vector3.new(size * 0.8, size * 0.8, size * 0.8), base * CFrame.new(0, size * 0.2, 0), palette.dark, Enum.Material.Rock)
	part(model, "VentMouth", Vector3.new(size * 0.3, 2, size * 0.3), base * CFrame.new(0, size * 0.5, 0), palette.glow, Enum.Material.Neon, false)
	for index = 1, 4 do
		local height = size * 0.5 + index * 4
		local puff = part(model, "VentSmoke", Vector3.new(6 - index * 0.6, 3, 6 - index * 0.6), base * CFrame.new(index * 2, height, 0), palette.base, Enum.Material.Glass, false)
		puff.Transparency = 0.45 + index * 0.08
	end
end

landmarks.crater = function(model, palette, landmark, base)
	local radius = landmark.scale
	for index = 1, 12 do
		local angle = math.rad(index * 30)
		part(model, "CraterRim", Vector3.new(radius * 0.4, 8, radius * 0.2), base * CFrame.new(math.cos(angle) * radius, 3, math.sin(angle) * radius) * CFrame.Angles(0, angle, 0), palette.dark, Enum.Material.Rock, false)
	end
	local glow = part(model, "CraterGlow", Vector3.new(radius * 1.1, 1, radius * 1.1), base * CFrame.new(0, 0.6, 0), palette.glow, Enum.Material.Neon, false)
	glow.Transparency = 0.35
end

landmarks.bowl = function(model, palette, landmark, base)
	local radius = landmark.scale
	part(model, "BowlFloor", Vector3.new(radius * 1.8, 1, radius * 1.8), base * CFrame.new(0, 0.4, 0), palette.dark, Enum.Material.Slate, false)
	for index = 1, 10 do
		local angle = math.rad(index * 36)
		part(model, "BowlRim", Vector3.new(radius * 0.35, 4, 2.4), base * CFrame.new(math.cos(angle) * radius, 2, math.sin(angle) * radius) * CFrame.Angles(0, angle, 0), palette.accent, Enum.Material.Slate, false)
	end
	part(model, "BowlGlow", Vector3.new(8, 0.6, 8), base * CFrame.new(0, 1, 0), palette.glow, Enum.Material.Neon, false)
end

landmarks.beacon = function(model, palette, landmark, base)
	local height = landmark.scale
	part(model, "BeaconFoot", Vector3.new(10, 2, 10), base * CFrame.new(0, 1, 0), palette.dark, Enum.Material.Metal)
	part(model, "BeaconMast", Vector3.new(2.4, height, 2.4), base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(8)), palette.accent, Enum.Material.Metal)
	part(model, "BeaconLens", Vector3.new(4, 4, 4), base * CFrame.new(1.4, height, 0), palette.glow, Enum.Material.Neon, false)
	part(model, "BeaconArm", Vector3.new(12, 0.8, 0.8), base * CFrame.new(3, height * 0.7, 0) * CFrame.Angles(0, 0, math.rad(-12)), palette.dark, Enum.Material.Metal, false)
end

landmarks.stack = function(model, palette, landmark, base)
	local size = landmark.scale
	part(model, "StackHall", Vector3.new(size, 10, size * 0.7), base * CFrame.new(0, 5, 0), palette.dark, Enum.Material.Metal)
	part(model, "StackChimney", Vector3.new(6, size, 6), base * CFrame.new(size * 0.3, size * 0.5, size * 0.2), palette.accent, Enum.Material.Metal)
	part(model, "StackPipe", Vector3.new(size * 0.8, 2, 2), base * CFrame.new(-size * 0.3, 8, size * 0.3), palette.accent, Enum.Material.Metal, false)
	part(model, "StackLamp", Vector3.new(2, 2, 2), base * CFrame.new(-size * 0.3, 11, size * 0.2), palette.glow, Enum.Material.Neon, false)
	part(model, "StackVent", Vector3.new(4, 0.4, 4), base * CFrame.new(size * 0.3, size + 1, size * 0.2), palette.glow, Enum.Material.Neon, false)
end

-- Overgrown maze: three rings with gaps, one gate that opens later.
local function buildMaze(model, palette, landmark, base)
	local random = makeRandom(90210)
	for ring, half in ipairs({ 40, 70, 100 }) do
		local thickness = 3
		local height = 11
		local gap = 16
		for _, side in ipairs({ "north", "south", "east", "west" }) do
			local gapSide = (ring + #side) % 2 == 0
			for segment = 1, 2 do
				local length = (half * 2) / 2 - gap / 2
				local offset = (segment == 1) and -(gap / 2 + length / 2) or (gap / 2 + length / 2)
				local cframe
				if side == "north" or side == "south" then
					local z = (side == "north") and half or -half
					cframe = base * CFrame.new(gapSide and offset or offset * 0.6, height / 2, z)
					part(model, "MazeWall", Vector3.new(length, height, thickness), cframe, palette.dark, Enum.Material.Slate)
				else
					local x = (side == "east") and half or -half
					cframe = base * CFrame.new(x, height / 2, gapSide and offset or offset * 0.6)
					part(model, "MazeWall", Vector3.new(thickness, height, length), cframe, palette.dark, Enum.Material.Slate)
				end
			end
		end
	end
	part(model, "MazePlinth", Vector3.new(14, 3, 14), base * CFrame.new(0, 1.5, 0), palette.accent, Enum.Material.Slate)
	part(model, "MazeCore", Vector3.new(4, 5, 4), base * CFrame.new(0, 5.5, 0), palette.glow, Enum.Material.Neon, false)

	-- The shortcut gate fills the south gap of the outer ring.
	local spot = landmark.shortcut or { x = 0, z = 100 }
	local gate = part(model, "ShortcutGate", Vector3.new(16, 11, 3), base * CFrame.new(spot.x, 5.5, spot.z), palette.glow, Enum.Material.ForceField)
	gate.CanCollide = true
	local label = billboard(gate, "VINE GATE · CLOSED", palette.glow, 180)
	label.TextSize = 12
	return gate
end

function RegionBuilder.SetReturnHandler(handler)
	returnHandler = handler
end

local function buildGate(model, def, palette)
	local gate = Regions.gateWorld(def)
	if not gate then
		return
	end
	local base = CFrame.new(gate)
	part(model, "GatePad", Vector3.new(16, 1, 16), base * CFrame.new(0, 0.5, 0), palette.dark, Enum.Material.Metal)
	part(model, "GatePostA", Vector3.new(1.6, 12, 1.6), base * CFrame.new(-6, 6, 0), palette.accent, Enum.Material.Metal)
	part(model, "GatePostB", Vector3.new(1.6, 12, 1.6), base * CFrame.new(6, 6, 0), palette.accent, Enum.Material.Metal)
	local beam = part(model, "GateBeam", Vector3.new(14, 1.6, 1.6), base * CFrame.new(0, 12, 0), palette.glow, Enum.Material.Neon, false)
	billboard(beam, string.upper(def.name) .. "\nRETURN TO OUTPOST", palette.glow, 300).TextSize = 13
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

local function buildSpawn(model, def, palette)
	local spawn = Regions.spawnWorld(def)
	local base = CFrame.new(spawn)
	local pad = part(model, "SpawnPad", Vector3.new(14, 1, 14), base * CFrame.new(0, 0.4, 0), palette.accent, Enum.Material.Metal)
	pad.Shape = Enum.PartType.Cylinder
	pad.CFrame = base * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.rad(90))
	pad.Size = Vector3.new(1, 14, 14)
	part(model, "SpawnRing", Vector3.new(6, 0.4, 6), base * CFrame.new(0, 0.9, 0), palette.glow, Enum.Material.Neon, false)
	billboard(pad, string.upper(def.name) .. " · SPAWN", palette.glow, 220).TextSize = 12
end

local function buildHazard(model, def, palette)
	if def.id == "voltic" then
		for _, circle in ipairs(def.blocked or {}) do
			local pool = part(model, "HeatPool", Vector3.new(circle.radius * 2, 0.6, circle.radius * 2), CFrame.new(def.center.X + circle.x, 0.3, def.center.Z + circle.z), palette.glow, Enum.Material.Neon, false)
			pool.Transparency = 0.2
			billboard(pool, "HEAT · COOLANT DRAIN", palette.glow, 160).TextSize = 11
		end
	elseif def.lowGravity then
		local zone = def.lowGravity
		local disc = part(model, "LowGravityPad", Vector3.new(zone.radius * 2, 0.4, zone.radius * 2), CFrame.new(def.center.X + zone.x, 0.4, def.center.Z + zone.z), palette.accent, Enum.Material.ForceField, false)
		disc.Transparency = 0.55
		billboard(disc, "LOW GRAVITY ZONE", palette.glow, 200).TextSize = 12
	end
end

local function scatterProps(model, def, palette)
	local random = makeRandom(def.center.X + def.center.Z + 1777)
	for index = 1, 26 do
		local angle = random:NextNumber() * math.pi * 2
		local radius = 90 + random:NextNumber() * 260
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local size = 1.6 + random:NextNumber() * 3.4
		local height = size * (1 + random:NextNumber() * 2)
		local color = palette.dark
		local material = Enum.Material.Rock
		if def.id == "overgrown" then
			color = palette.base
			material = Enum.Material.Grass
		elseif def.hazard == "gravity" then
			color = palette.accent
			material = Enum.Material.Neon
		elseif def.hazard == "heat" then
			material = Enum.Material.Basalt
		elseif def.hazard == "cold" then
			material = Enum.Material.Ice
		end
		local prop = part(model, "Prop", Vector3.new(size, height, size), CFrame.new(def.center.X + x, height / 2, def.center.Z + z) * CFrame.Angles(0, angle, math.rad(random:NextNumber() * 12 - 6)), color, material, false)
		prop.CanCollide = def.id ~= "astral"
		if def.id == "overgrown" then
			part(model, "PropTrunk", Vector3.new(size * 0.4, height * 0.8, size * 0.4), CFrame.new(def.center.X + x, height * 0.4, def.center.Z + z), palette.dark, Enum.Material.Wood, false)
		end
	end
end

local terrain = {
	desert = Enum.Material.Sand,
	frostline = Enum.Material.Snow,
	overgrown = Enum.Material.Grass,
	voltic = Enum.Material.Basalt,
	astral = Enum.Material.Slate,
}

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

	local center = def.center
	part(model, "Ground", Vector3.new(def.size.X, 4, def.size.Z), CFrame.new(center.X, -2, center.Z), def.ground.color, terrain[regionId] or Enum.Material.Ground)
	local half = def.size.X * 0.5
	for post = 0, 7 do
		local angle = math.rad(post * 45)
		local x = center.X + math.cos(angle) * (half - 14)
		local z = center.Z + math.sin(angle) * (half - 14)
		part(model, "BorderPost", Vector3.new(1.2, 22, 1.2), CFrame.new(x, 11, z), def.palette.dark, Enum.Material.Metal, false)
		part(model, "BorderLamp", Vector3.new(2, 2, 2), CFrame.new(x, 22, z), def.palette.accent, Enum.Material.Neon, false)
	end

	buildSpawn(model, def, def.palette)
	buildGate(model, def, def.palette)
	buildHazard(model, def, def.palette)

	for _, landmark in ipairs(def.landmarks or {}) do
		local base = CFrame.new(center.X + landmark.x, 0, center.Z + landmark.z)
		if landmark.kind == "maze" then
			landmark.shortcut = def.shortcut
		end
		local builder = landmarks[landmark.kind]
		if builder then
			local gatePart = builder(model, def.palette, landmark, base)
			if landmark.kind == "maze" and gatePart then
				WorldState.shortcutParts[regionId] = { part = gatePart, open = false }
			end
		end
		local sign = part(model, "LandmarkSign", Vector3.new(1, 5, 8), base * CFrame.new(0, 3, 6), def.palette.dark, Enum.Material.Metal, false)
		local label = billboard(sign, string.upper(landmark.label or landmark.kind), def.palette.glow, 230)
		label.TextSize = 12
	end

	scatterProps(model, def, def.palette)

	-- Discovery sites for this region.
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
	local tag = record.part:FindFirstChildWhichIsA("BillboardGui")
	local label = tag and tag:FindFirstChildWhichIsA("TextLabel")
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
