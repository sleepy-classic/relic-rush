--!nocheck
-- RegionArt: the art pass for the five expansion regions. Each region gets a
-- readable identity from one screenshot: a textured ground built from tiles,
-- ridges and seams, its own ridge, route, shaped spawn gate, a return arch,
-- five landmarks and real clutter. Textures are real Material plus repeating
-- detail parts, so no surface is one flat plate. Parts only, no images.
local BuildKit = require(script.Parent.BuildKit)
local DetailKit = require(script.Parent.DetailKit)
local LandmarkKit = require(script.Parent.LandmarkKit)

local RegionArt = {}

-- One material and colour set per region. Keys are WorldPalette material keys.
local THEMES = {
	desert = {
		ground = { key = "Sand", color = Color3.fromRGB(212, 180, 126) },
		ridge = { key = "Sandstone", color = Color3.fromRGB(188, 150, 96), dark = Color3.fromRGB(148, 114, 70) },
		path = { key = "Sandstone", color = Color3.fromRGB(228, 202, 152) },
		accent = "NeonAmber",
		rim = Color3.fromRGB(255, 176, 96),
		prop = { key = "WoodPlanks", color = Color3.fromRGB(158, 120, 84) },
		stone = { key = "Sandstone", color = Color3.fromRGB(166, 132, 88) },
	},
	frostline = {
		ground = { key = "Snow", color = Color3.fromRGB(232, 240, 248) },
		ridge = { key = "Ice", color = Color3.fromRGB(184, 212, 232), dark = Color3.fromRGB(124, 156, 180) },
		path = { key = "Cobblestone", color = Color3.fromRGB(198, 214, 226) },
		accent = "NeonTeal",
		rim = Color3.fromRGB(150, 214, 255),
		prop = { key = "WoodPlanks", color = Color3.fromRGB(158, 138, 110) },
		stone = { key = "StoneDark", color = Color3.fromRGB(132, 148, 164) },
	},
	overgrown = {
		ground = { key = "Grass", color = Color3.fromRGB(82, 116, 70) },
		ridge = { key = "Rock", color = Color3.fromRGB(70, 92, 64), dark = Color3.fromRGB(50, 66, 48) },
		path = { key = "Cobblestone", color = Color3.fromRGB(128, 118, 90) },
		accent = "NeonTeal",
		rim = Color3.fromRGB(140, 240, 150),
		prop = { key = "WoodPlanks", color = Color3.fromRGB(124, 100, 72) },
		stone = { key = "Cobblestone", color = Color3.fromRGB(108, 112, 96) },
	},
	voltic = {
		ground = { key = "Basalt", color = Color3.fromRGB(58, 50, 52) },
		ridge = { key = "Basalt", color = Color3.fromRGB(44, 38, 40), dark = Color3.fromRGB(30, 26, 28) },
		path = { key = "Slate", color = Color3.fromRGB(54, 48, 50) },
		accent = "NeonAmber",
		rim = Color3.fromRGB(255, 110, 70),
		prop = { key = "Iron", color = Color3.fromRGB(112, 104, 100) },
		stone = { key = "Basalt", color = Color3.fromRGB(46, 40, 42) },
	},
	astral = {
		ground = { key = "Slate", color = Color3.fromRGB(54, 48, 64) },
		ridge = { key = "StoneDark", color = Color3.fromRGB(42, 38, 52), dark = Color3.fromRGB(30, 26, 38) },
		path = { key = "Slate", color = Color3.fromRGB(98, 90, 118) },
		accent = "NeonTeal",
		rim = Color3.fromRGB(190, 150, 255),
		prop = { key = "CrystalDark", color = Color3.fromRGB(120, 104, 152) },
		stone = { key = "Slate", color = Color3.fromRGB(48, 42, 58) },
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

local function shade(color, amount)
	return DetailKit.shade(color, amount)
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
	options = options or {}
	local lift = options.lift or 0
	local cframe = origin * CFrame.new(x, lift + size.Y * 0.5, z)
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

-- ===== Textured ground ====================================================
-- A base plate with a tiled surface over the play area. Every tile carries a
-- joint, a tint of its own and a real material, so the floor is not one plane.
local function groundPlate(model, def, theme, origin)
	return make(model, "GroundBase", Vector3.new(def.size.X - 40, 4, def.size.Z - 40), origin * CFrame.new(0, -2, 0), theme.ground.key, theme.ground.color)
end

local function tileField(model, theme, origin, opts)
	opts = opts or {}
	local color = opts.color or theme.ground.color
	return DetailKit.paving(model, origin, {
		width = opts.width or 364,
		depth = opts.depth or 364,
		x = opts.x or 0,
		z = opts.z or 0,
		slabX = opts.slabX or 28,
		slabZ = opts.slabZ or 28,
		joint = opts.joint or 0.55,
		y = opts.y or 0.15,
		key = opts.key or theme.ground.key,
		colors = { color, shade(color, 0.07), shade(color, -0.08), shade(color, 0.03) },
		seed = opts.seed or 101,
		name = opts.name or "GroundTile",
	})
end

local groundDetail = {}

groundDetail.desert = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	tileField(model, theme, origin, { key = "Sandstone", seed = 101 })
	-- Wind ripples: long low ridges across the sand, in rows.
	for row = 1, 9 do
		local z = -160 + row * 35
		for segment = 1, 3 do
			local x = -110 + segment * 78 + (random() - 0.5) * 18
			local ridge = seated(model, "GroundRipple", Vector3.new(52, 0.7, 3.2), origin, x, z + (random() - 0.5) * 7, "Sandstone", shade(theme.ground.color, 0.09), math.rad(random() * 12 - 6), {
				canCollide = false,
				castShadow = false,
			})
			ridge.CanQuery = false
		end
	end
	-- Hardpan plates where the sand has blown clear.
	for index = 1, 8 do
		local angle = random() * math.pi * 2
		local radius = 40 + random() * 150
		seated(model, "GroundHardpan", Vector3.new(16 + random() * 10, 0.35, 10 + random() * 8), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Sandstone", shade(theme.ridge.color, -0.1), random() * math.pi, {
			canCollide = false,
			castShadow = false,
		})
	end
	-- Stone ridge slabs breaking the surface.
	for index = 1, 7 do
		local angle = random() * math.pi * 2
		local radius = 60 + random() * 120
		seated(model, "GroundRidgeSlab", Vector3.new(8 + random() * 8, 0.8, 4 + random() * 4), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Sandstone", theme.ridge.dark, random() * math.pi)
	end
	for index = 1, 6 do
		local angle = random() * math.pi * 2
		local radius = 30 + random() * 150
		seated(model, "GroundCrack", Vector3.new(9 + random() * 8, 0.1, 0.5), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Sandstone", shade(theme.ridge.dark, -0.25), random() * math.pi, {
			canCollide = false,
			castShadow = false,
		})
	end
	-- Pale limestone pebbles catch the low sun and break the sand colour.
	for index = 1, 7 do
		local angle = random() * math.pi * 2
		local radius = 24 + random() * 150
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		for chip = 1, 3 do
			local size = 0.8 + random() * 1.2
			local pebble = BuildKit.ball(model, "GroundPebble", Vector3.new(size * 1.3, size * 0.7, size), origin * CFrame.new(x + (random() - 0.5) * 4, size * 0.3, z + (random() - 0.5) * 4) * CFrame.Angles(random(), random(), random()), "Limestone", {
				canCollide = false,
				castShadow = false,
			})
			pebble.Color = Color3.fromRGB(206, 190, 160)
			pebble.CanQuery = false
		end
	end
end

groundDetail.frostline = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	tileField(model, theme, origin, { key = "Snow", color = Color3.fromRGB(226, 236, 246), seed = 202 })
	-- Snow crust plates with a raised edge and a thin joint.
	for index = 1, 10 do
		local angle = random() * math.pi * 2
		local radius = 30 + random() * 150
		local plate = seated(model, "GroundCrust", Vector3.new(14 + random() * 12, 0.5, 10 + random() * 9), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Snow", Color3.fromRGB(240, 247, 253), random() * math.pi, {
			canCollide = false,
			castShadow = false,
		})
		plate.CanQuery = false
	end
	-- Ice sheets: clear, slightly scuffed.
	for index = 1, 8 do
		local angle = random() * math.pi * 2
		local radius = 46 + random() * 130
		local sheet = seated(model, "GroundIce", Vector3.new(16 + random() * 14, 0.3, 11 + random() * 10), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Ice", Color3.fromRGB(196, 226, 244), random() * math.pi, {
			canCollide = false,
			castShadow = false,
			transparency = 0.2,
		})
		sheet.CanQuery = false
	end
	-- Drift ridges.
	for index = 1, 8 do
		local angle = random() * math.pi * 2
		local radius = 70 + random() * 120
		local drift = BuildKit.ball(model, "GroundDrift", Vector3.new(30 + random() * 22, 3.4, 14 + random() * 8), origin * CFrame.new(math.cos(angle) * radius, 0.5, math.sin(angle) * radius) * CFrame.Angles(0, angle, 0), "Snow", {
			canCollide = false,
		})
		drift.Color = Color3.fromRGB(236, 244, 252)
	end
	for index = 1, 7 do
		local angle = random() * math.pi * 2
		local radius = 30 + random() * 150
		seated(model, "GroundCrack", Vector3.new(10 + random() * 8, 0.09, 0.45), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Ice", Color3.fromRGB(124, 156, 180), random() * math.pi, {
			canCollide = false,
			castShadow = false,
		})
	end
	-- Glassy shards of old ice sheet stand proud of the crust.
	for index = 1, 6 do
		local angle = random() * math.pi * 2
		local radius = 30 + random() * 140
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		for shard = 1, 2 do
			local height = 1.6 + random() * 2.4
			local piece = seated(model, "GroundShard", Vector3.new(1 + random(), height, 0.8 + random()), origin, x + shard * 1.4, z, "Glass", Color3.fromRGB(186, 222, 240), random() * math.pi, {
				canCollide = false,
				castShadow = false,
				transparency = 0.2,
			})
			piece.CanQuery = false
		end
	end
