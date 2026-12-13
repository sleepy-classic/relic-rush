--!nocheck
-- OutpostSite: the shared outpost as a real place. A stepped stone platform
-- with a paved floor and joints, brick walls with a cap course, pillars and
-- quoins, a gate arch at the front, a main building with a real doorway,
-- timber and iron trim, lamp posts with warm light, crates, barrels, rope,
-- banners and rubble, and the glowing relic display over the door that sells
-- the first screenshot. Every part rests on the ground or on the part below.
local BuildKit = require(script.Parent.BuildKit)
local WorldPalette = require(script.Parent.WorldPalette)
local DetailKit = require(script.Parent.DetailKit)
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
	p(parent, "TierBaseCap", Vector3.new(80.6, 0.18, 80.6), CFrame.new(0, 0.62, 0), "CobbleLight", {
		canCollide = false,
	})
	p(parent, "TierMid", Vector3.new(73, 0.6, 73), CFrame.new(0, 0.9, 0), "Stone")
	p(parent, "TierMidCap", Vector3.new(73.6, 0.16, 73.6), CFrame.new(0, 1.22, 0), "CobbleLight", {
		canCollide = false,
	})
	p(parent, "Platform", Vector3.new(66, 2.2, 66), CFrame.new(0, TOP - 1.1, 0), "Cobblestone")
	p(parent, "PlatformTop", Vector3.new(66, 0.2, 66), CFrame.new(0, TOP - 0.1, 0), "Cobblestone")

	-- Stone lip and kerb around the top edge.
	p(parent, "LipFrontLeft", Vector3.new(23, 0.9, 1.4), CFrame.new(-22.5, TOP + 0.2, 33.4), "StoneDark")
	p(parent, "LipFrontRight", Vector3.new(23, 0.9, 1.4), CFrame.new(22.5, TOP + 0.2, 33.4), "StoneDark")
	p(parent, "LipBack", Vector3.new(68, 0.9, 1.4), CFrame.new(0, TOP + 0.2, -33.4), "StoneDark")
	p(parent, "LipLeft", Vector3.new(1.4, 0.9, 68), CFrame.new(-33.4, TOP + 0.2, 0), "StoneDark")
	p(parent, "LipRight", Vector3.new(1.4, 0.9, 68), CFrame.new(33.4, TOP + 0.2, 0), "StoneDark")
	p(parent, "LipCapFront", Vector3.new(52, 0.2, 1.9), CFrame.new(0, TOP + 0.75, 33.4), "CobbleLight", {
		canCollide = false,
	})
	p(parent, "LipCapBack", Vector3.new(68, 0.2, 1.9), CFrame.new(0, TOP + 0.75, -33.4), "CobbleLight", {
		canCollide = false,
	})
	p(parent, "LipCapLeft", Vector3.new(1.9, 0.2, 68), CFrame.new(-33.4, TOP + 0.75, 0), "CobbleLight", {
		canCollide = false,
	})
	p(parent, "LipCapRight", Vector3.new(1.9, 0.2, 68), CFrame.new(33.4, TOP + 0.75, 0), "CobbleLight", {
		canCollide = false,
	})

	-- Front steps down to the field, on a stone footing with trimmed nosings.
	p(parent, "StepFooting", Vector3.new(20, 1.2, 6.4), CFrame.new(0, 0.6, 36.4), "StoneDark")
	for index = 1, 3 do
		local width = 20
		local depth = 1.8
		local y = TOP - index * 0.55 + 0.35
		p(parent, "Step", Vector3.new(width, 0.7, depth), CFrame.new(0, y, 33.6 + index * depth), "Stone")
		p(parent, "StepNose", Vector3.new(width, 0.12, depth + 0.14), CFrame.new(0, y + 0.4, 33.6 + index * depth), "CobbleLight", {
			canCollide = false,
		})
	end

	-- Paved surfaces: front apron, two side courts and the court behind the
	-- building. The slab joints and the colour variation give the floor its
	-- stone texture instead of one flat plane.
	local areas = {
		{ x = 0, z = 20, width = 30, depth = 22 },
		{ x = 0, z = 0, width = 24, depth = 18 },
		{ x = -23, z = 4, width = 12, depth = 34 },
		{ x = 23, z = 4, width = 12, depth = 34 },
		{ x = 0, z = -26, width = 26, depth = 10 },
	}
	for index, area in ipairs(areas) do
		DetailKit.paving(parent, CFrame.new(0, 0, 0), {
			x = area.x,
			z = area.z,
			width = area.width,
			depth = area.depth,
			y = TOP + 0.16,
			slabX = 4.2,
			slabZ = 3.1,
			joint = 0.26,
			seed = index * 17 + 5,
			colors = { WorldPalette.Cobble, WorldPalette.CobbleLight, WorldPalette.Stone, WorldPalette.Cobble },
		})
	end

	-- Kerbs between the apron and the courts, so the paving reads as zones.
	DetailKit.kerb(parent, "ApronKerb", CFrame.new(0, 0, 0), -15.6, 20, 22, TOP, { height = 0.42, width = 0.7, yaw = 0 })
	DetailKit.kerb(parent, "ApronKerb", CFrame.new(0, 0, 0), 15.6, 20, 22, TOP, { height = 0.42, width = 0.7, yaw = 0 })

	-- A few gravel patches left between the paving.
	for index, spot in ipairs({ { -20, 12 }, { 19, 26 }, { -19, -18 } }) do
		p(parent, "Gravel", Vector3.new(6, 0.08, 5), CFrame.new(spot[1], TOP + 0.07, spot[2]) * CFrame.Angles(0, math.rad(index * 23), 0), "Gravel", {
			canCollide = false,
			canQuery = false,
		})
	end
