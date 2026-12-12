--!nocheck
-- LandmarkKit: one real structure per landmark kind for the five expansion
-- regions. Every piece is a part with a real material and the region palette,
-- and every piece rests on the ground at y = 0. Labels, lights, paths and the
-- ground itself belong to RegionArt. Only the maze returns a part: its
-- shortcut gate, which RegionBuilder records for the late unlock.
local BuildKit = require(script.Parent.BuildKit)

local LandmarkKit = {}

local function p(parent, name, size, cframe, key, options)
	return BuildKit.part(parent, name, size, cframe, key, options)
end

-- A part that stands on the ground plane: the bottom face sits at y = lift.
local function place(parent, name, size, base, x, z, key, color, options)
	options = options or {}
	local lift = options.lift or 0
	local cframe = base * CFrame.new(x, lift + size.Y * 0.5, z)
	if options.yaw then
		cframe = cframe * CFrame.Angles(0, math.rad(options.yaw), 0)
	end
	local part = p(parent, name, size, cframe, key, options)
	if color then
		part.Color = color
	end
	return part
end

-- A leaning piece. The lift keeps the lowest corner on the ground.
local function lean(parent, name, size, base, x, z, key, color, degrees, height, options)
	options = options or {}
	local radians = math.rad(degrees)
	local drop = math.abs(math.sin(radians)) * (height * 0.5 + size.X * 0.5)
	local cframe = base * CFrame.new(x, height * 0.5 + drop + 0.1, z) * CFrame.Angles(radians, 0, 0)
	local part = p(parent, name, size, cframe, key, options)
	if color then
		part.Color = color
	end
	return part
end

local function makeRandom(seed)
	local state = math.abs(math.floor(seed or 1)) % 2147483647
	if state <= 0 then
		state = state + 2147483646
	end
	return function()
		state = (16807 * state) % 2147483647
		return (state - 1) / 2147483646
	end
end

local function paletteOf(def)
	local palette = def and def.palette or {}
	return {
		base = palette.base or Color3.fromRGB(150, 140, 120),
		accent = palette.accent or Color3.fromRGB(190, 150, 90),
		dark = palette.dark or Color3.fromRGB(90, 84, 80),
		glow = palette.glow or Color3.fromRGB(240, 200, 120),
	}
end

-- Sandstone colonnade that has slumped into the sand.
local function ruin(model, def, landmark, base)
	local color = paletteOf(def)
	local random = makeRandom(landmark.x * 31 + landmark.z * 17)
	place(model, "RuinFloor", Vector3.new(24, 0.8, 20), base, 0, 0, "StoneDark", color.dark)
	place(model, "RuinStep", Vector3.new(28, 0.5, 24), base, 0, 0, "Sandstone", color.base, { lift = 0 })
	place(model, "RuinStepTop", Vector3.new(24, 0.5, 20), base, 0, 0, "Sandstone", color.base, { lift = 0.5 })
	for index = 1, 6 do
		local angle = math.rad(index * 60)
		local x = math.cos(angle) * 9.4
		local z = math.sin(angle) * 9.4
		local height = 6 + (index % 3) * 3
		place(model, "Pillar", Vector3.new(2.2, height, 2.2), base, x, z, "Sandstone", color.base, { lift = 0.8 })
		place(model, "PillarBase", Vector3.new(3.2, 0.7, 3.2), base, x, z, "StoneDark", color.dark, { lift = 0.8 })
		if index % 2 == 0 then
			place(model, "Capital", Vector3.new(3, 0.8, 3), base, x, z, "StoneDark", color.dark, { lift = 0.8 + height })
		end
	end
	-- Two pillars have fallen: one drum on the ground, one slumped lintel.
	local drum = place(model, "FallenDrum", Vector3.new(2.2, 5, 2.2), base, -13, 6, "Sandstone", color.base, { yaw = 34 })
	drum.CFrame = base * CFrame.new(-13, 1.1, 6) * CFrame.Angles(0, math.rad(34), math.rad(90))
	place(model, "SlumpedLintel", Vector3.new(11, 1.4, 2.4), base, 4, -10, "StoneDark", color.dark, { lift = 0.8, yaw = -12 })
	place(model, "Altar", Vector3.new(4, 1.6, 4), base, 0, 0, "Stone", color.dark, { lift = 1.3 })
	place(model, "AltarGlow", Vector3.new(2.2, 0.3, 2.2), base, 0, 0, "NeonAmber", color.glow, { lift = 2.9 })
	place(model, "SandDrift", Vector3.new(9, 2.4, 7), base, -6, 8, "Sandstone", color.base, { yaw = 18 })
	BuildKit.ball(model, "Drift", Vector3.new(12, 3.4, 9), base * CFrame.new(-5, 1.5, 8), "Sandstone", { canCollide = false }).Color = color.base
	for index = 1, 3 do
		place(model, "Rubble", Vector3.new(1.6, 1.1, 1.6), base, (random() * 16) - 8, (random() * 12) - 6, "Stone", color.dark, {
			yaw = random() * 60,
		})
	end
end