end

groundDetail.overgrown = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	tileField(model, theme, origin, { key = "Cobblestone", color = Color3.fromRGB(122, 130, 112), seed = 303 })
	-- Mossy flagstones: raised stones with green on them.
	for index = 1, 10 do
		local angle = random() * math.pi * 2
		local radius = 30 + random() * 140
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		seated(model, "GroundFlagstone", Vector3.new(11 + random() * 8, 0.45, 8 + random() * 6), origin, x, z, "Cobblestone", theme.stone.color, random() * math.pi, {
			castShadow = false,
		})
		local moss = seated(model, "GroundMoss", Vector3.new(7 + random() * 4, 0.16, 5 + random() * 3), origin, x + 1, z - 0.6, "Grass", Color3.fromRGB(92, 132, 72), random() * math.pi, {
			canCollide = false,
			castShadow = false,
		})
		moss.CanQuery = false
	end
	for index = 1, 9 do
		local angle = random() * math.pi * 2
		local radius = 24 + random() * 150
		local patch = seated(model, "GroundLitter", Vector3.new(7 + random() * 6, 0.18, 5 + random() * 5), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Dirt", Color3.fromRGB(104, 86, 62), random() * math.pi, {
			canCollide = false,
			castShadow = false,
		})
		patch.CanQuery = false
	end
	-- Roots that break out of the joints and run over the stones.
	for index = 1, 8 do
		local angle = random() * math.pi * 2
		local radius = 40 + random() * 140
		local root = make(model, "GroundRoot", Vector3.new(0.9, 0.5, 9 + random() * 7), origin * CFrame.new(math.cos(angle) * radius, 0.32, math.sin(angle) * radius) * CFrame.Angles(0, angle + random(), 0), "WoodDark", Color3.fromRGB(88, 70, 48), {
			canCollide = false,
			castShadow = false,
		})
		root.CanQuery = false
	end
	for index = 1, 6 do
		local angle = random() * math.pi * 2
		local radius = 40 + random() * 130
		local ball = seated(model, "GroundStone", Vector3.new(2.4, 1.2, 2), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Cobblestone", Color3.fromRGB(118, 122, 106), random() * math.pi, {
			canCollide = false,
		})
		ball.CanQuery = false
	end
