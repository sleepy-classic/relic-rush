--!nocheck
-- OutpostSite: the shared outpost as a place, not a slab. A stepped stone
-- platform, a main building with a real doorway, roof, chimney and glass
-- windows, a wooden sign over the door, lamps, planters, a path and the two
-- zone signboards. Every part rests on the ground or on the part below it.
local BuildKit = require(script.Parent.BuildKit)
local WorldPalette = require(script.Parent.WorldPalette)
local Layout = require(script.Parent.OutpostLayout)
local TerrainBuilder = require(script.Parent.TerrainBuilder)

local OutpostSite = {}

local TOP = Layout.PlatformTop

local function p(parent, name, size, cframe, key, options)
	return BuildKit.part(parent, name, size, cframe, key, options)
end

local function buildPlatform(parent)
	-- Three stepped tiers, widest at the bottom, so the platform edge reads.
	p(parent, "TierBase", Vector3.new(80, 0.6, 80), CFrame.new(0, 0.3, 0), "StoneDark")
	p(parent, "TierMid", Vector3.new(73, 0.6, 73), CFrame.new(0, 0.9, 0), "Stone")
	p(parent, "Platform", Vector3.new(66, 2.2, 66), CFrame.new(0, TOP - 1.1, 0), "Stone")
	p(parent, "PlatformTop", Vector3.new(66, 0.2, 66), CFrame.new(0, TOP - 0.1, 0), "Gravel")

	-- Stone lip around the top edge.
	p(parent, "LipFrontLeft", Vector3.new(23, 0.9, 1.4), CFrame.new(-22.5, TOP + 0.2, 33.4), "StoneDark")
	p(parent, "LipFrontRight", Vector3.new(23, 0.9, 1.4), CFrame.new(22.5, TOP + 0.2, 33.4), "StoneDark")
	p(parent, "LipBack", Vector3.new(68, 0.9, 1.4), CFrame.new(0, TOP + 0.2, -33.4), "StoneDark")
	p(parent, "LipLeft", Vector3.new(1.4, 0.9, 68), CFrame.new(-33.4, TOP + 0.2, 0), "StoneDark")
	p(parent, "LipRight", Vector3.new(1.4, 0.9, 68), CFrame.new(33.4, TOP + 0.2, 0), "StoneDark")

	-- Front steps down to the field, on a stone footing.
	p(parent, "StepFooting", Vector3.new(20, 1.2, 6.4), CFrame.new(0, 0.6, 36.4), "StoneDark")
	for index = 1, 3 do
		local width = 20
		local depth = 1.8
		p(parent, "Step", Vector3.new(width, 0.7, depth), CFrame.new(0, TOP - index * 0.55 + 0.35, 33.6 + index * depth), "Stone")
	end

	-- Gravel patches break up the platform surface.
	for index, spot in ipairs({ { -20, 20 }, { 20, 20 }, { -22, -10 }, { 18, 14 } }) do
		p(parent, "Gravel", Vector3.new(9, 0.08, 7), CFrame.new(spot[1], TOP + 0.06, spot[2]) * CFrame.Angles(0, math.rad(index * 17), 0), "Gravel", {
			canCollide = false,
			canQuery = false,
		})
	end

	-- Paved path from the spawn to the door.
	for index = 1, 12 do
		local z = 13 - index * 2
		p(parent, "PathTile", Vector3.new(4.6, 0.14, 1.9), CFrame.new(0, TOP + 0.09, z), "Path", {
			canQuery = false,
		})
	end
end