-- A dune ridge of soft sand with a glassy crust.
local function dune(model, def, landmark, base)
	local color = paletteOf(def)
	local scale = landmark.scale or 40
	-- Domes, not spheres: each one rests its lowest point on the ground.
	BuildKit.ball(model, "DuneA", Vector3.new(scale * 0.95, 15, scale * 0.62), base * CFrame.new(-6, 7.3, 4), "Sandstone", {
		canCollide = false,
	}).Color = color.base
	BuildKit.ball(model, "DuneB", Vector3.new(scale * 0.8, 18, scale * 0.5), base * CFrame.new(8, 8.8, -6), "Sandstone", {
		canCollide = false,
	}).Color = color.accent
	BuildKit.ball(model, "DuneC", Vector3.new(scale * 0.5, 9, scale * 0.4), base * CFrame.new(-14, 4.3, -10), "Sandstone", {
		canCollide = false,
	}).Color = color.base
	place(model, "DuneSpine", Vector3.new(scale * 0.7, 1.6, 4), base, 0, 0, "Sandstone", color.accent, { yaw = -8 })
	place(model, "GlassCrust", Vector3.new(scale * 0.34, 0.3, scale * 0.22), base, 2, 8, "Glass", color.glow, {
		transparency = 0.35,
		yaw = 12,
	})
	place(model, "DeadTrunk", Vector3.new(0.7, 7, 0.7), base, -18, -12, "WoodDark", color.dark, {})
	place(model, "DeadBranchA", Vector3.new(0.4, 4, 0.4), base, -20, -12, "WoodDark", color.dark, { yaw = 0 })
	place(model, "DeadBranchB", Vector3.new(0.35, 3.4, 0.35), base, -16.4, -12.6, "WoodDark", color.dark, {})
	for index = 1, 4 do
		place(model, "DuneRock", Vector3.new(2.4, 1.4, 2), base, -20 + index * 9, 12 + (index % 2) * 3, "Stone", color.dark, { yaw = index * 21 })
	end
end

-- A broken canyon wall with a walkable gap.
local function wall(model, def, landmark, base)
	local color = paletteOf(def)
	local width = landmark.scale or 26
	local span = width * 1.5
	for index = -1, 1 do
		local height = 9 + (index + 1) * 3
		local x = index * (span / 3 + 1.5)
		place(model, "CanyonWall", Vector3.new(span / 3, height, 6), base, x, 0, "Sandstone", color.base, { yaw = index * 4 })
		place(model, "WallCap", Vector3.new(span / 3 + 0.6, 0.6, 6.6), base, x, 0, "StoneDark", color.dark, { lift = height })
		if index ~= 0 then
			place(model, "WallFoot", Vector3.new(span / 3 + 1.2, 1.2, 7.4), base, x, 0, "Stone", color.dark)
		end
	end
	place(model, "CanyonFloor", Vector3.new(span + 14, 0.6, 16), base, 0, 0, "Sandstone", color.base)
	for index = 1, 4 do
		place(model, "Talus", Vector3.new(1.8 + index * 0.4, 1.2 + index * 0.3, 2), base, -span * 0.4 + index * 5, 6 + (index % 2) * 2, "Stone", color.dark, {
			yaw = index * 27,
		})
	end
	place(model, "CanyonShade", Vector3.new(span * 0.7, 0.2, 5), base, 0, -2, "StoneDark", color.dark, { lift = 0.6, transparency = 0.25 })
end

-- A survey tower: four legs, a platform, a mast and a lit cabin.
local function tower(model, def, landmark, base)
	local color = paletteOf(def)
	local scale = landmark.scale or 22
	local height = 16 + scale * 0.4
	local legSpread = math.min(6, scale * 0.28)
	place(model, "TowerPad", Vector3.new(legSpread * 2 + 5, 1, legSpread * 2 + 5), base, 0, 0, "StoneDark", color.dark)
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		place(model, "TowerLeg", Vector3.new(0.9, height, 0.9), base, corner[1] * legSpread, corner[2] * legSpread, "Metal", color.dark, {
			reflectance = 0.2,
			lift = 1,
		})
	end
	for level = 1, 2 do
		local y = 1 + level * (height / 3)
		place(model, "BraceX", Vector3.new(legSpread * 2, 0.4, 0.4), base, 0, -legSpread, "MetalDark", color.dark, { lift = y, reflectance = 0.15 })
		place(model, "BraceZ", Vector3.new(0.4, 0.4, legSpread * 2), base, legSpread, 0, "MetalDark", color.dark, { lift = y, reflectance = 0.15 })
	end
	place(model, "Platform", Vector3.new(legSpread * 2 + 2.4, 0.6, legSpread * 2 + 2.4), base, 0, 0, "Metal", color.dark, {
		lift = height,
		reflectance = 0.2,
	})
	place(model, "Cabin", Vector3.new(5, 4, 5), base, 0, 0, "MetalDark", color.base, { lift = height + 0.6, reflectance = 0.12 })
	place(model, "CabinRoof", Vector3.new(5.8, 0.5, 5.8), base, 0, 0, "Metal", color.accent, { lift = height + 4.6, reflectance = 0.25 })
	place(model, "CabinWindow", Vector3.new(3, 1.2, 0.3), base, 0, 2.55, "Glass", color.glow, {
		lift = height + 2.4,
		transparency = 0.25,
	})
	place(model, "Mast", Vector3.new(0.5, 10, 0.5), base, 1.6, -1.6, "Metal", color.dark, { lift = height + 4.6, reflectance = 0.25 })
	place(model, "MastLamp", Vector3.new(1.4, 1.4, 1.4), base, 1.6, -1.6, "NeonTeal", color.glow, { lift = height + 14.4 })
	place(model, "Ladder", Vector3.new(0.9, height, 0.2), base, -legSpread - 0.6, 0, "MetalDark", color.dark, { lift = 1 })
	for rung = 1, 5 do
		place(model, "Rung", Vector3.new(1.2, 0.16, 0.16), base, -legSpread - 0.6, 0, "Metal", color.dark, { lift = 2 + rung * 2 })
	end
	place(model, "ToolCrate", Vector3.new(2.2, 2, 2.2), base, legSpread * 0.4, legSpread + 2.6, "WoodPlanks", color.base, { yaw = 12 })
