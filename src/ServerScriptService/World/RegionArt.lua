--!nocheck
-- RegionArt: the art pass for the five expansion regions. Each region gets a
-- readable identity from one screenshot: its own ground, ridge, route, spawn
-- pad, return gate, five real landmarks and scattered dressing. Parts only,
-- real materials, Reflectance on metal only, Neon only for accents.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildKit = require(script.Parent.BuildKit)
local LandmarkKit = require(script.Parent.LandmarkKit)

local RegionArt = {}

-- One material and colour set per region. Keys are WorldPalette material keys.
local THEMES = {
	desert = {
		ground = { key = "Sand", color = Color3.fromRGB(212, 180, 126) },
		ridge = { key = "Sandstone", color = Color3.fromRGB(188, 150, 96), dark = Color3.fromRGB(148, 114, 70) },
		path = { key = "Sandstone", color = Color3.fromRGB(228, 202, 152) },
		accent = "NeonAmber",
	},
	frostline = {
		ground = { key = "Snow", color = Color3.fromRGB(232, 240, 248) },
		ridge = { key = "Ice", color = Color3.fromRGB(184, 212, 232), dark = Color3.fromRGB(124, 156, 180) },
		path = { key = "Cobblestone", color = Color3.fromRGB(198, 214, 226) },
		accent = "NeonTeal",
	},
	overgrown = {
		ground = { key = "Grass", color = Color3.fromRGB(82, 116, 70) },
		ridge = { key = "Rock", color = Color3.fromRGB(70, 92, 64), dark = Color3.fromRGB(50, 66, 48) },
		path = { key = "Gravel", color = Color3.fromRGB(128, 118, 90) },
		accent = "NeonTeal",
	},
	voltic = {
		ground = { key = "Basalt", color = Color3.fromRGB(58, 50, 52) },
		ridge = { key = "Basalt", color = Color3.fromRGB(44, 38, 40), dark = Color3.fromRGB(30, 26, 28) },
		path = { key = "Slate", color = Color3.fromRGB(54, 48, 50) },
		accent = "NeonAmber",
	},
	astral = {
		ground = { key = "Slate", color = Color3.fromRGB(54, 48, 64) },
		ridge = { key = "StoneDark", color = Color3.fromRGB(42, 38, 52), dark = Color3.fromRGB(30, 26, 38) },
		path = { key = "Slate", color = Color3.fromRGB(98, 90, 118) },
		accent = "NeonTeal",
	},
}

local function randomFor(def)
	local state = 0
	for index = 1, #def.id do
		state = (state * 131 + string.byte(def.id, index)) % 2147483647
	end
	state = math.max(1, state)
	return function()
		state = (16807 * state) % 2147483647
		return (state - 1) / 2147483646
	end
end

local function make(model, name, size, cframe, key, color, options)
	local instance = BuildKit.part(model, name, size, cframe, key, options)
	if color then
		instance.Color = color
	end
	return instance
end

-- A part whose bottom face sits on the region floor (y = 0 in local space).
local function seated(model, name, size, origin, x, z, key, color, yaw, options)
	local cframe = origin * CFrame.new(x, size.Y * 0.5, z)
	if yaw and yaw ~= 0 then
		cframe = cframe * CFrame.Angles(0, yaw, 0)
	end
	return make(model, name, size, cframe, key, color, options)
end

local function label(model, origin, name, x, y, z, title, detail, kind, distance)
	return BuildKit.labelAnchor(model, name, origin * CFrame.new(x, y, z), title, detail, kind, distance or 22)
end

local function glowOf(def)
	return def.palette.glow
end

-- The region floor: a thick plate whose top face is y = 0, so every other
-- builder can seat a part with centre y = height / 2.
local function groundPlate(model, def, theme, origin)
	return make(model, "GroundPlate", Vector3.new(def.size.X - 40, 4, def.size.Z - 40), origin * CFrame.new(0, -2, 0), theme.ground.key, theme.ground.color)
end

-- ===== Ground ==============================================================
local groundDetail = {}