local function buildBuilding(parent)
	local base = CFrame.new(0, TOP, -22)
	p(parent, "BuildingFloor", Vector3.new(28, 0.6, 20), base * CFrame.new(0, 0.3, 0), "WoodPlanks")
	p(parent, "DoorMat", Vector3.new(5, 0.1, 2.4), CFrame.new(0, TOP + 0.08, -11.2), "Cloth", { canCollide = false })

	-- Walls. The front wall is split so the doorway is a real opening.
	p(parent, "BackWall", Vector3.new(28, 9, 1), base * CFrame.new(0, 5.1, -10), "Wood")
	p(parent, "LeftWall", Vector3.new(1, 9, 20), base * CFrame.new(-13.5, 5.1, 0), "WoodPlanks")
	p(parent, "RightWall", Vector3.new(1, 9, 20), base * CFrame.new(13.5, 5.1, 0), "WoodPlanks")
	p(parent, "FrontLeft", Vector3.new(10, 9, 1), base * CFrame.new(-8.5, 5.1, 10), "WoodPlanks")
	p(parent, "FrontRight", Vector3.new(10, 9, 1), base * CFrame.new(8.5, 5.1, 10), "WoodPlanks")
	p(parent, "DoorHeader", Vector3.new(7, 1.8, 1), base * CFrame.new(0, 9.3, 10), "WoodPlanks")

	-- Timber corner posts and a sill.
	for _, corner in ipairs({ { -13.5, 10 }, { 13.5, 10 }, { -13.5, -10 }, { 13.5, -10 } }) do
		p(parent, "CornerPost", Vector3.new(1.3, 9.6, 1.3), base * CFrame.new(corner[1], 5.2, corner[2]), "Timber")
	end
	p(parent, "DoorFrameLeft", Vector3.new(0.7, 7.2, 1.4), base * CFrame.new(-3.3, 3.9, 10), "Timber")
	p(parent, "DoorFrameRight", Vector3.new(0.7, 7.2, 1.4), base * CFrame.new(3.3, 3.9, 10), "Timber")
	p(parent, "DoorFrameTop", Vector3.new(7.4, 0.7, 1.4), base * CFrame.new(0, 7.15, 10), "Timber")
	p(parent, "Threshold", Vector3.new(7.4, 0.3, 2), base * CFrame.new(0, 0.7, 11), "Stone")

	-- Glass windows with wooden frames.
	local function window(center, size, name)
		p(parent, name, size, center, "Glass", { transparency = 0.5, reflectance = 0.1 })
		p(parent, name .. "FrameTop", Vector3.new(size.X + 0.5, 0.45, size.Z + 0.5), center * CFrame.new(0, size.Y / 2 + 0.2, 0), "Timber")
		p(parent, name .. "FrameBottom", Vector3.new(size.X + 0.5, 0.45, size.Z + 0.5), center * CFrame.new(0, -size.Y / 2 - 0.2, 0), "Timber")
	end
	for side = -1, 1, 2 do
		window(base * CFrame.new(side * 9.4, 6.1, 10.1), Vector3.new(4.2, 3.2, 0.3), "FrontWindow")
		window(base * CFrame.new(side * 13.6, 6.1, -3), Vector3.new(0.3, 3.2, 4.2), "SideWindow")
	end

	-- Gabled roof with an overhang and a ridge beam.
	local roofFront = p(parent, "RoofFront", Vector3.new(31, 0.7, 13), base * CFrame.new(0, 12.2, 4.1) * CFrame.Angles(math.rad(25), 0, 0), "Slate")
	roofFront.CastShadow = true
	p(parent, "RoofBack", Vector3.new(31, 0.7, 13), base * CFrame.new(0, 12.2, -4.1) * CFrame.Angles(math.rad(-25), 0, 0), "Slate")
	p(parent, "RidgeBeam", Vector3.new(31, 0.7, 1.2), base * CFrame.new(0, 14.4, 0), "WoodDark")
	for _, x in ipairs({ -12.5, 0, 12.5 }) do
		p(parent, "Gable", Vector3.new(0.9, 4.4, 19), base * CFrame.new(x, 11.5, 0), "WoodDark")
	end

	-- Chimney with a cap.
	p(parent, "Chimney", Vector3.new(3, 7, 3), base * CFrame.new(-9, 13.4, -6), "StoneDark")
	p(parent, "ChimneyCap", Vector3.new(3.6, 0.5, 3.6), base * CFrame.new(-9, 17.1, -6), "Stone")

	-- Porch posts and a small porch roof over the door.
	for side = -1, 1, 2 do
		p(parent, "PorchPost", Vector3.new(0.7, 8.8, 0.7), base * CFrame.new(side * 4.4, 4.6, 11.6), "Timber")
	end
	local porchRoof = p(parent, "PorchRoof", Vector3.new(11, 0.4, 5), base * CFrame.new(0, 8.8, 11.4) * CFrame.Angles(math.rad(9), 0, 0), "Slate")
	porchRoof.CanCollide = false

	-- The wooden sign over the door.
	local sign = p(parent, "OutpostSign", Vector3.new(13, 3, 0.6), base * CFrame.new(0, 11.6, 11.1) * CFrame.Angles(math.rad(-4), 0, 0), "WoodDark")
	BuildKit.signFace(sign, Enum.NormalId.Front, "RELIC RUSH\\nFIELD OUTPOST", { color = WorldPalette.Amber })
	for side = -1, 1, 2 do
		p(parent, "SignPost", Vector3.new(0.5, 2.2, 0.5), base * CFrame.new(side * 5.6, 9.9, 11.1), "Timber")
		local signLamp = p(parent, "SignLamp", Vector3.new(0.6, 0.4, 0.4), base * CFrame.new(side * 5.6, 11, 11.4), "NeonAmber", { canCollide = false })
		BuildKit.light(signLamp, WorldPalette.WarmWhite, 0.8, 14)
	end

	-- Inside: a rug, a desk, a shelf, crates and one warm lantern.
	p(parent, "Rug", Vector3.new(9, 0.1, 7), base * CFrame.new(0, 0.75, 2), "Cloth", { canCollide = false })
	p(parent, "Desk", Vector3.new(6, 0.4, 2.6), base * CFrame.new(7.5, 3, -6), "Wood")
	for _, leg in ipairs({ { 5.2, -4.9 }, { 9.8, -4.9 }, { 5.2, -7.1 }, { 9.8, -7.1 } }) do
		p(parent, "DeskLeg", Vector3.new(0.4, 2.4, 0.4), base * CFrame.new(leg[1], 1.8, leg[2]), "WoodDark")
	end
	p(parent, "DeskLamp", Vector3.new(0.8, 1.2, 0.8), base * CFrame.new(8.8, 3.8, -6), "NeonAmber")
	BuildKit.light(parent:FindFirstChild("DeskLamp"), WorldPalette.WarmWhite, 1, 16)
	p(parent, "Shelf", Vector3.new(9, 0.4, 1.6), base * CFrame.new(-4, 4, -9), "WoodDark")
	for index = -1, 1 do
		p(parent, "ShelfRelic", Vector3.new(0.9, 0.9, 0.9), base * CFrame.new(-5.5 + (index + 1) * 1.6, 4.5, -9), index == 0 and "NeonTeal" or "NeonAmber")
	end
	p(parent, "CrateBox", Vector3.new(2.6, 2.6, 2.6), base * CFrame.new(-9, 1.9, -6), "WoodPlanks")
	p(parent, "CrateBox2", Vector3.new(2.6, 2.6, 2.6), base * CFrame.new(-9, 4.5, -6), "WoodPlanks")