end

-- A ring of cache markers around a low casket or a crystal cluster.
local function field(model, def, landmark, base)
	local color = paletteOf(def)
	local scale = landmark.scale or 18
	local radius = math.max(10, scale * 0.7)
	local astral = def and def.id == "astral"
	for index = 1, 6 do
		local angle = math.rad(index * 60)
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		place(model, "FieldStone", Vector3.new(2.2, 3 + (index % 3), 1.6), base, x, z, "Slate", color.dark, { yaw = index * 37 })
		place(model, "FieldCap", Vector3.new(1, 0.4, 1), base, x, z, "NeonAmber", color.glow, { lift = 3 + (index % 3) })
	end
	place(model, "FieldFloor", Vector3.new(radius * 2, 0.3, radius * 2), base, 0, 0, "Slate", color.base)
	if astral then
		place(model, "CrystalCore", Vector3.new(3, 6, 3), base, 0, 0, "Crystal", color.glow, { lift = 0.3 })
		place(model, "CrystalShardA", Vector3.new(1.4, 4, 1.4), base, 2.6, 1.4, "Crystal", color.accent, { lift = 0.3, yaw = 20 })
		place(model, "CrystalShardB", Vector3.new(1.2, 3.2, 1.2), base, -2.4, -1.8, "Crystal", color.accent, { lift = 0.3, yaw = -24 })
	else
		place(model, "CacheChest", Vector3.new(5, 3.2, 4), base, 0, 0, "WoodPlanks", color.base)
		place(model, "CacheLid", Vector3.new(5.4, 0.5, 4.4), base, 0, 0, "Metal", color.accent, { lift = 3.2, yaw = 6, reflectance = 0.2 })
		place(model, "CacheBand", Vector3.new(5.2, 0.4, 0.4), base, 0, 0, "MetalDark", color.dark, { lift = 2.2 })
	end
	for index = 1, 3 do
		place(model, "LooseStone", Vector3.new(1.4, 0.9, 1.4), base, radius * 0.5 * math.cos(index), radius * 0.6, "Stone", color.dark, { yaw = index * 40 })
	end
end

-- A field of leaning ice shards.
local function spire(model, def, landmark, base)
	local color = paletteOf(def)
	local random = makeRandom(landmark.x * 13 + landmark.z * 29)
	local astral = def and def.id == "astral"
	local key = astral and "Slate" or "Crystal"
	place(model, "SpireBase", Vector3.new(landmark.scale * 0.9, 1.2, landmark.scale * 0.9), base, 0, 0, "StoneDark", color.dark)
	for index = 1, 6 do
		local angle = math.rad(index * 60 + 12)
		local radius = 5 + random() * (landmark.scale * 0.4)
		local height = 8 + random() * 12
		local width = 4 - index * 0.3
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local shard = place(model, "SpireShard", Vector3.new(width, height, width), base, x, z, key, color.base, {
			yaw = index * 27,
		})
		shard.CFrame = base * CFrame.new(x, height * 0.5 + 0.4, z) * CFrame.Angles(math.rad(4), math.rad(index * 27), math.rad(5))
		place(model, "SpireTip", Vector3.new(1.1, 2.2, 1.1), base, x, z, "NeonTeal", color.glow, { lift = height - 0.4 })
	end
	place(model, "SpireRock", Vector3.new(4, 2.4, 3.4), base, -landmark.scale * 0.4, landmark.scale * 0.35, "Rock", color.dark, { yaw = 24 })
	if not astral then
		place(model, "SnowBank", Vector3.new(7, 1.2, 5), base, landmark.scale * 0.35, -landmark.scale * 0.3, "Glass", color.base, {
			transparency = 0.35,
			yaw = -18,
		})
	end
end