end

local function buildBuilding(parent)
	local base = CFrame.new(0, TOP, -22)
	p(parent, "BuildingFloor", Vector3.new(28, 0.6, 20), base * CFrame.new(0, 0.3, 0), "WoodPlanks")
	p(parent, "DoorMat", Vector3.new(5, 0.1, 2.4), CFrame.new(0, TOP + 0.08, -11.2), "Cloth", { canCollide = false })

	-- Brick walls with a stone footing, a cap course and panel bays. The front
	-- wall is split so the doorway stays a real opening.
	DetailKit.wall(parent, "BackWall", base * CFrame.new(0, 0, -10), 28, 9, 1.3, {
		key = "Brick",
		color = WorldPalette.Brick,
		bays = 4,
	})
	DetailKit.wall(parent, "LeftWall", base * CFrame.new(-13.5, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 20, 9, 1.3, {
		key = "Brick",
		color = WorldPalette.BrickPale,
		bays = 3,
	})
	DetailKit.wall(parent, "RightWall", base * CFrame.new(13.5, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 20, 9, 1.3, {
		key = "Brick",
		color = WorldPalette.BrickPale,
		bays = 3,
	})
	DetailKit.wall(parent, "FrontLeft", base * CFrame.new(-8.5, 0, 10), 10, 9, 1.3, {
		key = "Brick",
		color = WorldPalette.Brick,
		bays = 2,
		quoins = true,
	})
	DetailKit.wall(parent, "FrontRight", base * CFrame.new(8.5, 0, 10), 10, 9, 1.3, {
		key = "Brick",
		color = WorldPalette.Brick,
		bays = 2,
		quoins = true,
	})
	DetailKit.wall(parent, "DoorHeader", base * CFrame.new(0, 7.6, 10), 7, 2.7, 1.3, {
		key = "Brick",
		color = WorldPalette.BrickDark,
		bays = 1,
	})

	-- Corner pillars carry the roof line and break the box silhouette.
	for _, corner in ipairs({ { -13.5, 10 }, { 13.5, 10 }, { -13.5, -10 }, { 13.5, -10 } }) do
		DetailKit.pillar(parent, "CornerPillar", base, corner[1], corner[2], 10, {
			width = 1.5,
			key = "Brick",
			color = WorldPalette.BrickDark,
			finial = false,
		})
	end

	-- Stone threshold and a timber door frame.
	p(parent, "Threshold", Vector3.new(7.8, 0.3, 2.2), base * CFrame.new(0, 0.65, 11), "Stone")
	DetailKit.frame(parent, "DoorFrame", base * CFrame.new(0, 0.2, 10.3), 7, 7.2, 0.55, 1.5, "Timber")
	p(parent, "DoorLintel", Vector3.new(8.4, 0.6, 1.9), base * CFrame.new(0, 7.8, 10.3), "Limestone")

	-- Glass windows with timber frames.
	local function window(name, center, size, frameCFrame, width, height)
		p(parent, name, size, center, "Glass", { transparency = 0.45 })
		DetailKit.frame(parent, name .. "Frame", frameCFrame, width, height, 0.45, 1.4, "Timber")
		p(parent, name .. "Bar", Vector3.new(width * 0.06, height, 1.0), center, "Timber", { canCollide = false })
		p(parent, name .. "BarV", Vector3.new(width, height * 0.06, 1.0), center, "Timber", { canCollide = false })
	end
	for side = -1, 1, 2 do
		window(
			"FrontWindow",
			base * CFrame.new(side * 9.4, 6.1, 10.1),
			Vector3.new(4.2, 3.2, 0.4),
			base * CFrame.new(side * 9.4, 4.5, 10.3),
			4.2,
			3.2
		)
		window(
			"SideWindow",
			base * CFrame.new(side * 13.6, 6.1, -3),
			Vector3.new(0.4, 3.2, 4.2),
			base * CFrame.new(side * 13.7, 4.5, -3) * CFrame.Angles(0, math.rad(90), 0),
			4.2,
			3.2
		)
	end

	-- Gabled roof with an overhang, a ridge beam and an eave beam line.
	local roofFront = p(parent, "RoofFront", Vector3.new(31, 0.7, 13), base * CFrame.new(0, 12.2, 4.1) * CFrame.Angles(math.rad(25), 0, 0), "Slate")
	roofFront.CastShadow = true
	p(parent, "RoofBack", Vector3.new(31, 0.7, 13), base * CFrame.new(0, 12.2, -4.1) * CFrame.Angles(math.rad(-25), 0, 0), "Slate")
	p(parent, "RidgeBeam", Vector3.new(31, 0.7, 1.2), base * CFrame.new(0, 14.4, 0), "WoodDark")
	p(parent, "RidgeCap", Vector3.new(31.6, 0.24, 1.7), base * CFrame.new(0, 14.82, 0), "Iron", {
		canCollide = false,
	})
	for _, x in ipairs({ -12.5, 0, 12.5 }) do
		p(parent, "Gable", Vector3.new(0.9, 4.4, 19), base * CFrame.new(x, 11.5, 0), "WoodDark")
	end
	for _, x in ipairs({ -11, -5.5, 0, 5.5, 11 }) do
		DetailKit.beam(parent, "EaveBeam", base * CFrame.new(x, 10.1, 10.4), Vector3.new(0.45, 0.5, 1.8), {
			straps = 0,
		})
	end

	-- Brick chimney with iron bands and a stone cap.
	p(parent, "Chimney", Vector3.new(3, 7, 3), base * CFrame.new(-9, 13.4, -6), "Brick")
	for _, y in ipairs({ 11.6, 13.8, 16 }) do
		p(parent, "ChimneyBand", Vector3.new(3.3, 0.24, 3.3), base * CFrame.new(-9, y, -6), "Iron", {
			canCollide = false,
		})
	end
	p(parent, "ChimneyCap", Vector3.new(3.9, 0.5, 3.9), base * CFrame.new(-9, 17.1, -6), "Stone")
	p(parent, "ChimneyPot", Vector3.new(1.2, 0.9, 1.2), base * CFrame.new(-9, 17.7, -6), "Iron", {
		canCollide = false,
	})

	-- Porch posts, a porch roof and the wooden sign over the door.
	for side = -1, 1, 2 do
		DetailKit.beam(parent, "PorchPost", base * CFrame.new(side * 4.4, 5.15, 11.6), Vector3.new(0.7, 10.3, 0.7), {
			straps = 1,
		})
	end
	local porchRoof = p(parent, "PorchRoof", Vector3.new(11, 0.4, 5), base * CFrame.new(0, 10.5, 11.4) * CFrame.Angles(math.rad(9), 0, 0), "Slate")
	porchRoof.CanCollide = false
	p(parent, "PorchFascia", Vector3.new(11, 0.5, 0.4), base * CFrame.new(0, 10.1, 13.8), "Timber", {
		canCollide = false,
	})
	for side = -1, 1, 2 do
		local brace = BuildKit.wedge(parent, "PorchBrace", Vector3.new(0.35, 2.2, 0.35), base * CFrame.new(side * 4.4, 9, 11.4) * CFrame.Angles(0, 0, math.rad(side * 42)), "Timber", {
			canCollide = false,
		})
		brace.CanQuery = false
	end

	local sign = p(parent, "OutpostSign", Vector3.new(13, 3, 0.6), base * CFrame.new(0, 11.6, 11.1) * CFrame.Angles(math.rad(-4), 0, 0), "WoodDark")
	BuildKit.signFace(sign, Enum.NormalId.Front, "RELIC RUSH\nFIELD OUTPOST", { color = WorldPalette.Amber })
	p(parent, "SignFrameTop", Vector3.new(13.8, 0.35, 0.9), base * CFrame.new(0, 13.2, 11.1) * CFrame.Angles(math.rad(-4), 0, 0), "Iron", {
		canCollide = false,
	})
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

-- The hero shot: a big warm relic in an iron gantry above the door, framed
-- against the cool sky, with banners either side.
local function buildRelicDisplay(parent)
	local gantry = CFrame.new(0, TOP + 14.6, -22)
	DetailKit.arch(parent, "RelicGantry", gantry, 0, 0, 9.4, 8.4, {
		depth = 1.5,
		key = "Iron",
		thickness = 0.8,
		segments = 7,
		lantern = false,
	})
	for side = -1, 1, 2 do
		p(parent, "GantryFoot", Vector3.new(2.8, 0.5, 2.8), gantry * CFrame.new(side * 4.7, 0.25, 0), "Slate")
		p(parent, "GantryBrace", Vector3.new(0.35, 3.4, 0.35), gantry * CFrame.new(side * 4.1, 2.1, 0.9) * CFrame.Angles(math.rad(28), 0, math.rad(side * 14)), "Iron", {
			canCollide = false,
		})
	end
	local shell = BuildKit.ball(parent, "RelicShell", Vector3.new(4.6, 5.4, 4.6), gantry * CFrame.new(0, 4.9, 0), "Glass", {
		transparency = 0.7,
		canCollide = false,
	})
	shell.CanQuery = false
	local core = BuildKit.ball(parent, "RelicCore", Vector3.new(3.2, 4, 3.2), gantry * CFrame.new(0, 4.9, 0), "NeonAmber", {
		canCollide = false,
	})
	core.Color = Color3.fromRGB(255, 194, 104)
	BuildKit.light(core, WorldPalette.WarmWhite, 2.2, 34, false)
	for index = 1, 4 do
		local angle = index * math.pi * 0.5 + 0.4
		local shard = BuildKit.cylinder(parent, "RelicShard", Vector3.new(2.4, 0.7, 0.7), gantry * CFrame.new(math.cos(angle) * 2.4, 4.9 + math.sin(angle) * 2.4, 0) * CFrame.Angles(0, 0, angle + math.pi * 0.5), "NeonAmber", {
			canCollide = false,
		})
		shard.Color = Color3.fromRGB(255, 214, 140)
	end
	p(parent, "RelicCapTop", Vector3.new(1.4, 1, 1.4), gantry * CFrame.new(0, 8.1, 0), "Iron", {
		canCollide = false,
	})
	p(parent, "RelicCapLow", Vector3.new(1.8, 0.8, 1.8), gantry * CFrame.new(0, 1.7, 0), "Iron", {
		canCollide = false,
	})
	p(parent, "RelicHaloRing", Vector3.new(0.24, 6.2, 6.2), gantry * CFrame.new(0, 4.9, 0) * CFrame.Angles(math.rad(90), 0, 0), "Iron", {
		canCollide = false,
		castShadow = false,
	})
	-- A cool rim light so the warm relic separates from the sky.
	local rim = p(parent, "RelicRimLight", Vector3.new(0.3, 0.3, 0.3), gantry * CFrame.new(0, 8.6, -1.6), "NeonTeal", {
		canCollide = false,
		castShadow = false,
	})
	rim.Transparency = 1
	BuildKit.light(rim, Color3.fromRGB(128, 170, 255), 1.4, 30, false)
	DetailKit.banner(parent, "RoofBannerL", CFrame.new(0, TOP, 0), -8.4, -11.2, 8.9, 3, {
		height = 7.4,
		color = WorldPalette.Amber,
	})
	DetailKit.banner(parent, "RoofBannerR", CFrame.new(0, TOP, 0), 8.4, -11.2, 8.9, 3, {
		height = 7.4,
		color = WorldPalette.BrickDark,
	})
end

-- A stone gate arch over the front steps, so the platform has a real entry.
local function buildGateArch(parent)
	local base = CFrame.new(0, TOP, 0)
	for side = -1, 1, 2 do
		DetailKit.pillar(parent, "GatePost", base, side * 9.4, 31.4, 5.2, {
			width = 2,
			key = "Brick",
			color = WorldPalette.Brick,
			finialColor = WorldPalette.Amber,
		})
	end
	DetailKit.arch(parent, "GateArch", base, 0, 31.4, 13, 9.4, {
		depth = 2.4,
		key = "Limestone",
		color = WorldPalette.Limestone,
		thickness = 1.2,
		segments = 9,
		lightColor = WorldPalette.WarmWhite,
		brightness = 1.6,
		range = 26,
	})
	DetailKit.banner(parent, "GateBanner", CFrame.new(0, TOP, 0), -9.4, 30.2, 4.6, 2.6, {
		height = 6,
		color = WorldPalette.Amber,
	})
end

local function buildLights(parent)
	-- Six lamp posts, each with a warm lantern that lights its own footprint.
	local spots = {
		{ -20, 22 }, { 20, 22 }, { -24, 2 }, { 24, 2 }, { -14, -26 }, { 14, -26 },
	}
	for index, spot in ipairs(spots) do
		DetailKit.lamp(parent, "OutpostLamp" .. index, CFrame.new(0, 0, 0), spot[1], spot[2], TOP, 6.2, {
			brightness = 1.2,
			range = 22,
			lightColor = WorldPalette.WarmWhite,
			lensColor = Color3.fromRGB(255, 208, 140),
		})
		DetailKit.shadow(parent, "LampShadow", CFrame.new(spot[1], TOP + 0.26, spot[2]), Vector3.new(3, 1, 3))
	end
end

local function buildPlanters(parent)
	for index, spot in ipairs({ { -14, 28 }, { 14, 28 }, { -28, 14 }, { 28, 14 }, { -28, -2 }, { 28, -2 } }) do
		p(parent, "Planter", Vector3.new(4.2, 1.3, 4.2), CFrame.new(spot[1], TOP + 0.65, spot[2]), "Stone")
		p(parent, "PlanterCap", Vector3.new(4.7, 0.22, 4.7), CFrame.new(spot[1], TOP + 1.36, spot[2]), "CobbleLight", {
			canCollide = false,
		})
		p(parent, "Soil", Vector3.new(3.6, 0.2, 3.6), CFrame.new(spot[1], TOP + 1.35, spot[2]), "Dirt", { canCollide = false })
		BuildKit.ball(parent, "Shrub", Vector3.new(3, 2.2, 3), CFrame.new(spot[1], TOP + 2.2, spot[2]) * CFrame.Angles(0, math.rad(index * 31), 0), "GrassDark", { canCollide = false })
		BuildKit.ball(parent, "ShrubTop", Vector3.new(2, 1.6, 2), CFrame.new(spot[1] + 0.4, TOP + 3.1, spot[2] - 0.3), "Grass", { canCollide = false })
	end
end

local function buildSupplyYard(parent)
	local base = CFrame.new(0, TOP, 0)
	DetailKit.crateStack(parent, base, 20.4, 8.4, 2.2, 21)
	DetailKit.crateStack(parent, base, 24.2, 12.4, 1.8, 27)
	DetailKit.barrel(parent, base * CFrame.new(17.2, 0, 14.6), 1.9)
	DetailKit.barrel(parent, base * CFrame.new(18.8, 0, 16.6), 1.7, { color = Color3.fromRGB(126, 96, 66) })
	DetailKit.barrel(parent, base * CFrame.new(16.2, 0, 16.8), 1.6)
	DetailKit.rope(parent, base * CFrame.new(25.4, 0, 6.2), 1.5)
	DetailKit.rope(parent, base * CFrame.new(21.4, 0, 17.4), 1.1)
	DetailKit.rubble(parent, "Rubble", base, -21, 18, 41, { count = 5, radius = 5, key = "Rock", color = WorldPalette.StoneDark })
	DetailKit.rubble(parent, "Rubble", base, -19, -18, 43, { count = 4, radius = 4, key = "Rock", color = WorldPalette.StoneDark })

	-- An anvil on a stone block and a work bench with iron legs.
	p(parent, "AnvilBlock", Vector3.new(3, 1.1, 2.6), base * CFrame.new(-24, 0.55, 8), "StoneDark")
	p(parent, "YardAnvil", Vector3.new(2.4, 1.2, 1.2), base * CFrame.new(-24, 1.7, 8), "MetalDark", { reflectance = 0.2 })
	p(parent, "YardBench", Vector3.new(6, 0.4, 2), base * CFrame.new(-26, 1.7, 13), "Wood")
	for _, x in ipairs({ -28, -24 }) do
		p(parent, "YardBenchLeg", Vector3.new(0.4, 1.5, 1.4), base * CFrame.new(x, 0.95, 13), "MetalDark")
	end
	DetailKit.shadow(parent, "YardShadow", base * CFrame.new(21.6, 0.26, 10.4), Vector3.new(13, 1, 12))
end

local function buildBeacon(parent)
	p(parent, "BeaconBase", Vector3.new(3.4, 1, 3.4), CFrame.new(-28, TOP + 0.5, -28), "StoneDark")
	p(parent, "BeaconBaseCap", Vector3.new(3.9, 0.24, 3.9), CFrame.new(-28, TOP + 1.12, -28), "CobbleLight", {
		canCollide = false,
	})
	p(parent, "BeaconPole", Vector3.new(0.7, 20, 0.7), CFrame.new(-28, TOP + 11, -28), "Iron", { reflectance = 0.2 })
	for index = 1, 3 do
		p(parent, "BeaconBand", Vector3.new(1.1, 0.24, 1.1), CFrame.new(-28, TOP + 3 + index * 4.4, -28), "MetalDark", {
			canCollide = false,
		})
	end
	local lamp = p(parent, "BeaconLamp", Vector3.new(2.4, 2.4, 2.4), CFrame.new(-28, TOP + 21.2, -28) * CFrame.Angles(math.rad(45), 0, math.rad(45)), "NeonAmber")
	lamp.CanCollide = false
	BuildKit.light(lamp, WorldPalette.Amber, 1.6, 26)
	for index = 1, 4 do
		local angle = index * math.pi * 0.5
		p(parent, "BeaconCage", Vector3.new(0.22, 3, 0.22), CFrame.new(-28 + math.cos(angle) * 1.7, TOP + 21.2, -28 + math.sin(angle) * 1.7), "MetalDark", {
			canCollide = false,
		})
	end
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
	p(parent, "SignFootingCap", Vector3.new(12.6, 0.22, 3), base * CFrame.new(0, 1.55, 0), "CobbleLight", {
		canCollide = false,
	})
	for side = -1, 1, 2 do
		p(parent, "SignPostA", Vector3.new(0.6, 9, 0.6), base * CFrame.new(side * 4.4, 4.5, 0), "Timber")
		p(parent, "SignPostBand", Vector3.new(0.9, 0.25, 0.9), base * CFrame.new(side * 4.4, 2.6, 0), "Iron", {
			canCollide = false,
		})
	end
	local board = p(parent, "ZoneBoard", Vector3.new(11, 4.2, 0.5), base * CFrame.new(0, 8, 0), "WoodDark")
	BuildKit.signFace(board, Enum.NormalId.Front, text, { color = WorldPalette.Amber })
	p(parent, "ZoneBoardFrameL", Vector3.new(0.4, 4.6, 0.7), base * CFrame.new(-5.7, 8, 0), "Timber", {
		canCollide = false,
	})
	p(parent, "ZoneBoardFrameR", Vector3.new(0.4, 4.6, 0.7), base * CFrame.new(5.7, 8, 0), "Timber", {
		canCollide = false,
	})
	if blurb then
		local strip = p(parent, "ZoneStrip", Vector3.new(9, 1.1, 0.4), base * CFrame.new(0, 5.4, 0), "Wood")
		BuildKit.signFace(strip, Enum.NormalId.Front, blurb, { color = WorldPalette.WarmWhite, font = Enum.Font.Gotham })
	end
	p(parent, "SignCap", Vector3.new(12, 0.5, 1.4), base * CFrame.new(0, 10.2, -0.3) * CFrame.Angles(math.rad(-8), 0, 0), "Slate")
end

local function buildFence(parent)
	DetailKit.fence(parent, CFrame.new(0, TOP, 0), -28, -31.6, 28, -31.6, { posts = 5, color = WorldPalette.Wood })
end

function OutpostSite.Build(parent, talkHandler, spots)
	local model = Instance.new("Model")
	model.Name = "FieldOutpost"
	model.Parent = parent

	buildPlatform(model)
	buildBuilding(model)
	buildRelicDisplay(model)
	buildGateArch(model)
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