end

local function buildLights(parent)
	-- Six lamp posts, each lighting the base of its own post.
	local spots = {
		{ -20, 22 }, { 20, 22 }, { -24, 2 }, { 24, 2 }, { -14, -26 }, { 14, -26 },
	}
	for _, spot in ipairs(spots) do
		p(parent, "LampPlinth", Vector3.new(2.6, 0.7, 2.6), CFrame.new(spot[1], TOP + 0.35, spot[2]), "StoneDark")
		p(parent, "LampPost", Vector3.new(0.45, 7.4, 0.45), CFrame.new(spot[1], TOP + 4.4, spot[2]), "Metal", { reflectance = 0.15 })
		local toward = spot[2] >= 0 and 1 or -1
		p(parent, "LampArm", Vector3.new(0.35, 0.35, 1.6), CFrame.new(spot[1], TOP + 8, spot[2] + toward * 0.6), "Metal", { reflectance = 0.15 })
		local head = p(parent, "LampHead", Vector3.new(1.1, 1.4, 1.1), CFrame.new(spot[1], TOP + 7.5, spot[2] + toward * 1.2), "NeonAmber")
		head.CanCollide = false
		BuildKit.light(head, WorldPalette.WarmWhite, 1.3, 22)
	end
end

local function buildPlanters(parent)
	for index, spot in ipairs({ { -14, 28 }, { 14, 28 }, { -28, 14 }, { 28, 14 }, { -28, -2 }, { 28, -2 } }) do
		p(parent, "Planter", Vector3.new(4.2, 1.3, 4.2), CFrame.new(spot[1], TOP + 0.65, spot[2]), "Stone")
		p(parent, "Soil", Vector3.new(3.6, 0.2, 3.6), CFrame.new(spot[1], TOP + 1.35, spot[2]), "Dirt", { canCollide = false })
		BuildKit.ball(parent, "Shrub", Vector3.new(3, 2.2, 3), CFrame.new(spot[1], TOP + 2.2, spot[2]) * CFrame.Angles(0, math.rad(index * 31), 0), "GrassDark", { canCollide = false })
		BuildKit.ball(parent, "ShrubTop", Vector3.new(2, 1.6, 2), CFrame.new(spot[1] + 0.4, TOP + 3.1, spot[2] - 0.3), "Grass", { canCollide = false })
	end