-- A small hut: walls with a door gap, a metal roof, a mast and a lamp.
local function hut(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 18
	local span = math.max(12, size * 0.7)
	place(model, "HutFloor", Vector3.new(span + 2, 1, span + 2), base, 0, 0, "StoneDark", color.dark)
	place(model, "HutFloorTop", Vector3.new(span, 0.3, span), base, 0, 0, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallBack", Vector3.new(span, 7, 0.8), base, 0, -span * 0.5, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallLeft", Vector3.new(0.8, 7, span), base, -span * 0.5, 0, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallRight", Vector3.new(0.8, 7, span), base, span * 0.5, 0, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallFrontA", Vector3.new(span * 0.32, 7, 0.8), base, -span * 0.3, span * 0.5, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallFrontB", Vector3.new(span * 0.32, 7, 0.8), base, span * 0.3, span * 0.5, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutLintel", Vector3.new(span * 0.4, 0.9, 0.9), base, 0, span * 0.5, "Timber", color.dark, { lift = 6.4 })
	place(model, "HutRoof", Vector3.new(span + 3, 0.8, span + 3), base, 0, 0, "Metal", color.accent, { lift = 8, reflectance = 0.2 })
	place(model, "HutRoofRidge", Vector3.new(span + 3.6, 0.5, 1.2), base, 0, 0, "MetalDark", color.dark, { lift = 8.8, reflectance = 0.15 })
	place(model, "HutWindow", Vector3.new(0.3, 1.6, 2.4), base, -span * 0.5, -1.2, "Glass", color.glow, { lift = 3.4, transparency = 0.3 })
	place(model, "HutLamp", Vector3.new(1, 1, 1), base, 0, span * 0.5 + 0.7, "NeonAmber", color.glow, { lift = 6.4 })
	place(model, "HutMast", Vector3.new(0.35, 6, 0.35), base, span * 0.42, -span * 0.42, "Metal", color.dark, { lift = 8.8, reflectance = 0.25 })
	place(model, "HutMastArm", Vector3.new(2.4, 0.25, 0.25), base, span * 0.42 - 1, -span * 0.42, "MetalDark", color.dark, { lift = 14 })
	place(model, "HutCrate", Vector3.new(2.2, 2.2, 2.2), base, span * 0.5 + 2.4, span * 0.3, "WoodPlanks", color.base, { yaw = 14 })
	place(model, "HutBarrel", Vector3.new(1.8, 2.2, 1.8), base, -span * 0.5 - 2.2, span * 0.1, "Wood", color.dark)
end

-- A cave mouth in a rock face with a cold glow inside.
local function cave(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 26
	local height = size * 0.9
	place(model, "CaveFace", Vector3.new(size, height, 4), base, 0, size * 0.4, "Rock", color.dark)
	place(model, "CavePillarA", Vector3.new(4, height, 5), base, -size * 0.55, size * 0.4, "Rock", color.base, { yaw = 6 })
	place(model, "CavePillarB", Vector3.new(4.4, height * 1.1, 5), base, size * 0.55, size * 0.4, "Rock", color.base, { yaw = -8 })
	place(model, "CaveLintel", Vector3.new(size + 8, 3.4, 5.4), base, 0, size * 0.4, "Rock", color.dark, { lift = height * 0.92 })
	place(model, "CaveStep", Vector3.new(size * 0.8, 0.8, 6), base, 0, size * 0.62, "Stone", color.dark)
	place(model, "CaveGlow", Vector3.new(size * 0.4, height * 0.5, 0.6), base, 0, size * 0.2, "NeonTeal", color.glow, { transparency = 0.25 })
	place(model, "CaveFloor", Vector3.new(size * 0.7, 0.4, size * 0.4), base, 0, size * 0.15, "Slate", color.base, { lift = 0.8 })
	for index = 1, 3 do
		place(model, "IceCrag", Vector3.new(1.6, 5 - index, 1.6), base, -size * 0.4 + index * 3, size * 0.66, "Crystal", color.base, {
			lift = 0.8,
			yaw = index * 24,
		})
	end
	place(model, "CaveIce", Vector3.new(size * 0.9, 1.2, 7), base, 0, size * 0.75, "Glass", color.base, { transparency = 0.4 })
end

-- A cliff shrine on a stepped plinth.
local function shrine(model, def, landmark, base)
	local color = paletteOf(def)
	local size = math.max(14, landmark.scale or 18)
	place(model, "ShrineStepA", Vector3.new(size * 1.5, 0.8, size * 1.5), base, 0, 0, "Slate", color.dark)
	place(model, "ShrineStepB", Vector3.new(size * 1.2, 0.9, size * 1.2), base, 0, 0, "Stone", color.base, { lift = 0.8 })
	place(model, "ShrineFloor", Vector3.new(size, 0.6, size), base, 0, 0, "Stone", color.base, { lift = 1.7 })
	for index = 1, 4 do
		local x = (index % 2 == 0) and size * 0.34 or -size * 0.34
		local z = (index < 3) and size * 0.34 or -size * 0.34
		place(model, "ShrinePost", Vector3.new(1.4, size * 0.7, 1.4), base, x, z, "Stone", color.accent, { lift = 2.3 })
	end
	place(model, "ShrineRoof", Vector3.new(size * 1.05, 0.9, size * 1.05), base, 0, 0, "Slate", color.dark, { lift = 2.3 + size * 0.7 })
	place(model, "ShrineRoofCap", Vector3.new(size * 0.4, 0.6, size * 0.4), base, 0, 0, "StoneDark", color.dark, { lift = 2.9 + size * 0.7 })
	place(model, "ShrineAltar", Vector3.new(3.4, 1.4, 3.4), base, 0, 0, "StoneDark", color.dark, { lift = 2.3 })
	place(model, "ShrineOrb", Vector3.new(2, 2, 2), base, 0, 0, "NeonTeal", color.glow, { lift = 3.7 })
	place(model, "ShrineBrazierA", Vector3.new(2, 2.2, 2), base, -size * 0.6, size * 0.5, "Stone", color.dark)
	place(model, "ShrineBrazierB", Vector3.new(2, 2.2, 2), base, size * 0.6, -size * 0.5, "Stone", color.dark)
	place(model, "ShrineFlameA", Vector3.new(1, 1.2, 1), base, -size * 0.6, size * 0.5, "NeonAmber", color.glow, { lift = 2.2 })
	place(model, "ShrineFlameB", Vector3.new(1, 1.2, 1), base, size * 0.6, -size * 0.5, "NeonAmber", color.glow, { lift = 2.2 })
	place(model, "ShrineSnow", Vector3.new(size * 1.4, 0.35, size * 0.8), base, 0, -size * 0.7, "Glass", color.base, { transparency = 0.3 })
end

-- Temple gate: broad steps, tall pillars, a root-split lintel and vines.
local function temple(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 26
	for step = 1, 3 do
		local width = size * 1.4 - step * 2
		place(model, "TempleStep", Vector3.new(width, 1, width), base, 0, 0, "Slate", color.dark, { lift = (step - 1) * 1 })
	end
	local top = 3
	for index = 1, 4 do
		local x = (index % 2 == 0) and size * 0.42 or -size * 0.42
		local z = (index < 3) and -size * 0.3 or size * 0.3
		local height = 14 - (index % 2) * 4
		place(model, "TemplePillar", Vector3.new(2.8, height, 2.8), base, x, z, "Sandstone", color.accent, { lift = top })
		place(model, "TemplePillarFoot", Vector3.new(3.6, 0.8, 3.6), base, x, z, "StoneDark", color.dark, { lift = top })
		if index % 2 == 0 then
			place(model, "TemplePillarCap", Vector3.new(3.6, 0.7, 3.6), base, x, z, "StoneDark", color.dark, { lift = top + height })
		end
	end
	place(model, "TempleLintel", Vector3.new(size * 1.1, 1.8, 3), base, 0, -size * 0.3, "Sandstone", color.base, { lift = top + 12 })
	place(model, "TempleLintelCrack", Vector3.new(2, 2.6, 3.2), base, -2, -size * 0.3, "StoneDark", color.dark, { lift = top + 10.4 })
	place(model, "TempleDoorLeft", Vector3.new(size * 0.28, 9, 0.9), base, -size * 0.15, -size * 0.3, "StoneDark", color.dark, { lift = top })
	place(model, "TempleDoorRight", Vector3.new(size * 0.22, 8, 0.9), base, size * 0.2, -size * 0.3, "StoneDark", color.dark, { lift = top })
	place(model, "TempleGlow", Vector3.new(3, 0.8, 3), base, 0, -size * 0.3, "NeonTeal", color.glow, { lift = top })
	-- Roots split the stone and hang from the lintel.
	for index = 1, 4 do
		local x = -size * 0.35 + index * size * 0.22
		place(model, "TempleRoot", Vector3.new(0.7, 5 + index, 0.7), base, x, -size * 0.3 + 1, "Wood", color.dark, { lift = top })
		place(model, "TempleVine", Vector3.new(0.5, 4 + index, 0.5), base, x + 0.6, -size * 0.3 - 0.8, "Grass", color.base, { lift = top + 6 })
	end
	for index = 1, 3 do
		place(model, "TempleMoss", Vector3.new(5 - index, 0.25, 4), base, -size * 0.4 + index * 4, size * 0.5, "Grass", color.base, { lift = 3 })
	end
end

-- Three wall rings with gaps and the late shortcut gate.
local function maze(model, def, landmark, base)
	local color = paletteOf(def)
	local random = makeRandom(90210)
	for ring, half in ipairs({ 40, 70, 100 }) do
		local gap = 16
		local height = 11
		for _, side in ipairs({ "north", "south", "east", "west" }) do
			local gapSide = (ring + #side) % 2 == 0
			for segment = 1, 2 do
				local length = half - gap / 2
				local offset = (segment == 1) and -(gap / 2 + length / 2) or (gap / 2 + length / 2)
				if side == "north" or side == "south" then
					local z = (side == "north") and half or -half
					local wallX = gapSide and offset or offset * 0.6
					place(model, "MazeWall", Vector3.new(length, height, 3), base, wallX, z, "StoneDark", color.dark)
					-- Moss sits on the wall, not in the gap beside it.
					place(model, "MazeMoss", Vector3.new(2.4, 1.4, 3.4), base, wallX, z, "Grass", color.base, { lift = height - 1.4 })
				else
					local x = (side == "east") and half or -half
					place(model, "MazeWall", Vector3.new(3, height, length), base, x, gapSide and offset or offset * 0.6, "StoneDark", color.dark)
				end
			end
		end
	end
	place(model, "MazePlinth", Vector3.new(14, 3, 14), base, 0, 0, "StoneDark", color.dark)
	place(model, "MazePlinthTop", Vector3.new(11, 0.5, 11), base, 0, 0, "Stone", color.base, { lift = 3 })
	place(model, "MazeCore", Vector3.new(4, 5, 4), base, 0, 0, "Stone", color.accent, { lift = 3.5 })
	place(model, "MazeCoreGlow", Vector3.new(2.4, 2.4, 2.4), base, 0, 0, "NeonTeal", color.glow, { lift = 6 })
	for index = 1, 4 do
		local angle = math.rad(index * 90 + 20)
		place(model, "MazeRoot", Vector3.new(1, 6, 1), base, math.cos(angle) * 22, math.sin(angle) * 22, "Wood", color.dark, { yaw = index * 30 })
	end
	local spot = landmark.shortcut or { x = 0, z = 100 }
	local gate = place(model, "ShortcutGate", Vector3.new(16, 11, 3), base, spot.x, spot.z, "Glass", color.glow, { transparency = 0.35 })
	gate.Material = Enum.Material.ForceField
	BuildKit.signFace(gate, Enum.NormalId.Front, "VINE GATE · CLOSED", { color = color.glow })
	local randomAngle = math.rad(random() * 60)
	place(model, "GateFrameA", Vector3.new(1.6, 13, 1.6), base, spot.x - 8.6, spot.z, "StoneDark", color.dark, { lift = 0, yaw = math.deg(randomAngle) * 0 })
	place(model, "GateFrameB", Vector3.new(1.6, 13, 1.6), base, spot.x + 8.6, spot.z, "StoneDark", color.dark, {})
	return gate
end

-- A root arch over a jungle track.
local function arch(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 22
	place(model, "ArchFootA", Vector3.new(6, 1.2, 6), base, -size * 0.5, 0, "Stone", color.dark)
	place(model, "ArchFootB", Vector3.new(6, 1.2, 6), base, size * 0.5, 0, "Stone", color.dark)
	place(model, "ArchLegA", Vector3.new(3, size, 3), base, -size * 0.5, 0, "StoneDark", color.base, { lift = 1.2 })
	place(model, "ArchLegB", Vector3.new(3, size, 3), base, size * 0.5, 0, "StoneDark", color.base, { lift = 1.2 })
	place(model, "ArchBeam", Vector3.new(size + 8, 2.6, 4), base, 0, 0, "StoneDark", color.base, { lift = 1.2 + size })
	place(model, "ArchKeystone", Vector3.new(3, 3, 4.4), base, 0, 0, "Stone", color.dark, { lift = 1.2 + size - 0.4 })
	place(model, "ArchRootA", Vector3.new(1.4, 7, 1.4), base, -size * 0.3, 1.6, "Wood", color.dark, { yaw = 12 })
	place(model, "ArchRootB", Vector3.new(1.2, 5, 1.2), base, size * 0.34, 1.9, "Wood", color.dark, { yaw = -16 })
	place(model, "ArchVineA", Vector3.new(0.6, 8, 0.6), base, -size * 0.2, 0.6, "Grass", color.accent, { lift = 1.2 + size - 7 })
	place(model, "ArchVineB", Vector3.new(0.5, 5, 0.5), base, size * 0.1, 0.4, "Grass", color.accent, { lift = 1.2 + size - 4 })
	place(model, "ArchGlow", Vector3.new(4, 0.4, 1.2), base, 0, 0, "NeonTeal", color.glow, { lift = 1.2 + size + 2.6 })
	place(model, "ArchPath", Vector3.new(6, 0.3, size * 1.2), base, 0, 0, "Stone", color.dark, { lift = 1.2 })
	for index = 1, 3 do
		place(model, "ArchMoss", Vector3.new(3, 0.3, 2), base, -4 + index * 3, -2.4, "Grass", color.base, { lift = 1.4 })
	end
end

-- Basalt columns around a glowing vent.
local function columns(model, def, landmark, base)
	local color = paletteOf(def)
	place(model, "ColumnFloor", Vector3.new(46, 0.8, 46), base, 0, 0, "Slate", color.dark)
	for index = 1, 6 do
		local angle = math.rad(index * 60)
		local x = math.cos(angle) * 14
		local z = math.sin(angle) * 14
		local height = 8 + (index % 4) * 4
		place(model, "BasaltColumn", Vector3.new(4, height, 4), base, x, z, "Slate", color.base, { yaw = index * 15 })
		place(model, "ColumnCap", Vector3.new(4.6, 0.6, 4.6), base, x, z, "Slate", color.dark, { lift = height })
		if index % 3 == 0 then
			place(model, "BrokenColumn", Vector3.new(3.6, 3, 3.6), base, x * 1.5, z * 1.5, "Slate", color.base, { yaw = 40 })
		end
	end
	place(model, "VentRim", Vector3.new(10, 1.6, 10), base, 0, 0, "Slate", color.dark)
	place(model, "VentMouth", Vector3.new(4, 1, 4), base, 0, 0, "NeonAmber", color.glow, { lift = 1.6 })
	place(model, "VentRamp", Vector3.new(3, 0.6, 6), base, 0, 6, "Slate", color.dark)
	for index = 1, 4 do
		place(model, "LavaCrack", Vector3.new(1.2, 0.15, 8 - index), base, -18 + index * 9, -12 + index * 3, "NeonAmber", color.glow, {
			lift = 0.8,
			yaw = index * 22,
		})
	end
end

-- A cone vent with steam, rock shards and a small pylon.
local function vent(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 22
	BuildKit.ball(model, "VentCone", Vector3.new(size, size * 0.9, size), base * CFrame.new(0, size * 0.45 - 0.2, 0), "Slate", { canCollide = false }).Color = color.base
	place(model, "VentRim", Vector3.new(size * 0.5, 1.4, size * 0.5), base, 0, 0, "Slate", color.dark)
	place(model, "VentMouth", Vector3.new(size * 0.3, 0.6, size * 0.3), base, 0, 0, "NeonAmber", color.glow, { lift = 1.4 })
	for index = 1, 4 do
		local puff = place(model, "VentSteam", Vector3.new(5 - index * 0.6, 2.6, 5 - index * 0.6), base, index * 1.6, 0, "Glass", color.base, {
			lift = 3 + index * 4,
			transparency = 0.55 + index * 0.06,
			canCollide = false,
		})
		puff:SetAttribute("ArtFloating", true)
	end
	for index = 1, 5 do
		local angle = math.rad(index * 72 + 18)
		place(model, "VentShard", Vector3.new(1.8, 6 - index * 0.6, 1.8), base, math.cos(angle) * size * 0.55, math.sin(angle) * size * 0.55, "Rock", color.dark, {
			yaw = index * 30,
		})
	end
	place(model, "VentPylon", Vector3.new(0.8, 9, 0.8), base, -size * 0.7, size * 0.4, "Metal", color.dark, { reflectance = 0.2 })
	place(model, "VentPylonArm", Vector3.new(3, 0.4, 0.4), base, -size * 0.7 + 1, size * 0.4, "MetalDark", color.dark, { lift = 8.6 })
	place(model, "VentPylonLamp", Vector3.new(0.8, 0.8, 0.8), base, -size * 0.7 + 2.4, size * 0.4, "NeonAmber", color.glow, { lift = 8.4 })
	place(model, "VentAsh", Vector3.new(9, 0.3, 7), base, size * 0.6, -size * 0.5, "Slate", color.dark, { lift = 0.2 })
end

-- A crater rim of tilted shards around a glowing floor.
local function crater(model, def, landmark, base)
	local color = paletteOf(def)
	local radius = landmark.scale or 40
	local random = makeRandom(landmark.x * 7 + landmark.z * 11)
	for tier = 1, 2 do
		local count = 12
		for index = 1, count do
			local angle = math.rad(index * (360 / count) + tier * 9)
			local x = math.cos(angle) * (radius - tier * 6)
			local z = math.sin(angle) * (radius - tier * 6)
			local height = 5 + tier * 3 + random() * 4
			local width = radius * 0.26 - tier * 1.4
			local shard = place(model, "CraterRim", Vector3.new(width, height, radius * 0.12), base, x, z, "Rock", tier == 1 and color.dark or color.base, {
				yaw = math.deg(angle) + 90,
			})
			shard.CFrame = base * CFrame.new(x, height * 0.55, z) * CFrame.Angles(0, angle + math.rad(90), math.rad(tier == 1 and 6 or -5))
		end
	end
	place(model, "CraterFloor", Vector3.new(radius * 1.2, 0.5, radius * 1.2), base, 0, 0, "Slate", color.base)
	place(model, "CraterGlow", Vector3.new(radius * 0.5, 0.3, radius * 0.5), base, 0, 0, "NeonAmber", color.glow, { lift = 0.5, transparency = 0.25 })
	for index = 1, 4 do
		local angle = math.rad(index * 90 + 30)
		place(model, "CraterRock", Vector3.new(3, 2, 3), base, math.cos(angle) * radius * 0.55, math.sin(angle) * radius * 0.55, "Rock", color.dark, { yaw = index * 33 })
	end
	place(model, "CraterSpire", Vector3.new(2, 7, 2), base, radius * 0.2, -radius * 0.18, "Crystal", color.accent, { yaw = 14 })
	if def and def.id == "astral" then
		for index = 1, 3 do
			local rock = BuildKit.ball(model, "FloatingStone", Vector3.new(4 - index, 3, 4 - index), base * CFrame.new(-radius * 0.3 + index * 6, 12 + index * 4, radius * 0.4), "Rock", {
				canCollide = false,
				castShadow = true,
			})
			rock.Color = color.dark
			rock:SetAttribute("ArtFloating", true)
		end
	end
end

-- A shallow low-gravity bowl with floating stone plates.
local function bowl(model, def, landmark, base)
	local color = paletteOf(def)
	local radius = landmark.scale or 44
	local random = makeRandom(landmark.x * 19 + landmark.z * 23)
	BuildKit.cylinder(model, "BowlFloor", Vector3.new(1, radius * 1.7, radius * 1.7), base * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), "Slate", {
		canCollide = true,
	}).Color = color.base
	place(model, "BowlInlay", Vector3.new(radius * 0.6, 0.2, radius * 0.6), base, 0, 0, "NeonTeal", color.glow, { lift = 1.05 })
	for index = 1, 8 do
		local angle = math.rad(index * 45)
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		place(model, "BowlRim", Vector3.new(radius * 0.34, 3.4 + (index % 3), 2.6), base, x, z, "Slate", color.dark, { yaw = index * 45 })
		place(model, "BowlRimCap", Vector3.new(radius * 0.36, 0.5, 2.9), base, x, z, "NeonTeal", color.glow, { lift = 3.4 + (index % 3) })
	end
	for index = 1, 4 do
		local angle = math.rad(index * 90 + 20)
		local stone = place(model, "BowlHover", Vector3.new(4 - index * 0.4, 2, 4 - index * 0.4), base, math.cos(angle) * radius * 0.45, math.sin(angle) * radius * 0.45, "Slate", color.dark, {
			lift = 7 + random() * 6,
			canCollide = false,
			yaw = index * 27,
		})
		stone:SetAttribute("ArtFloating", true)
	end
	place(model, "BowlCrystal", Vector3.new(2.4, 5, 2.4), base, 0, radius * 0.3, "Crystal", color.accent, { yaw = 18 })
end

-- A fallen beacon: a tilted mast, broken arm and a lit lens on the ground.
local function beacon(model, def, landmark, base)
	local color = paletteOf(def)
	local height = landmark.scale or 30
	place(model, "BeaconPad", Vector3.new(12, 1.2, 12), base, 0, 0, "Slate", color.dark)
	place(model, "BeaconPadTop", Vector3.new(9, 0.4, 9), base, 0, 0, "MetalDark", color.base, { lift = 1.2, reflectance = 0.1 })
	local mast = place(model, "BeaconMast", Vector3.new(2.4, height, 2.4), base, 0, 0, "Metal", color.dark, { lift = 1.6, reflectance = 0.25 })
	mast.CFrame = base * CFrame.new(0, height * 0.5 + 0.4, 0) * CFrame.Angles(math.rad(9), 0, math.rad(-6))
	place(model, "BeaconRingA", Vector3.new(4, 0.5, 4), base, 0, 0, "MetalDark", color.base, { lift = 7, reflectance = 0.2 })
	place(model, "BeaconRingB", Vector3.new(3.4, 0.5, 3.4), base, 0, 0, "MetalDark", color.base, { lift = height * 0.55, reflectance = 0.2 })
	place(model, "BeaconLens", Vector3.new(3.6, 3.6, 3.6), base, 1.2, 0, "NeonTeal", color.glow, { lift = height * 0.72, canCollide = false })
	place(model, "BeaconArm", Vector3.new(11, 1, 1), base, -6, 3, "Metal", color.dark, { lift = 0.8, reflectance = 0.2, yaw = 28 })
	place(model, "BeaconDebrisA", Vector3.new(4, 0.6, 2.4), base, 5, -4, "MetalDark", color.base, { yaw = -18 })
	place(model, "BeaconDebrisB", Vector3.new(3, 0.5, 1.6), base, -4, -5, "MetalDark", color.base, { yaw = 42 })
	place(model, "BeaconCable", Vector3.new(0.4, 0.4, 9), base, -2.4, 4, "MetalDark", color.dark, { yaw = 12 })
	place(model, "BeaconCrystal", Vector3.new(1.6, 4, 1.6), base, 4.4, 2.6, "Crystal", color.accent, { yaw = 22 })
	for index = 1, 3 do
		place(model, "BeaconRock", Vector3.new(2.4, 1.4, 2), base, -8 + index * 6, -7 - index, "Rock", color.dark, { yaw = index * 31 })
	end
end

-- A geothermal stack: metal chimney with glowing vent slots.
local function stack(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 28
	place(model, "StackPad", Vector3.new(size * 0.9, 1.4, size * 0.9), base, 0, 0, "Slate", color.dark)
	place(model, "StackHall", Vector3.new(size * 0.7, 9, size * 0.5), base, 2, 0, "Metal", color.base, { lift = 1.4, reflectance = 0.2 })
	place(model, "StackHallRoof", Vector3.new(size * 0.76, 0.5, size * 0.56), base, 2, 0, "MetalDark", color.dark, { lift = 10.4, reflectance = 0.15 })
	place(model, "StackChimneyA", Vector3.new(6, size * 0.6, 6), base, -size * 0.22, 0, "Metal", color.dark, { lift = 1.4, reflectance = 0.25 })
	place(model, "StackChimneyB", Vector3.new(5, size * 0.4, 5), base, -size * 0.22, 0, "MetalDark", color.base, { lift = 1.4 + size * 0.6, reflectance = 0.2 })
	place(model, "StackCap", Vector3.new(6.4, 0.7, 6.4), base, -size * 0.22, 0, "Metal", color.accent, { lift = 1.4 + size, reflectance = 0.25 })
	for index = 1, 3 do
		place(model, "StackSlot", Vector3.new(0.4, 1.4, 4), base, -size * 0.22 + 2.9, 0, "NeonAmber", color.glow, {
			lift = 4 + index * 4,
		})
	end
	place(model, "StackPipe", Vector3.new(size * 0.6, 1.6, 1.6), base, size * 0.1, size * 0.3, "Metal", color.dark, { lift = 7.4, reflectance = 0.2 })
	place(model, "StackValve", Vector3.new(2.4, 2.4, 2.4), base, size * 0.42, size * 0.3, "Copper", color.accent, { lift = 6.2, shape = Enum.PartType.Ball })
	place(model, "StackLadder", Vector3.new(0.9, 9, 0.2), base, size * 0.3, -size * 0.24, "MetalDark", color.dark, { lift = 1.4 })
	for rung = 1, 4 do
		place(model, "StackRung", Vector3.new(1.2, 0.14, 0.14), base, size * 0.3, -size * 0.24, "Metal", color.dark, { lift = 2.4 + rung * 2 })
	end
	place(model, "StackLamp", Vector3.new(1, 1, 1), base, size * 0.3, size * 0.18, "NeonAmber", color.glow, { lift = 10 })
	place(model, "StackVent", Vector3.new(3, 0.4, 3), base, -size * 0.22, 0, "NeonAmber", color.glow, { lift = 1.4 + size + 0.7 })
	place(model, "StackCrate", Vector3.new(2, 1.8, 2), base, size * 0.42, -size * 0.3, "MetalDark", color.dark, { yaw = 16 })
end

local builders = {
	ruin = ruin,
	dune = dune,
	wall = wall,
	tower = tower,
	field = field,
	spire = spire,
	hut = hut,
	cave = cave,
	shrine = shrine,
	temple = temple,
	maze = maze,
	arch = arch,
	columns = columns,
	vent = vent,
	crater = crater,
	bowl = bowl,
	beacon = beacon,
	stack = stack,
}

function LandmarkKit.Build(model, def, landmark, base)
	local builder = builders[landmark.kind]
	if not builder then
		return nil
	end
	return builder(model, def, landmark, base)
end

return LandmarkKit