groundDetail.desert = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	-- Long dunes: a chain of low domes with a sandstone crest.
	for index = 1, 9 do
		local angle = random() * math.pi * 2
		local radius = 110 + random() * 210
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local length = 70 + random() * 90
		local height = 7 + random() * 7
		local dune = BuildKit.ball(model, "Dune", Vector3.new(length, height, 44 + random() * 26), origin * CFrame.new(x, 0, z) * CFrame.Angles(0, angle, 0), "Sand", {
			canCollide = false,
			castShadow = true,
		})
		dune.Color = theme.ground.color
		make(model, "DuneCrest", Vector3.new(length * 0.5, 1.2, 5), origin * CFrame.new(x, height * 0.42, z) * CFrame.Angles(0, angle, 0), "Sandstone", theme.ridge.color, {
			canCollide = false,
		})
	end
	-- Sandstone shelves half buried in the sand.
	for index = 1, 8 do
		local angle = random() * math.pi * 2
		local radius = 80 + random() * 240
		local size = Vector3.new(8 + random() * 12, 4 + random() * 5, 5 + random() * 7)
		seated(model, "SandstoneShelf", size, origin, math.cos(angle) * radius, math.sin(angle) * radius, "Sandstone", theme.ridge.color, angle + 0.4, {
			canCollide = true,
		})
	end
	-- Dead trees: a leaning trunk with three bare branches.
	for index = 1, 6 do
		local angle = random() * math.pi * 2
		local radius = 130 + random() * 190
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local lean = CFrame.Angles(math.rad(random() * 8 - 4), angle, math.rad(random() * 10 - 5))
		local trunk = make(model, "DeadTrunk", Vector3.new(1.6, 9 + random() * 4, 1.6), origin * CFrame.new(x, 4.8, z) * lean, "WoodDark", Color3.fromRGB(96, 76, 54))
		for branch = 1, 3 do
			local branchCFrame = trunk.CFrame * CFrame.new(0, 3 + branch * 1.4, 0) * CFrame.Angles(0, branch * 2.1, math.rad(46 + branch * 6))
			make(model, "DeadBranch", Vector3.new(0.7, 3.4, 0.7), branchCFrame * CFrame.new(0, 1.7, 0), "WoodDark", Color3.fromRGB(88, 70, 50), {
				canCollide = false,
			})
		end
	end
	-- Collapsed caravan: a broken cart, a fallen mast and a cargo crate.
	local cartBase = origin * CFrame.new(-90, 0, 46)
	make(model, "CartBed", Vector3.new(11, 0.9, 5.5), cartBase * CFrame.new(0, 1.6, 0) * CFrame.Angles(math.rad(12), 0, math.rad(16)), "WoodPlanks", Color3.fromRGB(146, 112, 78))
	for wheel = 1, 2 do
		local hoop = BuildKit.cylinder(model, "CartWheel", Vector3.new(0.8, 3.6, 3.6), cartBase * CFrame.new(wheel * 4 - 2.4, 1.5, -3) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(20), 0), "WoodDark", {
			canCollide = false,
		})
		hoop.Color = Color3.fromRGB(110, 86, 60)
	end
	local mast = make(model, "CaravanMast", Vector3.new(0.8, 14, 0.8), cartBase * CFrame.new(6, 2.4, 4) * CFrame.Angles(0, 0, math.rad(64)), "Wood", Color3.fromRGB(120, 94, 64))
	make(model, "CaravanCloth", Vector3.new(6, 0.4, 4), mast.CFrame * CFrame.new(0, 3.2, 0), "Cloth", Color3.fromRGB(196, 168, 122), {
		canCollide = false,
	})
	make(model, "CargoCrate", Vector3.new(4.4, 3.4, 4.4), cartBase * CFrame.new(-8, 1.7, -3) * CFrame.Angles(0, 0.5, 0), "WoodPlanks", Color3.fromRGB(158, 120, 84))
	make(model, "CrateBand", Vector3.new(4.8, 0.5, 4.8), cartBase * CFrame.new(-8, 3.2, -3) * CFrame.Angles(0, 0.5, 0), "MetalDark", Color3.fromRGB(92, 82, 70), {
		canCollide = false,
	})
end