end

local function buildSupplyYard(parent)
	p(parent, "YardCrateA", Vector3.new(2.4, 2.4, 2.4), CFrame.new(22, TOP + 1.2, 8), "WoodPlanks")
	p(parent, "YardCrateB", Vector3.new(2.4, 2.4, 2.4), CFrame.new(24.6, TOP + 1.2, 8), "WoodPlanks")
	p(parent, "YardCrateC", Vector3.new(2.4, 2.4, 2.4), CFrame.new(22, TOP + 3.6, 8), "WoodPlanks")
	p(parent, "YardCrateD", Vector3.new(2.4, 2.4, 2.4), CFrame.new(24.6, TOP + 1.2, 10.6), "WoodPlanks")
	for index = 1, 3 do
		BuildKit.cylinder(parent, "YardBarrel", Vector3.new(2.2, 2.2, 2.2), CFrame.new(19.6, TOP + 1.1, 12 + index * 2.1) * CFrame.Angles(0, 0, math.rad(90)), "Wood")
	end
	p(parent, "YardAnvil", Vector3.new(2.4, 1.4, 1.2), CFrame.new(-24, TOP + 0.7, 8), "MetalDark", { reflectance = 0.2 })
	p(parent, "YardBench", Vector3.new(6, 0.5, 2), CFrame.new(-26, TOP + 1.7, 13), "Wood")
	for _, x in ipairs({ -28, -24 }) do
		p(parent, "YardBenchLeg", Vector3.new(0.4, 1.4, 1.4), CFrame.new(x, TOP + 0.9, 13), "MetalDark")
	end
end

local function buildBeacon(parent)
	p(parent, "BeaconBase", Vector3.new(3, 1, 3), CFrame.new(-28, TOP + 0.5, -28), "StoneDark")
	p(parent, "BeaconPole", Vector3.new(0.7, 20, 0.7), CFrame.new(-28, TOP + 11, -28), "Metal", { reflectance = 0.2 })
	local lamp = p(parent, "BeaconLamp", Vector3.new(2.4, 2.4, 2.4), CFrame.new(-28, TOP + 21.2, -28) * CFrame.Angles(math.rad(45), 0, math.rad(45)), "NeonAmber")
	lamp.CanCollide = false
	BuildKit.light(lamp, WorldPalette.Amber, 1.6, 26)
end