end

groundDetail.voltic = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	tileField(model, theme, origin, { key = "Basalt", color = Color3.fromRGB(52, 46, 48), seed = 404 })
	-- Raised basalt plates, cracked apart.
	for index = 1, 10 do
		local angle = random() * math.pi * 2
		local radius = 28 + random() * 150
		seated(model, "GroundPlate", Vector3.new(12 + random() * 10, 0.6, 9 + random() * 8), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Basalt", theme.stone.color, random() * math.pi, {
			castShadow = false,
		})
	end
	-- Glowing seams along the joints between plates.
	for row = 1, 11 do
		local z = -150 + row * 27
		local length = 120 + random() * 120
		local x = (random() - 0.5) * 90
		local seam = seated(model, "GroundSeam", Vector3.new(length, 0.16, 0.55), origin, x, z, theme.accent, glowOf(def), math.rad(random() * 8 - 4), {
			canCollide = false,
			castShadow = false,
		})
		seam.CanQuery = false
	end
	-- Ash patches and small vents.
	for index = 1, 8 do
		local angle = random() * math.pi * 2
		local radius = 30 + random() * 140
		seated(model, "GroundAsh", Vector3.new(9 + random() * 7, 0.22, 7 + random() * 5), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Slate", Color3.fromRGB(38, 34, 36), random() * math.pi, {
			canCollide = false,
			castShadow = false,
		})
	end
	for index = 1, 5 do
		local angle = random() * math.pi * 2
		local radius = 50 + random() * 120
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		seated(model, "GroundVentRim", Vector3.new(4.4, 0.7, 4), origin, x, z, "Basalt", Color3.fromRGB(34, 30, 32), random())
		local mouth = seated(model, "GroundVent", Vector3.new(2.4, 0.3, 2.2), origin, x, z, "NeonAmber", glowOf(def), random(), {
			canCollide = false,
			castShadow = false,
		})
		mouth.CanQuery = false
	end