groundDetail.frostline = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	-- Snow drifts and bare rock where the wind scours the ground.
	for index = 1, 10 do
		local angle = random() * math.pi * 2
		local radius = 100 + random() * 220
		local drift = BuildKit.ball(model, "SnowDrift", Vector3.new(40 + random() * 60, 4 + random() * 5, 24 + random() * 30), origin * CFrame.new(math.cos(angle) * radius, 0.4, math.sin(angle) * radius) * CFrame.Angles(0, angle, 0), "Snow", {
			canCollide = false,
		})
		drift.Color = Color3.fromRGB(238, 245, 252)
	end
	for index = 1, 7 do
		local angle = random() * math.pi * 2
		local radius = 90 + random() * 250
		local size = Vector3.new(9 + random() * 10, 5 + random() * 7, 7 + random() * 9)
		seated(model, "BareRock", size, origin, math.cos(angle) * radius, math.sin(angle) * radius, "StoneDark", theme.ridge.dark, angle, {
			canCollide = true,
		})
	end
	-- Ice crags: clear shards that catch the cold light.
	for index = 1, 14 do
		local angle = random() * math.pi * 2
		local radius = 70 + random() * 270
		local height = 4 + random() * 9
		local shard = make(model, "IceCrag", Vector3.new(2 + random() * 2, height, 1.6 + random() * 2), origin * CFrame.new(math.cos(angle) * radius, height * 0.5, math.sin(angle) * radius) * CFrame.Angles(math.rad(random() * 18 - 9), angle, math.rad(random() * 22 - 11)), "Ice", {
			canCollide = false,
		})
		shard.Color = Color3.fromRGB(196, 226, 244)
		shard.Transparency = 0.15
	end
	-- Frozen masts: a pole in a snow mound with an ice cap.
	for index = 1, 5 do
		local angle = index * 1.25
		local radius = 150 + (index % 3) * 60
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		seated(model, "MastMound", Vector3.new(6, 1.6, 6), origin, x, z, "Snow", Color3.fromRGB(232, 240, 246))
		make(model, "FrozenMast", Vector3.new(0.8, 16, 0.8), origin * CFrame.new(x, 8, z), "Metal", Color3.fromRGB(142, 156, 170), {
			reflectance = 0.2,
		})
		local cap = make(model, "MastIceCap", Vector3.new(1.6, 2.4, 1.6), origin * CFrame.new(x, 17, z) * CFrame.Angles(0, 0.6, 0), "Ice", Color3.fromRGB(204, 232, 246), {
			canCollide = false,
		})
		cap.Transparency = 0.1
	end
	-- Research crate stack left by the survey team.
	local crate = origin * CFrame.new(150, 0, 60)
	make(model, "SupplyCrate", Vector3.new(4, 3, 3.4), crate * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0.3, 0), "WoodPlanks", Color3.fromRGB(158, 138, 110))
	make(model, "SupplyCrateTop", Vector3.new(3.4, 2.4, 3), crate * CFrame.new(0.4, 3.8, 0.2) * CFrame.Angles(0, -0.2, 0), "Metal", Color3.fromRGB(126, 146, 164), {
		reflectance = 0.15,
	})
	make(model, "CrateLamp", Vector3.new(1, 1, 1), crate * CFrame.new(0, 5.6, 0), "NeonTeal", Color3.fromRGB(160, 228, 244), {
		canCollide = false,
	})
end