local function buildNpc(parent, talkHandler)
	local npc = Instance.new("Model")
	npc.Name = "RangerArden"
	npc.Parent = parent

	local base = CFrame.new(9, TOP, 2) * CFrame.Angles(0, math.rad(-24), 0)
	local torso = p(npc, "Torso", Vector3.new(3.4, 4.2, 2.1), base * CFrame.new(0, 3.6, 0), "Cloth")
	torso.Color = Color3.fromRGB(52, 78, 74)
	p(npc, "Head", Vector3.new(2.1, 2.1, 2.1), base * CFrame.new(0, 6.7, 0), "Stone")
	local head = npc:FindFirstChild("Head")
	head.Color = Color3.fromRGB(214, 176, 142)
	head.Material = Enum.Material.SmoothPlastic
	p(npc, "Hat", Vector3.new(3, 0.5, 3), base * CFrame.new(0, 7.9, 0), "WoodDark")
	p(npc, "HatTop", Vector3.new(1.8, 0.9, 1.8), base * CFrame.new(0, 8.5, 0), "WoodDark")
	p(npc, "Belt", Vector3.new(3.6, 0.5, 2.3), base * CFrame.new(0, 2.6, 0), "WoodDark")
	for side = -1, 1, 2 do
		p(npc, "Arm", Vector3.new(1.1, 3.8, 1.1), base * CFrame.new(side * 2.2, 3.7, 0), "Cloth")
		p(npc, "Leg", Vector3.new(1.2, 2.6, 1.2), base * CFrame.new(side * 0.8, 1.3, 0), "Cloth")
		p(npc, "Boot", Vector3.new(1.3, 0.8, 1.6), base * CFrame.new(side * 0.8, 0.4, 0.2), "WoodDark")
	end
	p(npc, "Satchel", Vector3.new(1.8, 1.6, 0.8), base * CFrame.new(-1.9, 2.4, -1.1), "Timber")
	npc.PrimaryPart = torso

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Talk"
	prompt.ObjectText = "Ranger Arden"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso
	prompt.Triggered:Connect(function(player)
		if talkHandler then
			talkHandler(player, { command = "talk" })
		end
	end)

	BuildKit.labelAnchor(head, "NpcLabel", base * CFrame.new(0, 1.8, 0), "Ranger Arden", "Field Ranger", "npc", Layout.NpcLabelDistance)
end

local function buildZoneSign(parent, position, rotation, text, blurb)
	local ground = position.Y
	local base = CFrame.new(position.X, ground, position.Z) * CFrame.Angles(0, math.rad(rotation), 0)
	p(parent, "SignFooting", Vector3.new(12, 2.4, 2.4), base * CFrame.new(0, 0.3, 0), "StoneDark")
	for side = -1, 1, 2 do
		p(parent, "SignPostA", Vector3.new(0.6, 9, 0.6), base * CFrame.new(side * 4.4, 4.5, 0), "Timber")
	end
	local board = p(parent, "ZoneBoard", Vector3.new(11, 4.2, 0.5), base * CFrame.new(0, 8, 0), "WoodDark")
	BuildKit.signFace(board, Enum.NormalId.Front, text, { color = WorldPalette.Amber })
	if blurb then
		local strip = p(parent, "ZoneStrip", Vector3.new(9, 1.1, 0.4), base * CFrame.new(0, 5.4, 0), "Wood")
		BuildKit.signFace(strip, Enum.NormalId.Front, blurb, { color = WorldPalette.WarmWhite, font = Enum.Font.Gotham })
	end
	p(parent, "SignCap", Vector3.new(12, 0.5, 1.4), base * CFrame.new(0, 10.2, -0.3) * CFrame.Angles(math.rad(-8), 0, 0), "Slate")
end

local function buildFence(parent)
	for index = 0, 4 do
		local x = -28 + index * 14
		p(parent, "FencePost", Vector3.new(0.6, 2.4, 0.6), CFrame.new(x, TOP + 1.2, -31.6), "Timber")
	end
	p(parent, "FenceRail", Vector3.new(58, 0.3, 0.4), CFrame.new(0, TOP + 1.9, -31.6), "WoodPlanks")
	p(parent, "FenceRailLow", Vector3.new(58, 0.3, 0.4), CFrame.new(0, TOP + 1.1, -31.6), "WoodPlanks")
end

function OutpostSite.Build(parent, talkHandler, spots)
	local model = Instance.new("Model")
	model.Name = "FieldOutpost"
	model.Parent = parent

	buildPlatform(model)
	buildBuilding(model)
	buildLights(model)
	buildPlanters(model)
	buildSupplyYard(model)
	buildBeacon(model)
	buildFence(model)
	buildNpc(model, talkHandler)

	-- Zone names live on signboards in the world, never in the air.
	local fieldsGround = TerrainBuilder.HeightAt(-62, -72, spots)
	buildZoneSign(model, Vector3.new(-62, fieldsGround, -72), 40, "SURVEY FIELDS", "Easy signals")
	local creekGround = TerrainBuilder.HeightAt(96, 104, spots)
	buildZoneSign(model, Vector3.new(96, creekGround, 104), -140, "CREEK DIG", "Wet banks")

	model.PrimaryPart = model:FindFirstChild("Platform")
	return model
end

return OutpostSite