end

groundDetail.astral = function(model, def, theme, origin, random)
	groundPlate(model, def, theme, origin)
	tileField(model, theme, origin, { key = "Slate", color = Color3.fromRGB(50, 44, 60), seed = 505 })
	-- Dark rock plates split by pale seams.
	for index = 1, 9 do
		local angle = random() * math.pi * 2
		local radius = 30 + random() * 150
		seated(model, "GroundPlate", Vector3.new(13 + random() * 9, 0.55, 9 + random() * 7), origin, math.cos(angle) * radius, math.sin(angle) * radius, "StoneDark", theme.ridge.dark, random() * math.pi, {
			castShadow = false,
		})
	end
	for index = 1, 7 do
		local angle = random() * math.pi * 2
		local radius = 40 + random() * 140
		local seam = seated(model, "GroundSeam", Vector3.new(12 + random() * 10, 0.12, 0.5), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Limestone", Color3.fromRGB(150, 142, 176), random() * math.pi, {
			canCollide = false,
			castShadow = false,
		})
		seam.CanQuery = false
	end
	-- Crushed crystal dust: small bright chips caught in the rock.
	for index = 1, 26 do
		local angle = random() * math.pi * 2
		local radius = 20 + random() * 155
		local size = 0.5 + random() * 0.9
		local chip = BuildKit.ball(model, "GroundCrystalDust", Vector3.new(size, size * 0.7, size), origin * CFrame.new(math.cos(angle) * radius, 0.2, math.sin(angle) * radius) * CFrame.Angles(random(), random(), random()), "Glass", {
			canCollide = false,
			castShadow = false,
		})
		chip.Color = (index % 4 == 0) and glowOf(def) or Color3.fromRGB(178, 200, 214)
		chip.CanQuery = false
	end
	for index = 1, 8 do
		local angle = random() * math.pi * 2
		local radius = 40 + random() * 130
		local rock = seated(model, "GroundRock", Vector3.new(2.6, 1.4, 2.2), origin, math.cos(angle) * radius, math.sin(angle) * radius, "Slate", Color3.fromRGB(58, 52, 70), random() * math.pi, {
			canCollide = false,
		})
		rock.CanQuery = false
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
			-- A cap stone on every third segment so the skyline is not flat.
			if index % 3 == 0 then
				seated(model, "RidgeCap", Vector3.new(width * 0.6, 3, 12), origin, x, z, theme.ridge.key, theme.ridge.dark, -angle + 1.5708, {
					canCollide = true,
				})
			end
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
	-- Route posts: a short metal stake with a white cap every 48 studs.
	for index = 1, math.floor(distance / 48) do
		local t = index / math.max(1, math.floor(distance / 48) + 1)
		local x = fromX + dx * t + math.cos(yaw) * 4
		local z = fromZ + dz * t - math.sin(yaw) * 4
		seated(model, "RoutePost", Vector3.new(0.4, 3.2, 0.4), origin, x, z, "Metal", Color3.fromRGB(126, 132, 140))
		seated(model, "RouteCap", Vector3.new(0.8, 0.8, 0.8), origin, x, z, theme.path.key, Color3.fromRGB(246, 240, 224), 0, {
			canCollide = false,
			lift = 3.2,
		})
	end
end