groundDetail.overgrown = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	-- Jungle floor: low mounds, leaf litter patches and ferns.
	for index = 1, 12 do
		local angle = random() * math.pi * 2
		local radius = 80 + random() * 240
		local mound = BuildKit.ball(model, "JungleMound", Vector3.new(36 + random() * 40, 4 + random() * 4, 26 + random() * 28), origin * CFrame.new(math.cos(angle) * radius, 0.2, math.sin(angle) * radius) * CFrame.Angles(0, angle, 0), "Grass", {
			canCollide = false,
		})
		mound.Color = Color3.fromRGB(74, 106, 62)
	end
	for index = 1, 10 do
		local angle = random() * math.pi * 2
		local radius = 60 + random() * 280
		seated(model, "Litter", Vector3.new(6 + random() * 8, 0.3, 5 + random() * 8), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Dirt", Color3.fromRGB(104, 86, 62), angle, {
			canCollide = false,
		})
	end
	-- Roots that break out of the ground and arch over a fallen log.
	for index = 1, 8 do
		local angle = random() * math.pi * 2
		local radius = 90 + random() * 240
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local root = make(model, "Root", Vector3.new(1.4, 8 + random() * 8, 1.4), origin * CFrame.new(x, 3, z) * CFrame.Angles(math.rad(34 + random() * 20), angle, 0), "WoodDark", Color3.fromRGB(88, 70, 48))
		root.CanCollide = false
		root.Name = "Root"
	end
	local log = make(model, "FallenLog", Vector3.new(20, 3.6, 3.6), origin * CFrame.new(120, 1.8, -70) * CFrame.Angles(0, 0.8, 0), "Wood", Color3.fromRGB(108, 84, 58))
	BuildKit.cylinder(model, "LogEnd", Vector3.new(3.4, 3.6, 3.6), log.CFrame * CFrame.new(10, 0, 0) * CFrame.Angles(0, 0, math.rad(90)), "WoodDark", {
		canCollide = false,
	})
	for index = 1, 4 do
		local offset = (index - 2.5) * 4
		make(model, "LogMoss", Vector3.new(3, 0.5, 2), log.CFrame * CFrame.new(offset, 2, 0), "Grass", Color3.fromRGB(96, 132, 74), {
			canCollide = false,
		})
	end
	-- Fallen statue: a plinth with the body, head and a broken arm on the floor.
	local statue = origin * CFrame.new(-140, 0, -40)
	seated(model, "StatuePlinth", Vector3.new(10, 2.4, 10), origin, -140, -40, "StoneDark", theme.ridge.dark)
	make(model, "StatueBody", Vector3.new(6, 2.6, 14), statue * CFrame.new(0, 3.4, 0) * CFrame.Angles(math.rad(78), math.rad(14), 0), "Stone", Color3.fromRGB(150, 150, 138))
	make(model, "StatueHead", Vector3.new(3.4, 3.4, 3.4), statue * CFrame.new(0.4, 1.8, -9) * CFrame.Angles(math.rad(30), math.rad(40), math.rad(15)), "Stone", Color3.fromRGB(158, 156, 144))
	make(model, "StatueArm", Vector3.new(2.2, 2.2, 7), statue * CFrame.new(3.6, 1.1, 5) * CFrame.Angles(0, math.rad(34), math.rad(6)), "Stone", Color3.fromRGB(146, 146, 134))
	make(model, "StatueMoss", Vector3.new(4, 0.4, 5), statue * CFrame.new(-0.4, 4.8, 2), "Grass", Color3.fromRGB(92, 128, 70), {
		canCollide = false,
	})

	-- Light shafts: tall, very faint cones under the canopy gaps.
	for index = 1, 4 do
		local angle = index * 1.5
		local radius = 140 + index * 20
		local shaft = make(model, "LightShaft", Vector3.new(10, 60, 10), origin * CFrame.new(math.cos(angle) * radius, 30, math.sin(angle) * radius) * CFrame.Angles(math.rad(6), angle, math.rad(4)), "Glass", Color3.fromRGB(226, 240, 168), {
			canCollide = false,
			canQuery = false,
			castShadow = false,
		})
		shaft.Transparency = 0.84
	end
end

groundDetail.voltic = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	-- Black rock shelves over the basin floor.
	for index = 1, 10 do
		local angle = random() * math.pi * 2
		local radius = 70 + random() * 260
		local size = Vector3.new(12 + random() * 18, 3 + random() * 5, 8 + random() * 14)
		seated(model, "BlackShelf", size, origin, math.cos(angle) * radius, math.sin(angle) * radius, "Basalt", Color3.fromRGB(48, 42, 44), angle + 0.3, {
			canCollide = true,
		})
	end
	-- Glowing lava cracks: thin Neon seams that follow the ground.
	for index = 1, 26 do
		local angle = random() * math.pi * 2
		local radius = 50 + random() * 290
		local crack = seated(model, "LavaCrack", Vector3.new(2 + random() * 8, 0.24, 0.6 + random() * 0.8), origin, math.cos(angle) * radius, math.sin(angle) * radius, "NeonAmber", glowOf(def), random() * math.pi, {
			canCollide = false,
			canQuery = false,
			castShadow = false,
		})
		if crack then
			crack.Transparency = 0.05
		end
	end
	-- Metal pylons: a lattice mast with a warm lamp.
	for index = 1, 6 do
		local angle = index * 1.05
		local radius = 120 + (index % 4) * 55
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		seated(model, "PylonFoot", Vector3.new(5, 1.2, 5), origin, x, z, "MetalDark", Color3.fromRGB(54, 48, 50))
		for leg = 1, 3 do
			local legAngle = leg * 2.09
			make(model, "PylonLeg", Vector3.new(0.7, 20, 0.7), origin * CFrame.new(x + math.cos(legAngle) * 1.6, 10, z + math.sin(legAngle) * 1.6) * CFrame.Angles(0, 0, math.rad(math.cos(legAngle) * 4)), "Metal", Color3.fromRGB(112, 104, 100), {
				reflectance = 0.25,
			})
		end
		make(model, "PylonRing", Vector3.new(4.4, 0.5, 4.4), origin * CFrame.new(x, 16, z), "MetalDark", Color3.fromRGB(70, 62, 62), {
			canCollide = false,
		})
		make(model, "PylonLamp", Vector3.new(1.4, 1.4, 1.4), origin * CFrame.new(x, 20.6, z), "NeonAmber", glowOf(def), {
			canCollide = false,
		})
	end
	-- Vent steam: a low cone with a puff column.
	for index = 1, 5 do
		local angle = random() * math.pi * 2
		local radius = 100 + random() * 220
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		seated(model, "SteamVent", Vector3.new(6, 2, 6), origin, x, z, "Basalt", Color3.fromRGB(40, 34, 36))
		for puff = 1, 4 do
			local size = 8 - puff
			local chunk = make(model, "SteamPuff", Vector3.new(size, size * 0.7, size), origin * CFrame.new(x, 4 + puff * 4, z) * CFrame.Angles(0, angle + puff, 0), "Glass", Color3.fromRGB(232, 228, 224), {
				canCollide = false,
				canQuery = false,
				castShadow = false,
			})
			chunk.Transparency = 0.6 + puff * 0.06
			chunk:SetAttribute("ArtFloating", true)
		end
	end
end

groundDetail.astral = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	-- Dark ground plates split by pale seams.
	for index = 1, 9 do
		local angle = random() * math.pi * 2
		local radius = 80 + random() * 250
		local size = Vector3.new(14 + random() * 16, 2.4 + random() * 3, 10 + random() * 14)
		seated(model, "DarkPlate", size, origin, math.cos(angle) * radius, math.sin(angle) * radius, "StoneDark", theme.ridge.dark, angle, {
			canCollide = true,
		})
	end
	-- Floating stones: deliberate, and flagged so the art check allows them.
	for index = 1, 16 do
		local angle = random() * math.pi * 2
		local radius = 60 + random() * 280
		local size = 2 + random() * 4
		local height = 7 + random() * 16
		local stone = make(model, "FloatingStone", Vector3.new(size, size * (0.6 + random()), size), origin * CFrame.new(math.cos(angle) * radius, height, math.sin(angle) * radius) * CFrame.Angles(random(), angle, random()), "Rock", theme.ridge.color, {
			canCollide = false,
			canQuery = false,
		})
		stone:SetAttribute("ArtFloating", true)
		local stoneGlow = make(model, "StoneGlow", Vector3.new(0.6, 0.6, 0.6), stone.CFrame * CFrame.new(0, -size * 0.6, 0), "NeonTeal", glowOf(def), {
			canCollide = false,
			canQuery = false,
			castShadow = false,
		})
		stoneGlow:SetAttribute("ArtFloating", true)
	end
	-- Glowing crystal clusters: a base rock with three Neon blades.
	for index = 1, 14 do
		local angle = random() * math.pi * 2
		local radius = 55 + random() * 285
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		seated(model, "CrystalBase", Vector3.new(3.4, 1.2, 3.4), origin, x, z, "StoneDark", theme.ridge.dark)
		for blade = 1, 3 do
			local height = 2.6 + random() * 3.4
			make(model, "CrystalBlade", Vector3.new(0.9, height, 0.9), origin * CFrame.new(x + math.cos(blade * 2.1) * 0.9, 1.2 + height * 0.5, z + math.sin(blade * 2.1) * 0.9) * CFrame.Angles(math.rad(random() * 16 - 8), blade * 2.1, math.rad(random() * 18 - 9)), "NeonTeal", glowOf(def), {
				canCollide = false,
			})
		end
	end
	-- Star field: tiny Neon points high above the crater, flagged as floaters.
	local stars = Instance.new("Part")
	stars.Name = "StarField"
	stars.Size = Vector3.new(0.3, 0.3, 0.3)
	stars.CFrame = origin * CFrame.new(0, 180, 0)
	stars.Color = Color3.fromRGB(240, 236, 255)
	stars.Material = Enum.Material.Neon
	stars.Anchored = true
	stars.CanCollide = false
	stars.CanQuery = false
	stars.CastShadow = false
	stars.Transparency = 1
	stars.Parent = model
	for index = 1, 36 do
		local angle = random() * math.pi * 2
		local radius = 120 + random() * 420
		local star = Instance.new("Part")
		star.Name = "Star"
		star.Size = Vector3.new(1, 1, 1)
		star.CFrame = origin * CFrame.new(math.cos(angle) * radius, 150 + random() * 90, math.sin(angle) * radius)
		star.Color = Color3.fromRGB(238, 234, 255)
		star.Material = Enum.Material.Neon
		star.Anchored = true
		star.CanCollide = false
		star.CanQuery = false
		star.CastShadow = false
		star.Parent = model
		star:SetAttribute("ArtFloating", true)
	end
end