local function routeSegments(def)
	local spawn = def.spawnLocal or { x = 0, z = 200 }
	local gate = def.gate or { x = 0, z = 240 }
	local landmarks = def.landmarks or {}
	local out = { { spawn.x, spawn.z, gate.x, gate.z } }
	for _, landmark in ipairs(landmarks) do
		table.insert(out, { spawn.x, spawn.z, landmark.x, landmark.z })
	end
	for index = 1, #landmarks do
		local a = landmarks[index]
		local b = landmarks[index % #landmarks + 1]
		table.insert(out, { a.x, a.z, b.x, b.z })
	end
	return out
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

	-- Paved apron and kerb around the pad.
	DetailKit.paving(model, origin, {
		width = 26,
		depth = 26,
		x = spawn.x,
		z = spawn.z,
		slabX = 4.4,
		slabZ = 3.4,
		joint = 0.25,
		y = 0.12,
		key = "Cobblestone",
		colors = { theme.stone.color, shade(theme.stone.color, 0.08), shade(theme.stone.color, -0.08) },
		seed = 61,
		name = "SpawnPaving",
	})
	DetailKit.kerb(model, "SpawnKerb", origin, spawn.x, spawn.z + 13, 26, 0, { key = theme.stone.key, color = theme.ridge.dark, height = 0.7, width = 0.9 })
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
	DetailKit.shadow(model, "SpawnShadow", base * CFrame.new(0, 0, 0), Vector3.new(20, 1, 20))
	for corner = 1, 4 do
		local angle = corner * 1.5708 + 0.7854
		seated(model, "PadStone", Vector3.new(3, 2.4, 3), origin, spawn.x + math.cos(angle) * 7, spawn.z + math.sin(angle) * 7, theme.ridge.key, theme.ridge.dark, angle)
		seated(model, "PadCap", Vector3.new(3.4, 0.4, 3.4), origin, spawn.x + math.cos(angle) * 7, spawn.z + math.sin(angle) * 7, "Limestone", theme.ridge.dark, angle, {
			lift = 2.4,
		})
	end

	-- Four pillars frame the pad, with a warm lamp on each corner pair.
	for corner = 1, 4 do
		local angle = corner * 1.5708
		local x = spawn.x + math.cos(angle) * 12
		local z = spawn.z + math.sin(angle) * 12
		DetailKit.pillar(model, "SpawnPillar", origin, x, z, 7, {
			key = theme.ridge.key,
			color = theme.ridge.dark,
			width = 1.8,
			lift = 0,
		})
		if corner % 2 == 1 then
			DetailKit.lamp(model, "SpawnLamp", origin, x + math.cos(angle) * 1.6, z + math.sin(angle) * 1.6, 0, 5.4, {
				lightColor = Color3.fromRGB(255, 214, 170),
				brightness = 1.4,
				range = 22,
				material = theme.accent,
				lensColor = def.palette.glow,
			})
		end
	end

	-- The arrival arch: the first thing the player sees, warm and lit.
	DetailKit.arch(model, "SpawnArch", origin, spawn.x, spawn.z - 14, 12, 13, {
		key = theme.ridge.key,
		color = theme.ridge.dark,
		depth = 2.8,
		lanternMaterial = theme.accent,
		lightColor = theme.rim,
		brightness = 1.8,
		range = 28,
	})

	-- Signboard on two posts, facing the pad from the north.
	local signX = spawn.x + 9
	local signZ = spawn.z + 3
	seated(model, "SignPostA", Vector3.new(0.5, 7, 0.5), origin, signX - 2.6, signZ, "MetalDark", Color3.fromRGB(64, 68, 74))
	seated(model, "SignPostB", Vector3.new(0.5, 7, 0.5), origin, signX + 2.6, signZ, "MetalDark", Color3.fromRGB(64, 68, 74))
	seated(model, "SignPostCapA", Vector3.new(0.8, 0.3, 0.8), origin, signX - 2.6, signZ, "Limestone", theme.ridge.dark, 0, { lift = 7 })
	seated(model, "SignPostCapB", Vector3.new(0.8, 0.3, 0.8), origin, signX + 2.6, signZ, "Limestone", theme.ridge.dark, 0, { lift = 7 })
	local board = make(model, "SpawnSign", Vector3.new(7.4, 4.4, 0.5), origin * CFrame.new(signX, 6.4, signZ) * CFrame.Angles(0, math.rad(180), 0), "WoodPlanks", def.palette.dark)
	BuildKit.signFace(board, Enum.NormalId.Front, string.upper(def.name) .. "\nSPAWN", { color = def.palette.glow })
	DetailKit.frame(model, "SpawnSignFrame", origin * CFrame.new(signX, 4.2, signZ) * CFrame.Angles(0, math.rad(180), 0), 7.4, 4.4, 0.45, 0.8, "Timber")
	seated(model, "SpawnSignCap", Vector3.new(8.6, 0.5, 1.4), origin, signX, signZ, "Slate", theme.ridge.dark, 0, { lift = 8.6 })

	-- Two banners flank the way in.
	DetailKit.banner(model, "SpawnBanner", origin, spawn.x - 7, spawn.z + 8, 0, 5, { color = def.palette.accent, height = 8, finialColor = theme.rim })
	DetailKit.banner(model, "SpawnBannerB", origin, spawn.x + 7, spawn.z + 8, 0, 5, { color = def.palette.accent, height = 8, finialColor = theme.rim })

	label(model, origin, "SpawnLabel", spawn.x, 9.6, spawn.z - 1, string.upper(def.name), "SPAWN", "landmark", 20)
	return pad
end

local function buildReturnGate(model, def, theme, origin)
	local gate = def.gate or { x = 0, z = 240 }
	local base = origin * CFrame.new(gate.x, 0, gate.z)
	DetailKit.paving(model, origin, {
		width = 20,
		depth = 12,
		x = gate.x,
		z = gate.z - 2,
		slabX = 4.6,
		slabZ = 3.2,
		joint = 0.24,
		y = 0.12,
		key = "Cobblestone",
		colors = { theme.path.color, shade(theme.path.color, -0.1), shade(theme.path.color, 0.06) },
		seed = 71,
		name = "GatePaving",
	})
	seated(model, "GateStep", Vector3.new(15, 1, 9), origin, gate.x, gate.z, theme.ridge.key, theme.ridge.dark)
	DetailKit.shadow(model, "GateShadow", base, Vector3.new(18, 1, 14))

	-- Two stone pillars with caps, a metal brace and the neon travel beam.
	for side = -1, 1, 2 do
		DetailKit.pillar(model, side < 0 and "GatePillarA" or "GatePillarB", origin, gate.x + side * 6.4, gate.z, 9.4, {
			key = "Limestone",
			color = theme.ridge.dark,
			width = 2.2,
		})
	end
	seated(model, "GateBrace", Vector3.new(14.4, 0.9, 1.2), origin, gate.x, gate.z, "MetalDark", Color3.fromRGB(74, 80, 88), 0, { lift = 9.6 })
	local beam = make(model, "GateBeam", Vector3.new(11, 1.2, 1.2), origin * CFrame.new(gate.x, 11.4, gate.z), theme.accent, def.palette.glow, {
		canCollide = false,
	})
	beam.CanQuery = false
	DetailKit.arch(model, "GateArch", origin, gate.x, gate.z - 4.5, 12, 15, {
		key = "Limestone",
		color = theme.ridge.dark,
		depth = 2.6,
		lanternMaterial = theme.accent,
		lightColor = theme.rim,
		brightness = 1.6,
		range = 26,
	})
	local board = make(model, "GateSign", Vector3.new(9, 3.4, 0.4), origin * CFrame.new(gate.x, 17, gate.z - 4.5) * CFrame.Angles(0, math.rad(180), 0), "WoodPlanks", def.palette.dark)
	BuildKit.signFace(board, Enum.NormalId.Front, "RETURN TO OUTPOST", { color = def.palette.glow })
	DetailKit.frame(model, "GateSignFrame", origin * CFrame.new(gate.x, 15.3, gate.z - 4.5) * CFrame.Angles(0, math.rad(180), 0), 9, 3.4, 0.4, 0.7, "MetalDark")
	seated(model, "GateSignCap", Vector3.new(10.4, 0.5, 1.3), origin, gate.x, gate.z - 4.5, "Slate", theme.ridge.dark, 0, { lift = 18.7 })

	-- Lantern brackets on the pillars.
	for side = -1, 1, 2 do
		local lamp = make(model, "GateLamp", Vector3.new(0.8, 0.8, 0.8), origin * CFrame.new(gate.x + side * 6.4, 12.8, gate.z - 1.1), theme.accent, def.palette.glow, {
			canCollide = false,
		})
		lamp.CanQuery = false
	end
	label(model, origin, "GateLabel", gate.x, 19.6, gate.z, "RETURN GATE", "TRAVEL", "landmark", 24)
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
		DetailKit.shadow(model, "LandmarkShadow" .. index, base, Vector3.new((landmark.scale or 20) * 1.4, 1, (landmark.scale or 20) * 1.4))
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

-- ===== Clutter ============================================================
-- Three to five kinds per region, at least 16 pieces, all off the route.
local function segmentDistance(px, pz, x1, z1, x2, z2)
	local dx, dz = x2 - x1, z2 - z1
	local lengthSquared = dx * dx + dz * dz
	local t = 0
	if lengthSquared > 0 then
		t = math.clamp(((px - x1) * dx + (pz - z1) * dz) / lengthSquared, 0, 1)
	end
	local cx, cz = x1 + dx * t, z1 + dz * t
	return math.sqrt((px - cx) * (px - cx) + (pz - cz) * (pz - cz))
end

local function offRoute(segments, x, z, clearance)
	for _, segment in ipairs(segments) do
		if segmentDistance(x, z, segment[1], segment[2], segment[3], segment[4]) < clearance then
			return false
		end
	end
	return true
end

local function clutterSpots(def, random, count)
	local half = math.max(120, def.size.X * 0.5 - 90)
	local segments = routeSegments(def)
	local spawn = def.spawnLocal or { x = 0, z = 200 }
	local spots = {}
	local attempts = 0
	while #spots < count and attempts < count * 60 do
		attempts = attempts + 1
		local angle = random() * math.pi * 2
		local radius = half * (0.3 + random() * 0.62)
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local ok = offRoute(segments, x, z, 18)
		if ok then
			for _, landmark in ipairs(def.landmarks or {}) do
				local dx, dz = x - landmark.x, z - landmark.z
				if dx * dx + dz * dz < 32 * 32 then
					ok = false
					break
				end
			end
		end
		if ok then
			local dx, dz = x - spawn.x, z - spawn.z
			if dx * dx + dz * dz < 48 * 48 then
				ok = false
			end
		end
		if ok then
			table.insert(spots, { x = x, z = z })
		end
	end
	return spots
end

-- One part of every piece is flagged as the piece root; every part carries the
-- kind name so the art check can count the kinds in a region.
local function tagNew(model, before, kind)
	local first = true
	for _, child in ipairs(model:GetChildren()) do
		if not before[child] then
			child:SetAttribute("ClutterKind", kind)
			if first and child:IsA("BasePart") then
				child:SetAttribute("ClutterPiece", true)
				first = false
			end
		end
	end
end

local function snapshot(model)
	local set = {}
	for _, child in ipairs(model:GetChildren()) do
		set[child] = true
	end
	return set
end

local props = {}

props.crates = function(model, base, x, z, seed, theme)
	DetailKit.crateStack(model, base, x, z, 2.2, seed, { key = theme.prop.key, color = theme.prop.color })
	DetailKit.rubble(model, "ClutterStone", base, x + 3.4, z + 2.2, seed + 5, { count = 2, radius = 3, key = theme.stone.key, color = theme.stone.color })
end

props.barrels = function(model, base, x, z, seed, theme)
	local cframe = base * CFrame.new(x, 0, z)
	DetailKit.barrel(model, cframe, 2.1, { key = "Wood", color = theme.prop.color })
	DetailKit.barrel(model, cframe * CFrame.new(2.4, 0, 0.6), 1.8, { key = "Wood", color = shade(theme.prop.color, -0.08) })
end

props.rope = function(model, base, x, z, seed, theme)
	local cframe = base * CFrame.new(x, 0, z)
	DetailKit.rope(model, cframe, 1.6)
	seated(model, "ClutterPost", Vector3.new(0.4, 3.4, 0.4), base, x + 1.8, z - 1.2, "Timber", theme.prop.color)
	DetailKit.crate(model, cframe * CFrame.new(-2.6, 0, 0.8), 1.6, { key = "WoodPlanks", color = theme.prop.color })
end

props.rubble = function(model, base, x, z, seed, theme)
	DetailKit.rubble(model, "ClutterRubble", base, x, z, seed, { count = 6, radius = 6, spread = 1.6, key = theme.stone.key, color = theme.stone.color })
	seated(model, "ClutterSlab", Vector3.new(3.4, 0.6, 2.6), base, x + 2, z - 2.4, theme.stone.key, theme.stone.color, seed * 0.7)
end

props.tripod = function(model, base, x, z, seed, theme)
	local cframe = base * CFrame.new(x, 0, z)
	for leg = 1, 3 do
		local angle = leg * 2.09
		local post = make(model, "ClutterTripodLeg", Vector3.new(0.24, 5.6, 0.24), cframe * CFrame.new(math.cos(angle) * 1.2, 2.75, math.sin(angle) * 1.2) * CFrame.Angles(math.rad(math.sin(angle) * 11), 0, math.rad(math.cos(angle) * 11)), "Iron", theme.stone.color)
		post.CanQuery = false
	end
	seated(model, "ClutterTripodHead", Vector3.new(1.3, 0.9, 1.3), base, x, z, "MetalDark", theme.stone.color, 0.4, { lift = 5.2 })
	local lens = seated(model, "ClutterLens", Vector3.new(0.7, 0.4, 0.7), base, x, z, theme.accent, Color3.fromRGB(150, 226, 236), 0, { lift = 6.0, canCollide = false })
	lens.CanQuery = false
end

props.iceStack = function(model, base, x, z, seed, theme)
	local cframe = base * CFrame.new(x, 0, z)
	seated(model, "ClutterIce", Vector3.new(3.2, 1.8, 2.6), base, x, z, "Ice", Color3.fromRGB(196, 226, 244), 0.3, { transparency = 0.15 })
	seated(model, "ClutterIce", Vector3.new(2.6, 1.4, 2.2), base, x + 0.4, z + 0.2, "Ice", Color3.fromRGB(204, 232, 246), -0.4, { lift = 1.8, transparency = 0.15 })
	seated(model, "ClutterIce", Vector3.new(2, 1.1, 1.8), base, x - 0.2, z, "Ice", Color3.fromRGB(214, 238, 250), 0.6, { lift = 3.2, transparency = 0.2 })
	DetailKit.crate(model, cframe * CFrame.new(3.4, 0, 1.2), 1.9, { key = "WoodPlanks", color = theme.prop.color })
end

props.trellis = function(model, base, x, z, seed, theme)
	local cframe = base * CFrame.new(x, 0, z)
	for side = -1, 1, 2 do
		seated(model, "ClutterTrellisPost", Vector3.new(0.4, 5, 0.4), base, x + side * 2.4, z, "Timber", theme.prop.color)
	end
	seated(model, "ClutterTrellisCross", Vector3.new(5.6, 0.35, 0.35), base, x, z, "Timber", theme.prop.color, 0, { lift = 4.6 })
	for index = 1, 3 do
		seated(model, "ClutterVine", Vector3.new(0.3, 3 + index * 0.4, 0.3), base, x - 1.6 + index * 1.4, z, "Grass", Color3.fromRGB(96, 140, 76), 0, { lift = 2.4, canCollide = false })
	end
	DetailKit.crate(model, cframe * CFrame.new(4.4, 0, 1.6), 1.8, { key = "WoodPlanks", color = theme.prop.color })
end

props.pipe = function(model, base, x, z, seed, theme)
	local cframe = base * CFrame.new(x, 0, z)
	for index = 1, 2 do
		local pipe = BuildKit.cylinder(model, "ClutterPipe", Vector3.new(9, 1.4, 1.4), cframe * CFrame.new(0, 0.8 + (index - 1) * 1.5, (index - 1) * 1.8) * CFrame.Angles(math.rad(90), 0, math.rad(90)), "Iron", {
			reflectance = 0.25,
		})
		pipe.Color = theme.prop.color
	end
	for _, offset in ipairs({ -3.2, 0, 3.2 }) do
		local flange = BuildKit.cylinder(model, "ClutterFlange", Vector3.new(0.4, 1.8, 1.8), cframe * CFrame.new(offset, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)), "MetalDark", {
			reflectance = 0.15,
		})
		flange.CanQuery = false
	end
	seated(model, "ClutterValve", Vector3.new(0.5, 0.5, 0.5), base, x + 4.6, z, "Copper", theme.prop.color, 0, { lift = 1.6 })