-- ===== Border ridge =======================================================
local function buildRidge(model, def, theme, origin)
	local half = def.size.X * 0.5 - 46
	local segments = 44
	local gate = def.gate or { x = 0, z = half }
	for index = 0, segments - 1 do
		local angle = (index / segments) * math.pi * 2
		local x = math.cos(angle) * half
		local z = math.sin(angle) * half
		-- Leave the gate mouth open so the return gate reads from the region.
		local gateGap = math.abs(x - gate.x) < 26 and z > half * 0.55
		if not gateGap then
			local height = 13 + ((index * 7) % 9)
			local width = 26
			seated(model, "RidgeRock", Vector3.new(width, height, 16), origin, x, z, theme.ridge.key, theme.ridge.color, -angle + math.pi * 0.5, {
				canCollide = true,
			})
			local backHeight = height * 0.62
			seated(model, "RidgeBack", Vector3.new(width * 0.9, backHeight, 12), origin, x + math.cos(angle) * 14, z + math.sin(angle) * 14, theme.ridge.key, theme.ridge.dark, -angle + math.pi * 0.5, {
				canCollide = true,
			})
		end
	end
end

-- ===== Route ==============================================================
local function pathSlabs(model, def, theme, origin, fromX, fromZ, toX, toZ, name)
	local dx, dz = toX - fromX, toZ - fromZ
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance < 1 then
		return
	end
	local yaw = math.atan2(dx, dz)
	local step = 8
	local count = math.floor(distance / step)
	for index = 0, count do
		local t = index / math.max(1, count)
		local x = fromX + dx * t
		local z = fromZ + dz * t
		local slab = seated(model, name, Vector3.new(5.6, 0.34, 3.6), origin, x, z, theme.path.key, theme.path.color, yaw, {
			canCollide = false,
			castShadow = false,
		})
		if slab then
			slab.CanQuery = false
		end
	end
	-- Route posts: a short metal stake with a white top every 48 studs.
	for index = 1, math.floor(distance / 48) do
		local t = index / math.max(1, math.floor(distance / 48) + 1)
		local x = fromX + dx * t + math.cos(yaw) * 4
		local z = fromZ + dz * t - math.sin(yaw) * 4
		seated(model, "RoutePost", Vector3.new(0.4, 3.2, 0.4), origin, x, z, "Metal", Color3.fromRGB(126, 132, 140))
		make(model, "RouteCap", Vector3.new(0.8, 0.8, 0.8), origin * CFrame.new(x, 3.2, z), theme.path.key, Color3.fromRGB(246, 240, 224), {
			canCollide = false,
		})
	end
end

local function buildRoutes(model, def, theme, origin)
	local spawn = def.spawnLocal or { x = 0, z = 200 }
	local gate = def.gate or { x = 0, z = 240 }
	local landmarks = def.landmarks or {}
	pathSlabs(model, def, theme, origin, spawn.x, spawn.z, gate.x, gate.z, "RouteSlab")
	for _, landmark in ipairs(landmarks) do
		pathSlabs(model, def, theme, origin, spawn.x, spawn.z, landmark.x, landmark.z, "RouteSlab")
	end
	-- Link the landmarks in order so the five of them form one loop.
	for index = 1, #landmarks do
		local a = landmarks[index]
		local b = landmarks[index % #landmarks + 1]
		pathSlabs(model, def, theme, origin, a.x, a.z, b.x, b.z, "LoopSlab")
	end
end

-- ===== Spawn pad and return gate ==========================================
local function buildSpawnPad(model, def, theme, origin)
	local spawn = def.spawnLocal or { x = 0, z = 200 }
	local base = origin * CFrame.new(spawn.x, 0, spawn.z)
	local pad = BuildKit.cylinder(model, "SpawnPad", Vector3.new(1.2, 17, 17), base * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), "Metal", {
		reflectance = 0.2,
	})
	pad.Color = def.palette.dark
	local ring = make(model, "SpawnRing", Vector3.new(9, 0.5, 9), base * CFrame.new(0, 1.24, 0), theme.accent, def.palette.glow, {
		canCollide = false,
	})
	ring.Shape = Enum.PartType.Cylinder
	ring.CFrame = base * CFrame.new(0, 1.24, 0) * CFrame.Angles(0, 0, math.rad(90))
	ring.Size = Vector3.new(0.5, 9, 9)
	for corner = 1, 4 do
		local angle = corner * 1.5708 + 0.7854
		seated(model, "PadStone", Vector3.new(3, 2.4, 3), origin, spawn.x + math.cos(angle) * 7, spawn.z + math.sin(angle) * 7, theme.ridge.key, theme.ridge.dark, angle)
	end
	-- Signboard on two posts, facing the pad from the north.
	local signX = spawn.x + 9
	local signZ = spawn.z + 3
	seated(model, "SignPostA", Vector3.new(0.5, 7, 0.5), origin, signX - 2.6, signZ, "MetalDark", Color3.fromRGB(64, 68, 74))
	seated(model, "SignPostB", Vector3.new(0.5, 7, 0.5), origin, signX + 2.6, signZ, "MetalDark", Color3.fromRGB(64, 68, 74))
	local board = make(model, "SpawnSign", Vector3.new(7.4, 4.4, 0.5), origin * CFrame.new(signX, 6.4, signZ) * CFrame.Angles(0, math.rad(180), 0), "WoodPlanks", def.palette.dark)
	BuildKit.signFace(board, Enum.NormalId.Front, string.upper(def.name) .. "\nSPAWN", { color = def.palette.glow })
	BuildKit.light(board, def.palette.glow, 0.8, 14, false)
	label(model, origin, "SpawnLabel", spawn.x, 8.6, spawn.z - 1, string.upper(def.name), "SPAWN", "landmark", 20)
	return pad