end

props.lamp = function(model, base, x, z, seed, theme)
	DetailKit.lamp(model, "ClutterLamp", base, x, z, 0, 5, {
		lightColor = theme.rim,
		brightness = 0.9,
		range = 16,
		material = theme.accent,
	})
	DetailKit.crate(model, (base * CFrame.new(x, 0, z)) * CFrame.new(-2.4, 0, 1.2), 1.8, { key = theme.prop.key, color = theme.prop.color })
end

props.cairn = function(model, base, x, z, seed, theme)
	local stack = { 3.2, 2.4, 1.6, 0.9 }
	local y = 0
	for index, width in ipairs(stack) do
		local rock = seated(model, "ClutterCairn", Vector3.new(width, width * 0.6, width * 0.85), base, x + (index % 2) * 0.2, z - (index % 2) * 0.2, "Slate", theme.stone.color, seed + index, { lift = y })
		rock.CanQuery = false
		y = y + width * 0.6
	end
	local glow = seated(model, "ClutterGlow", Vector3.new(0.6, 0.6, 0.6), base, x, z, "Glass", Color3.fromRGB(210, 200, 255), 0, { lift = y + 0.2, canCollide = false })
	glow.CanQuery = false
end

local CLUTTER = {
	desert = { "crates", "barrels", "rope", "tripod", "rubble" },
	frostline = { "crates", "barrels", "iceStack", "rope", "rubble" },
	overgrown = { "crates", "barrels", "rope", "trellis", "rubble" },
	voltic = { "crates", "barrels", "pipe", "rubble", "lamp" },
	astral = { "crates", "barrels", "rope", "rubble", "cairn" },
}

local function buildClutter(model, def, theme, origin, random)
	local kinds = CLUTTER[def.id]
	if not kinds then
		return
	end
	local spots = clutterSpots(def, random, 18)
	for index, spot in ipairs(spots) do
		local kind = kinds[(index - 1) % #kinds + 1]
		local build = props[kind]
		if build then
			local before = snapshot(model)
			build(model, origin, spot.x, spot.z, 1000 + index * 37, theme)
			tagNew(model, before, kind)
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

-- Every ground part carries the marker the art check counts, so the surface
-- texture rule is proved, not assumed.
local function markGround(model)
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") and string.sub(child.Name, 1, 6) == "Ground" then
			child:SetAttribute("GroundTexture", true)
		end
	end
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
	buildClutter(model, def, theme, origin, random)
	ambient(model, def, origin)
	buildSiteGroups(model, def, theme, origin, sites)
	markGround(model)
	return result
end

return RegionArt