end

local function buildReturnGate(model, def, theme, origin)
	local gate = def.gate or { x = 0, z = 240 }
	local base = origin * CFrame.new(gate.x, 0, gate.z)
	seated(model, "GateStep", Vector3.new(15, 1, 9), origin, gate.x, gate.z, theme.ridge.key, theme.ridge.dark)
	seated(model, "GatePostA", Vector3.new(1.8, 13, 1.8), origin, gate.x - 6, gate.z, "Metal", Color3.fromRGB(126, 132, 140), 0, {
		reflectance = 0.3,
	})
	seated(model, "GatePostB", Vector3.new(1.8, 13, 1.8), origin, gate.x + 6, gate.z, "Metal", Color3.fromRGB(126, 132, 140), 0, {
		reflectance = 0.3,
	})
	make(model, "GateBrace", Vector3.new(15, 1, 1), base * CFrame.new(0, 13, 0), "MetalDark", Color3.fromRGB(74, 80, 88))
	local beam = make(model, "GateBeam", Vector3.new(11, 1.4, 1.4), base * CFrame.new(0, 10.6, 0), theme.accent, def.palette.glow, {
		canCollide = false,
	})
	BuildKit.light(beam, def.palette.glow, 1.4, 22, false)
	local board = make(model, "GateSign", Vector3.new(9, 3.4, 0.4), base * CFrame.new(0, 15.4, 0) * CFrame.Angles(0, math.rad(180), 0), "WoodPlanks", def.palette.dark)
	BuildKit.signFace(board, Enum.NormalId.Front, "RETURN TO OUTPOST", { color = def.palette.glow })
	label(model, origin, "GateLabel", gate.x, 17.6, gate.z, "RETURN GATE", "TRAVEL", "landmark", 24)
	return beam
end

-- ===== Landmarks and site groups ==========================================
local function buildLandmarks(model, def, theme, origin, result)
	for index, landmark in ipairs(def.landmarks or {}) do
		local base = origin * CFrame.new(landmark.x, 0, landmark.z)
		local gatePart = LandmarkKit.Build(model, def, landmark, base)
		if landmark.kind == "maze" and gatePart then
			result.shortcutGate = gatePart
		end
		local height = (landmark.kind == "maze") and 16 or math.min(18, 8 + (landmark.scale or 20) * 0.12)
		label(model, origin, "LandmarkLabel" .. index, landmark.x, height, landmark.z, landmark.label or landmark.kind, "LANDMARK", "landmark", 22)
	end
end

-- Twenty sites become five named groups. One sign per group, placed on the
-- group's centre of mass, and every group sits near one of the landmarks.
local function buildSiteGroups(model, def, theme, origin, sites)
	if not sites or #sites == 0 then
		return
	end
	local groups = {}
	for _, landmark in ipairs(def.landmarks or {}) do
		table.insert(groups, { landmark = landmark, sites = {} })
	end
	if #groups == 0 then
		return
	end
	for _, site in ipairs(sites) do
		local best, bestDistance = groups[1], math.huge
		for _, group in ipairs(groups) do
			local dx = site.x - group.landmark.x
			local dz = site.z - group.landmark.z
			local distance = dx * dx + dz * dz
			if distance < bestDistance then
				best, bestDistance = group, distance
			end
		end
		table.insert(best.sites, site)
	end
	for index, group in ipairs(groups) do
		if #group.sites > 0 then
			local sumX, sumZ = 0, 0
			for _, site in ipairs(group.sites) do
				sumX = sumX + site.x
				sumZ = sumZ + site.z
			end
			local x = sumX / #group.sites
			local z = sumZ / #group.sites
			-- Keep the group sign clear of the landmark's own label.
			local dx = x - group.landmark.x
			local dz = z - group.landmark.z
			local distance = math.sqrt(dx * dx + dz * dz)
			if distance < 18 then
				if distance < 0.1 then
					dx, dz, distance = 1, 0, 1
				end
				x = group.landmark.x + (dx / distance) * 18
				z = group.landmark.z + (dz / distance) * 18
			end
			seated(model, "SiteGroupPost", Vector3.new(0.5, 8, 0.5), origin, x + 2.5, z, "MetalDark", Color3.fromRGB(66, 70, 76))
			local board = make(model, "SiteGroupSign", Vector3.new(5.6, 2.6, 0.4), origin * CFrame.new(x + 2.5, 8.4, z) * CFrame.Angles(0, math.rad(-90), 0), "WoodPlanks", def.palette.dark)
			BuildKit.signFace(board, Enum.NormalId.Front, tostring(#group.sites) .. " SITES", { color = def.palette.glow })
			label(model, origin, "SitesLabel" .. index, x, 11.4, z, string.upper((group.landmark.label or "SITES")), tostring(#group.sites) .. " SITES", "landmark", 20)
		end
	end
end

-- ===== Ambient particles ==================================================
local function ambient(model, def, origin)
	local effects = {
		desert = { name = "Dust", y = 4, rate = 6, color = Color3.fromRGB(226, 202, 154), lifetime = { 3, 6 }, size = { 2, 5 }, texture = "rbxasset://textures/particles/smoke_main.dds" },
		frostline = { name = "Snow", y = 24, rate = 14, color = Color3.fromRGB(244, 250, 255), lifetime = { 4, 7 }, size = { 0.6, 1.4 }, texture = "rbxasset://textures/particles/sparkles_main.dds" },
		overgrown = { name = "Pollen", y = 8, rate = 5, color = Color3.fromRGB(214, 236, 150), lifetime = { 4, 8 }, size = { 0.6, 1.2 }, texture = "rbxasset://textures/particles/sparkles_main.dds" },
		voltic = { name = "Embers", y = 3, rate = 8, color = Color3.fromRGB(255, 176, 96), lifetime = { 2, 4 }, size = { 0.5, 1 }, texture = "rbxasset://textures/particles/sparkles_main.dds" },
		astral = { name = "Motes", y = 10, rate = 6, color = Color3.fromRGB(190, 236, 236), lifetime = { 5, 9 }, size = { 0.5, 1.1 }, texture = "rbxasset://textures/particles/sparkles_main.dds" },
	}
	local spec = effects[def.id]
	if not spec then
		return
	end
	pcall(function()
		local host = Instance.new("Part")
		host.Name = "Ambient" .. spec.name
		host.Size = Vector3.new(1, 1, 1)
		host.Transparency = 1
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CastShadow = false
		host.CFrame = origin * CFrame.new(0, spec.y, 0)
		host.Parent = model
		host:SetAttribute("ArtFloating", true)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = spec.name
		emitter.Texture = spec.texture
		emitter.Rate = spec.rate
		emitter.Lifetime = NumberRange.new(spec.lifetime[1], spec.lifetime[2])
		emitter.Speed = NumberRange.new(0.4, 1.4)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.size[1]), NumberSequenceKeypoint.new(1, spec.size[2]) })
		emitter.Color = ColorSequence.new(spec.color)
		emitter.Transparency = NumberSequence.new(0.45)
		emitter.LightEmission = 0.2
		emitter.LightInfluence = 0
		emitter.Parent = host
	end)
end

-- ===== Entry point ========================================================
function RegionArt.Build(model, def, sites)
	local theme = THEMES[def.id]
	if not theme then
		return {}
	end
	local center = def.center or Vector3.new(0, 0, 0)
	local origin = CFrame.new(center.X, center.Y, center.Z)
	local random = randomFor(def)
	local result = { labels = 0 }

	groundDetail[def.id](model, def, theme, origin, random)
	buildRidge(model, def, theme, origin)
	buildRoutes(model, def, theme, origin)
	buildSpawnPad(model, def, theme, origin)
	result.gate = buildReturnGate(model, def, theme, origin)
	buildLandmarks(model, def, theme, origin, result)
	ambient(model, def, origin)
	buildSiteGroups(model, def, theme, origin, sites)
	return result
end

return RegionArt
