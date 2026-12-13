--!nocheck
-- LandmarkKit: one real structure per landmark kind for the five expansion
-- regions. Every piece is a part with a real material and the region palette,
-- and every piece rests on the ground at y = 0. Walls carry a cap course,
-- pillars have plinths and capitals, doors and windows have frames, roofs are
-- pitched, and each landmark has one lit lantern and rubble at its feet.
-- Labels and paths belong to RegionArt. Only the maze returns a part: its
-- shortcut gate, which RegionBuilder records for the late unlock.
local BuildKit = require(script.Parent.BuildKit)
local DetailKit = require(script.Parent.DetailKit)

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
	local glow = palette.glow or Color3.fromRGB(240, 200, 120)
	-- Astral keeps a violet rim light on its landmarks so it reads apart from
	-- the teal crystal dust on the ground.
	if def and def.id == "astral" then
		glow = Color3.fromRGB(166, 138, 244)
	end
	return {
		base = palette.base or Color3.fromRGB(150, 140, 120),
		accent = palette.accent or Color3.fromRGB(190, 150, 90),
		dark = palette.dark or Color3.fromRGB(90, 84, 80),
		glow = glow,
	}
end

-- ===== Shared detail ======================================================
-- A cap course: a wider band on top of a wall or a plinth, with a thin top
-- course above it. This is what makes a slab read as built stone.
local function capCourse(parent, name, base, x, z, width, depth, y, key, color, yaw)
	local cframe = base * CFrame.new(x, y + 0.25, z)
	if yaw then
		cframe = cframe * CFrame.Angles(0, yaw, 0)
	end
	local part = p(parent, name, Vector3.new(width, 0.5, depth), cframe, key or "Cobblestone", {})
	if color then
		part.Color = color
	end
	local top = p(parent, name .. "Top", Vector3.new(width + 0.2, 0.16, depth + 0.2), base * CFrame.new(x, y + 0.58, z) * CFrame.Angles(0, yaw or 0, 0), "Slate", {
		canCollide = false,
	})
	top.CanQuery = false
	return part
end

-- A framed doorway: two jambs, a lintel and a stone threshold.
local function doorFrame(parent, name, base, x, z, width, height, y, key, color)
	local thickness = 0.55
	for side = -1, 1, 2 do
		place(parent, name .. "Jamb", Vector3.new(thickness, height, thickness * 1.7), base, x + side * (width * 0.5 + thickness * 0.5), z, key or "Timber", color, { lift = y })
	end
	place(parent, name .. "Lintel", Vector3.new(width + thickness * 2.4, thickness, thickness * 1.9), base, x, z, key or "Timber", color, { lift = y + height })
	place(parent, name .. "Threshold", Vector3.new(width + thickness * 2, thickness * 0.6, thickness * 2.6), base, x, z, "Stone", color, { lift = y, canCollide = false })
end

-- A framed window: four bars and a sill. Sits on the given wall face.
local function windowFrame(parent, name, base, x, z, width, height, y, key, color)
	local thickness = 0.35
	for side = -1, 1, 2 do
		place(parent, name .. "Side", Vector3.new(thickness, height, thickness), base, x + side * width * 0.5, z, key or "Timber", color, { lift = y, canCollide = false })
	end
	place(parent, name .. "Head", Vector3.new(width, thickness, thickness * 1.4), base, x, z, key or "Timber", color, { lift = y + height, canCollide = false })
	place(parent, name .. "Sill", Vector3.new(width + 0.9, 0.22, thickness * 2), base, x, z, "Stone", color, { lift = y - 0.2, canCollide = false })
end

-- A pitched roof: two wedges meeting at a ridge, a ridge beam and an eave
-- board. This replaces a single flat slab.
local function pitchedRoof(parent, name, base, x, z, width, depth, rise, y, key, color)
	local half = depth * 0.5
	local front = BuildKit.wedge(parent, name .. "Front", Vector3.new(width, rise, half), base * CFrame.new(x, y + rise * 0.5, z + half * 0.5), key or "Slate", {})
	front.Color = color or Color3.fromRGB(90, 86, 84)
	local back = BuildKit.wedge(parent, name .. "Back", Vector3.new(width, rise, half), base * CFrame.new(x, y + rise * 0.5, z - half * 0.5) * CFrame.Angles(0, math.pi, 0), key or "Slate", {})
	back.Color = color or Color3.fromRGB(90, 86, 84)
	place(parent, name .. "Ridge", Vector3.new(width + 0.5, 0.32, 0.7), base, x, z, "MetalDark", nil, { lift = y + rise })
	place(parent, name .. "Eave", Vector3.new(width + 1, 0.22, depth + 1), base, x, z, "Slate", nil, { lift = y - 0.22, canCollide = false })
	return front
end

-- One lit lantern on a post, grounded. Every landmark gets exactly one, so
-- the structure reads at night without adding lights to the region budget.
local function lantern(parent, base, x, z, height, color, opts)
	opts = opts or {}
	place(parent, "LanternPlinth", Vector3.new(1.4, 0.4, 1.4), base, x, z, "StoneDark", opts.plinthColor)
	BuildKit.cylinder(parent, "LanternPost", Vector3.new(height, 0.32, 0.32), base * CFrame.new(x, 0.2 + height * 0.5, z) * CFrame.Angles(0, 0, math.rad(90)), "Iron", {
		reflectance = 0.15,
	})
	place(parent, "LanternArm", Vector3.new(1.3, 0.22, 0.22), base, x + 0.55, z, "Iron", nil, { lift = 0.15 + height, canCollide = false })
	place(parent, "LanternHousing", Vector3.new(1.1, 0.36, 1.1), base, x + 1.1, z, "Iron", nil, { lift = 0.35 + height, canCollide = false })
	local lens = place(parent, "LanternLens", Vector3.new(0.62, 0.72, 0.62), base, x + 1.1, z, opts.material or "NeonAmber", color, { lift = 0.7 + height, canCollide = false })
	local glass = place(parent, "LanternGlass", Vector3.new(0.9, 0.95, 0.9), base, x + 1.1, z, "Glass", nil, { lift = 0.6 + height, canCollide = false, transparency = 0.35 })
	glass.CanQuery = false
	lens.CanQuery = false
	place(parent, "LanternCap", Vector3.new(1.35, 0.2, 1.35), base, x + 1.1, z, "Iron", nil, { lift = 1.42 + height, canCollide = false })
	BuildKit.light(lens, opts.lightColor or color, opts.brightness or 1.3, opts.range or 22, false)
	return lens
end

-- A contact shadow and a few loose stones at the feet of a landmark.
local function groundFinish(parent, base, radius, seed, color)
	DetailKit.shadow(parent, "ContactShadow", base, Vector3.new(radius * 1.9, 0, radius * 1.9))
	DetailKit.rubble(parent, "Rubble", base, 0, 0, seed or 7, {
		count = 3,
		radius = radius * 1.5,
		color = color,
	})
end

-- An iron strap around a beam or a mast.
local function ironBand(parent, name, base, x, y, z, width, depth, color)
	local band = place(parent, name, Vector3.new(width, 0.3, depth), base, x, z, "Iron", color, { lift = y, canCollide = false })
	band.CanQuery = false
	return band
end

-- ===== Region landmarks ===================================================
-- Sandstone colonnade that has slumped into the sand.
local function ruin(model, def, landmark, base)
	local color = paletteOf(def)
	local random = makeRandom(landmark.x * 31 + landmark.z * 17)
	place(model, "RuinFloor", Vector3.new(24, 0.8, 20), base, 0, 0, "StoneDark", color.dark)
	place(model, "RuinStep", Vector3.new(28, 0.5, 24), base, 0, 0, "Sandstone", color.base)
	place(model, "RuinStepTop", Vector3.new(24, 0.5, 20), base, 0, 0, "Sandstone", color.base, { lift = 0.5 })
	capCourse(model, "RuinStepCap", base, 0, 0, 28.6, 24.6, 0.5, "Cobblestone", color.dark)
	-- A kerb around the floor keeps the paving plate from looking cut out.
	for _, side in ipairs({ { 0, 10.6, 25, 0.8 }, { 0, -10.6, 25, 0.8 }, { 12.6, 0, 0.8, 21 }, { -12.6, 0, 0.8, 21 } }) do
		place(model, "RuinKerb", Vector3.new(side[3], 0.45, side[4]), base, side[1], side[2], "StoneDark", color.dark, { lift = 0.5, canCollide = false })
	end

	-- Six pillars: plinth, banded shaft, capital, cap course.
	for index = 1, 6 do
		local angle = math.rad(index * 60)
		local x = math.cos(angle) * 9.4
		local z = math.sin(angle) * 9.4
		local height = 6 + (index % 3) * 3
		place(model, "PillarBase", Vector3.new(3.2, 0.7, 3.2), base, x, z, "StoneDark", color.dark, { lift = 0.8 })
		place(model, "Pillar", Vector3.new(2.2, height, 2.2), base, x, z, "Sandstone", color.base, { lift = 1.4 })
		place(model, "PillarBand", Vector3.new(2.5, 0.28, 2.5), base, x, z, "Cobblestone", color.dark, { lift = 1.4 + height * 0.42, canCollide = false })
		place(model, "Capital", Vector3.new(3, 0.7, 3), base, x, z, "Limestone", color.base, { lift = 1.4 + height })
		place(model, "CapitalCap", Vector3.new(3.4, 0.34, 3.4), base, x, z, "StoneDark", color.dark, { lift = 2.1 + height, canCollide = false })
	end

	-- Two pillars have fallen: one drum on the ground, one slumped lintel.
	local drum = place(model, "FallenDrum", Vector3.new(2.2, 5, 2.2), base, -13, 6, "Sandstone", color.base, { yaw = 34 })
	drum.CFrame = base * CFrame.new(-13, 1.1, 6) * CFrame.Angles(0, math.rad(34), math.rad(90))
	ironBand(model, "DrumBand", base, -13, 1.1, 6, 2.6, 2.6, color.dark)
	local lintel = place(model, "SlumpedLintel", Vector3.new(11, 1.4, 2.4), base, 4, -10, "StoneDark", color.dark, { lift = 0.8, yaw = -12 })
	ironBand(model, "LintelBand", base, 4, 1.9, -10, 11.4, 2.7, color.accent)
	place(model, "LintelCap", Vector3.new(11.6, 0.3, 2.8), base, 4, -10, "Cobblestone", color.dark, { lift = 2.2, yaw = -12, canCollide = false })
	lintel.CanCollide = true

	-- A broken architrave across the front pair still carries the colonnade.
	local beam = place(model, "RuinArchitrave", Vector3.new(11.4, 1.1, 2.4), base, 0, 9.4, "Sandstone", color.base, { lift = 10.4 })
	place(model, "RuinArchitraveCap", Vector3.new(12, 0.35, 2.9), base, 0, 9.4, "Cobblestone", color.dark, { lift = 11.5, canCollide = false })
	place(model, "RuinArchitravePanel", Vector3.new(9, 0.55, 2.5), base, 0, 9.4, "StoneDark", color.dark, { lift = 10.7, canCollide = false })
	beam.CanQuery = true

	-- Altar: stepped base, framed block and a lit canopy.
	place(model, "AltarBase", Vector3.new(6, 0.5, 6), base, 0, 0, "Cobblestone", color.dark, { lift = 1.3 })
	place(model, "Altar", Vector3.new(4, 1.4, 4), base, 0, 0, "Stone", color.dark, { lift = 1.8 })
	place(model, "AltarPanel", Vector3.new(3.2, 0.7, 4.1), base, 0, 0, "StoneDark", color.dark, { lift = 2.1, canCollide = false })
	place(model, "AltarGlow", Vector3.new(2.2, 0.3, 2.2), base, 0, 0, "NeonAmber", color.glow, { lift = 3.2, canCollide = false })
	for _, side in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
		place(model, "AltarPost", Vector3.new(0.35, 2.4, 0.35), base, side[1] * 2.4, side[2] * 2.4, "StoneDark", color.dark, { lift = 3.2, canCollide = false })
	end
	pitchedRoof(model, "AltarCanopy", base, 0, 0, 5.6, 5.6, 1.1, 5.6, "Slate", color.dark)

	place(model, "SandDrift", Vector3.new(9, 2.4, 7), base, -6, 8, "Sandstone", color.base, { yaw = 18 })
	BuildKit.ball(model, "Drift", Vector3.new(12, 3.4, 9), base * CFrame.new(-5, 1.5, 8), "Sandstone", { canCollide = false }).Color = color.base
	lantern(model, base, 14, -3, 7, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, 14, landmark.x * 31 + landmark.z * 17, color.dark)
end

-- A dune ridge of soft sand with a glassy crust and a stone marker.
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

	-- A flagged causeway up to the crust, with kerbs and a cap course.
	for index = 0, 5 do
		local z = -6 + index * 3.4
		place(model, "CausewaySlab", Vector3.new(7.4, 0.36, 3), base, 2, z, "Cobblestone", color.base, { lift = 0.1, canCollide = false })
	end
	for side = -1, 1, 2 do
		place(model, "CausewayKerb", Vector3.new(0.6, 0.5, 18), base, 2 + side * 3.9, 2.5, "Sandstone", color.accent, { lift = 0.1, canCollide = false })
	end

	-- A carved marker stone at the head of the causeway.
	place(model, "MarkerBase", Vector3.new(4.4, 0.7, 4.4), base, 2, 13, "StoneDark", color.dark)
	place(model, "MarkerShaft", Vector3.new(2.6, 7, 2.6), base, 2, 13, "Sandstone", color.base, { lift = 0.7 })
	place(model, "MarkerPanel", Vector3.new(1.2, 4.2, 2.7), base, 2, 13, "StoneDark", color.dark, { lift = 2, canCollide = false })
	place(model, "MarkerGlyph", Vector3.new(0.7, 1.1, 2.75), base, 2, 13, "NeonAmber", color.glow, { lift = 4, canCollide = false })
	capCourse(model, "MarkerCap", base, 2, 13, 3.4, 3.4, 7.7, "Cobblestone", color.dark)

	-- Rope posts ring the glass crust so players read it as a find.
	DetailKit.fence(model, base, -6, 9, 12, 9, { posts = 4, color = color.dark })
	DetailKit.crate(model, base * CFrame.new(-9, 0, 13) * CFrame.Angles(0, 0.4, 0), 2, { color = color.base })
	DetailKit.barrel(model, base * CFrame.new(-6.2, 0, 14.4), 1.8, { color = color.dark })

	place(model, "DeadTrunk", Vector3.new(0.7, 7, 0.7), base, -18, -12, "WoodDark", color.dark, {})
	place(model, "DeadBranchA", Vector3.new(0.4, 4, 0.4), base, -20, -12, "WoodDark", color.dark, { yaw = 0 })
	place(model, "DeadBranchB", Vector3.new(0.35, 3.4, 0.35), base, -16.4, -12.6, "WoodDark", color.dark, {})
	for index = 1, 4 do
		place(model, "DuneRock", Vector3.new(2.4, 1.4, 2), base, -20 + index * 9, 12 + (index % 2) * 3, "Stone", color.dark, { yaw = index * 21 })
	end
	lantern(model, base, 7, 16, 8, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, scale * 0.3, landmark.x * 17 + landmark.z * 23, color.dark)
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
		capCourse(model, "WallCap", base, x, 0, span / 3 + 0.6, 6.6, height, "Cobblestone", color.dark, math.rad(index * 4))
		-- A carved panel strip down the face of each wall.
		place(model, "WallPanel", Vector3.new(span / 3 - 3, height * 0.62, 0.35), base, x, 3.05, "StoneDark", color.dark, {
			lift = 1.2,
			yaw = index * 4,
			canCollide = false,
		})
		if index ~= 0 then
			place(model, "WallFoot", Vector3.new(span / 3 + 1.2, 1.2, 7.4), base, x, 0, "Stone", color.dark)
			-- Buttresses make the wall thick, not a cardboard sheet.
			place(model, "Buttress", Vector3.new(2.2, height + 1.2, 3.4), base, x + index * span * 0.24, -2.6, "Sandstone", color.dark, { yaw = index * 4 })
			capCourse(model, "ButtressCap", base, x + index * span * 0.24, -2.6, 2.8, 4, height + 1.2, "Cobblestone", color.dark)
		end
	end
	place(model, "CanyonFloor", Vector3.new(span + 14, 0.6, 16), base, 0, 0, "Sandstone", color.base)
	-- Timber shoring across the gap, strapped with iron.
	for side = -1, 1, 2 do
		place(model, "ShorePost", Vector3.new(0.9, 9, 0.9), base, side * (span / 3 - 0.8), 4.4, "Timber", color.dark, { lift = 0.6 })
		ironBand(model, "ShoreBand", base, side * (span / 3 - 0.8), 5.4, 4.4, 1.3, 1.3, color.accent)
	end
	DetailKit.beam(model, "ShoreBeam", base * CFrame.new(0, 8.6, 4.4), Vector3.new(span / 3 * 1.6, 1, 1), { color = color.dark })
	for index = 1, 4 do
		place(model, "Talus", Vector3.new(1.8 + index * 0.4, 1.2 + index * 0.3, 2), base, -span * 0.4 + index * 5, 6 + (index % 2) * 2, "Stone", color.dark, {
			yaw = index * 27,
		})
	end
	place(model, "CanyonShade", Vector3.new(span * 0.7, 0.2, 5), base, 0, -2, "StoneDark", color.dark, { lift = 0.6, transparency = 0.25, canCollide = false })
	lantern(model, base, -span * 0.34, 8, 9, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, span * 0.42, landmark.x * 13 + landmark.z * 7, color.dark)
end

-- A survey tower: four legs, a platform, a mast and a lit cabin.
local function tower(model, def, landmark, base)
	local color = paletteOf(def)
	local scale = landmark.scale or 22
	local height = 16 + scale * 0.4
	local legSpread = math.min(6, scale * 0.28)
	place(model, "TowerPad", Vector3.new(legSpread * 2 + 5, 1, legSpread * 2 + 5), base, 0, 0, "StoneDark", color.dark)
	capCourse(model, "TowerPadCap", base, 0, 0, legSpread * 2 + 5.6, legSpread * 2 + 5.6, 1, "Cobblestone", color.dark)
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		place(model, "TowerLeg", Vector3.new(0.9, height, 0.9), base, corner[1] * legSpread, corner[2] * legSpread, "Metal", color.dark, {
			reflectance = 0.2,
			lift = 1.4,
		})
		place(model, "TowerFoot", Vector3.new(2, 0.7, 2), base, corner[1] * legSpread, corner[2] * legSpread, "StoneDark", color.dark, { lift = 1 })
		ironBand(model, "LegBand", base, corner[1] * legSpread, height * 0.5, corner[2] * legSpread, 1.3, 1.3, color.accent)
	end
	for level = 1, 2 do
		local y = 1.4 + level * (height / 3)
		place(model, "BraceX", Vector3.new(legSpread * 2, 0.4, 0.4), base, 0, -legSpread, "MetalDark", color.dark, { lift = y, reflectance = 0.15 })
		place(model, "BraceZ", Vector3.new(0.4, 0.4, legSpread * 2), base, legSpread, 0, "MetalDark", color.dark, { lift = y, reflectance = 0.15 })
	end
	place(model, "Platform", Vector3.new(legSpread * 2 + 2.4, 0.6, legSpread * 2 + 2.4), base, 0, 0, "Metal", color.dark, {
		lift = height,
		reflectance = 0.2,
	})
	-- A railing: posts and two rails on all four sides.
	local railHalf = legSpread + 1.1
	for _, side in ipairs({ { 0, 1, railHalf }, { 0, -1, railHalf }, { 1, 0, railHalf }, { -1, 0, railHalf } }) do
		for t = -1, 1, 2 do
			local px, pz = side[1] * railHalf, side[2] * railHalf
			if side[1] == 0 then
				px = t * railHalf
			else
				pz = t * railHalf
			end
			place(model, "RailPost", Vector3.new(0.22, 3.2, 0.22), base, px, pz, "MetalDark", color.dark, { lift = height + 0.3, canCollide = false })
		end
		local rail = place(model, "Rail", Vector3.new(side[1] == 0 and railHalf * 2 or 0.22, 0.22, side[2] == 0 and railHalf * 2 or 0.22), base, side[1] * railHalf, side[2] * railHalf, "Metal", color.dark, {
			lift = height + 2.9,
			canCollide = false,
		})
		rail.CanQuery = false
	end
	place(model, "Cabin", Vector3.new(5, 4, 5), base, 0, 0, "MetalDark", color.base, { lift = height + 0.6, reflectance = 0.12 })
	place(model, "CabinBelly", Vector3.new(5.4, 0.5, 5.4), base, 0, 0, "Metal", color.dark, { lift = height + 0.6 })
	pitchedRoof(model, "CabinRoof", base, 0, 0, 6.2, 6.2, 1.6, height + 4.6, "Metal", color.accent)
	capCourse(model, "CabinCap", base, 0, 0, 5.4, 5.4, height + 4.4, "MetalDark", color.dark)
	place(model, "CabinDoor", Vector3.new(1.8, 3, 0.3), base, -1, 2.6, "WoodDark", color.dark, { lift = height + 0.6 })
	doorFrame(model, "CabinDoorFrame", base, -1, 2.7, 1.8, 3, height + 0.6, "Iron", color.accent)
	place(model, "CabinWindow", Vector3.new(3, 1.2, 0.3), base, 0, 2.55, "Glass", color.glow, {
		lift = height + 2.4,
		transparency = 0.25,
	})
	windowFrame(model, "CabinWindowFrame", base, 0, 2.7, 3, 1.2, height + 2.4, "Iron", color.accent)
	place(model, "Mast", Vector3.new(0.5, 10, 0.5), base, 1.6, -1.6, "Metal", color.dark, { lift = height + 4.6, reflectance = 0.25 })
	place(model, "MastBase", Vector3.new(1.3, 0.6, 1.3), base, 1.6, -1.6, "MetalDark", color.dark, { lift = height + 4.6 })
	place(model, "MastLamp", Vector3.new(1.4, 1.4, 1.4), base, 1.6, -1.6, "NeonTeal", color.glow, { lift = height + 14.4 })
	place(model, "Ladder", Vector3.new(0.9, height, 0.2), base, -legSpread - 0.6, 0, "MetalDark", color.dark, { lift = 1.4 })
	for rung = 1, 5 do
		place(model, "Rung", Vector3.new(1.2, 0.16, 0.16), base, -legSpread - 0.6, 0, "Metal", color.dark, { lift = 2.4 + rung * 2 })
	end
	DetailKit.crate(model, base * CFrame.new(legSpread * 0.4, 1, legSpread + 2.6) * CFrame.Angles(0, 0.3, 0), 2, { color = color.base })
	lantern(model, base, legSpread + 1.6, legSpread + 1.2, 6, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, legSpread + 4, landmark.x * 7 + landmark.z * 19, color.dark)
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
		local height = 3 + (index % 3)
		place(model, "FieldStoneBase", Vector3.new(3, 0.6, 2.4), base, x, z, "StoneDark", color.dark, { yaw = index * 37 })
		place(model, "FieldStone", Vector3.new(2.2, height, 1.6), base, x, z, "Slate", color.dark, { lift = 0.6, yaw = index * 37 })
		place(model, "FieldCap", Vector3.new(2.6, 0.35, 2), base, x, z, "Cobblestone", color.base, { lift = 0.6 + height, yaw = index * 37 })
		place(model, "FieldLamp", Vector3.new(0.8, 0.5, 0.8), base, x, z, "NeonAmber", color.glow, { lift = 0.95 + height, canCollide = false })
	end
	place(model, "FieldFloor", Vector3.new(radius * 2, 0.3, radius * 2), base, 0, 0, "Slate", color.base)
	-- A low kerb, then a gateway on the approach side.
	for _, side in ipairs({ { 0, radius, radius * 2 + 1, 0.7 }, { 0, -radius, radius * 2 + 1, 0.7 }, { radius, 0, 0.7, radius * 2 }, { -radius, 0, 0.7, radius * 2 } }) do
		place(model, "FieldKerb", Vector3.new(side[3], 0.4, side[4]), base, side[1], side[2], "StoneDark", color.dark, { canCollide = false })
	end
	for side = -1, 1, 2 do
		DetailKit.pillar(model, "FieldGatePost", base, side * 4.6, -radius - 2.4, 6.4, {
			key = "Slate",
			color = color.dark,
			width = 1.6,
			finialColor = color.glow,
		})
	end
	place(model, "FieldGateLintel", Vector3.new(11.4, 0.9, 1.4), base, 0, -radius - 2.4, "StoneDark", color.dark, { lift = 7.1 })
	capCourse(model, "FieldGateCap", base, 0, -radius - 2.4, 12, 2, 8, "Cobblestone", color.base)
	place(model, "FieldGatePanel", Vector3.new(4, 1.4, 1.5), base, 0, -radius - 2.4, "StoneDark", color.dark, { lift = 7.7, canCollide = false })
	place(model, "FieldGateGlow", Vector3.new(2.2, 0.5, 1.6), base, 0, -radius - 2.4, "NeonAmber", color.glow, { lift = 8, canCollide = false })

	if astral then
		place(model, "CrystalBase", Vector3.new(4.4, 0.6, 4.4), base, 0, 0, "StoneDark", color.dark)
		place(model, "CrystalCore", Vector3.new(3, 6, 3), base, 0, 0, "Crystal", color.glow, { lift = 0.6 })
		place(model, "CrystalShardA", Vector3.new(1.4, 4, 1.4), base, 2.6, 1.4, "Crystal", color.accent, { lift = 0.6, yaw = 20 })
		place(model, "CrystalShardB", Vector3.new(1.2, 3.2, 1.2), base, -2.4, -1.8, "Crystal", color.accent, { lift = 0.6, yaw = -24 })
		place(model, "CrystalRing", Vector3.new(9, 0.3, 9), base, 0, 0, "NeonTeal", color.glow, { lift = 0.32, canCollide = false })
	else
		place(model, "CachePlinth", Vector3.new(6.4, 0.5, 5.4), base, 0, 0, "StoneDark", color.dark)
		place(model, "CacheChest", Vector3.new(5, 3.2, 4), base, 0, 0, "WoodPlanks", color.base, { lift = 0.5 })
		place(model, "CacheLid", Vector3.new(5.4, 0.5, 4.4), base, 0, 0, "Metal", color.accent, { lift = 3.7, yaw = 6, reflectance = 0.2 })
		for _, band in ipairs({ { 0.6, 0 }, { -0.6, 0 }, { 0, 0.65 }, { 0, -0.65 } }) do
			place(model, "CacheBand", Vector3.new(band[2] == 0 and 0.4 or 5.2, 3.1, band[2] == 0 and 4.2 or 0.4), base, band[1] * 2.4, band[2] * 2.4, "MetalDark", color.dark, { lift = 0.9 })
		end
	end
	for index = 1, 3 do
		place(model, "LooseStone", Vector3.new(1.4, 0.9, 1.4), base, radius * 0.5 * math.cos(index), radius * 0.6, "Stone", color.dark, { yaw = index * 40 })
	end
	lantern(model, base, -6.5, -radius - 1, 7.4, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, radius * 0.9, landmark.x * 11 + landmark.z * 29, color.dark)
end

-- A field of leaning ice shards behind a carved stone gate.
local function spire(model, def, landmark, base)
	local color = paletteOf(def)
	local random = makeRandom(landmark.x * 13 + landmark.z * 29)
	local astral = def and def.id == "astral"
	local key = astral and "Slate" or "Crystal"
	place(model, "SpireBase", Vector3.new(landmark.scale * 0.9, 1.2, landmark.scale * 0.9), base, 0, 0, "StoneDark", color.dark)
	capCourse(model, "SpireBaseCap", base, 0, 0, landmark.scale * 0.94, landmark.scale * 0.94, 1.2, "Cobblestone", color.base)
	for index = 1, 6 do
		local angle = math.rad(index * 60 + 12)
		local radius = 5 + random() * (landmark.scale * 0.4)
		local height = 8 + random() * 12
		local width = 4 - index * 0.3
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		place(model, "ShardPlinth", Vector3.new(width + 1.1, 0.7, width + 1.1), base, x, z, "StoneDark", color.dark, { lift = 1.2 })
		local shard = place(model, "SpireShard", Vector3.new(width, height, width), base, x, z, key, color.base, { lift = 1.9 })
		shard.CFrame = base * CFrame.new(x, height * 0.5 + 1.9, z) * CFrame.Angles(math.rad(4), math.rad(index * 27), math.rad(5))
		place(model, "ShardCollar", Vector3.new(width + 0.5, 0.3, width + 0.5), base, x, z, "StoneDark", color.dark, { lift = 2.4, canCollide = false })
		place(model, "SpireTip", Vector3.new(1.1, 2.2, 1.1), base, x, z, "NeonTeal", color.glow, { lift = height + 1.4, canCollide = false })
	end
	place(model, "SpireRock", Vector3.new(4, 2.4, 3.4), base, -landmark.scale * 0.4, landmark.scale * 0.35, "Rock", color.dark, { yaw = 24 })
	-- A gate between two stone piers, framed and capped.
	for side = -1, 1, 2 do
		DetailKit.pillar(model, "SpireGatePost", base, side * 5, landmark.scale * 0.62, 5.6, {
			key = "StoneDark",
			color = color.dark,
			width = 1.8,
			finialColor = color.glow,
			finial = false,
		})
	end
	place(model, "SpireGateLintel", Vector3.new(11.8, 0.8, 1.6), base, 0, landmark.scale * 0.62, "StoneDark", color.dark, { lift = 7.5 })
	capCourse(model, "SpireGateCap", base, 0, landmark.scale * 0.62, 12.4, 2.2, 8.3, "Cobblestone", color.base)
	place(model, "SpireGateGlow", Vector3.new(7.6, 0.35, 1.7), base, 0, landmark.scale * 0.62, "NeonTeal", color.glow, { lift = 8.1, canCollide = false })
	if not astral then
		place(model, "SnowBank", Vector3.new(7, 1.2, 5), base, landmark.scale * 0.35, -landmark.scale * 0.3, "Glass", color.base, {
			transparency = 0.35,
			yaw = -18,
		})
	end
	lantern(model, base, -8, landmark.scale * 0.62, 8.4, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, landmark.scale * 0.55, landmark.x * 13 + landmark.z * 29, color.dark)
end

-- A small hut: framed walls, a pitched metal roof, a chimney and a mast.
local function hut(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 18
	local span = math.max(12, size * 0.7)
	place(model, "HutFloor", Vector3.new(span + 2, 1, span + 2), base, 0, 0, "StoneDark", color.dark)
	place(model, "HutFloorTop", Vector3.new(span, 0.3, span), base, 0, 0, "WoodPlanks", color.base, { lift = 1 })
	-- Walls, then a timber frame and plank panel strips on each face.
	place(model, "HutWallBack", Vector3.new(span, 7, 0.8), base, 0, -span * 0.5, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallLeft", Vector3.new(0.8, 7, span), base, -span * 0.5, 0, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallRight", Vector3.new(0.8, 7, span), base, span * 0.5, 0, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallFrontA", Vector3.new(span * 0.32, 7, 0.8), base, -span * 0.3, span * 0.5, "WoodPlanks", color.base, { lift = 1 })
	place(model, "HutWallFrontB", Vector3.new(span * 0.32, 7, 0.8), base, span * 0.3, span * 0.5, "WoodPlanks", color.base, { lift = 1 })
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		place(model, "HutCornerPost", Vector3.new(1, 7.6, 1), base, corner[1] * span * 0.5, corner[2] * span * 0.5, "Timber", color.dark, { lift = 1 })
		place(model, "HutCornerCap", Vector3.new(1.3, 0.3, 1.3), base, corner[1] * span * 0.5, corner[2] * span * 0.5, "Iron", color.accent, { lift = 8.6, canCollide = false })
	end
	place(model, "HutBeam", Vector3.new(span + 1.2, 0.6, 0.7), base, 0, span * 0.5, "Timber", color.dark, { lift = 7.7 })
	ironBand(model, "HutBeamBand", base, 0, 7.9, span * 0.5 + 0.2, 0.8, 1, color.accent)
	place(model, "HutLintel", Vector3.new(span * 0.4, 0.9, 0.9), base, 0, span * 0.5, "Timber", color.dark, { lift = 6.4 })
	doorFrame(model, "HutDoorFrame", base, 0, span * 0.5, span * 0.36, 5.4, 1, "Timber", color.dark)
	-- A pitched roof with a ridge and eaves, not a flat lid.
	pitchedRoof(model, "HutRoof", base, 0, 0, span + 3, span + 3, 2.4, 8.2, "Metal", color.accent)
	place(model, "HutRoofRidge", Vector3.new(span + 3.6, 0.5, 1.2), base, 0, 0, "MetalDark", color.dark, { lift = 10.6, reflectance = 0.15 })
	place(model, "HutChimney", Vector3.new(2.2, 4, 1.8), base, -span * 0.3, -span * 0.22, "StoneDark", color.dark, { lift = 8.6 })
	place(model, "HutChimneyCap", Vector3.new(2.8, 0.4, 2.4), base, -span * 0.3, -span * 0.22, "Cobblestone", color.base, { lift = 12.6 })
	place(model, "HutWindow", Vector3.new(0.3, 1.6, 2.4), base, -span * 0.5, -1.2, "Glass", color.glow, { lift = 3.4, transparency = 0.3 })
	windowFrame(model, "HutWindowFrame", base, -span * 0.5 - 0.2, -1.2, 2.4, 1.6, 3.4, "Timber", color.dark)
	place(model, "HutWindowB", Vector3.new(2.4, 1.6, 0.3), base, 1.4, span * 0.5 + 0.15, "Glass", color.glow, { lift = 3.4, transparency = 0.3 })
	windowFrame(model, "HutWindowBFrame", base, 1.4, span * 0.5 + 0.3, 2.4, 1.6, 3.4, "Timber", color.dark)
	place(model, "HutLamp", Vector3.new(0.8, 0.7, 0.8), base, 3.2, span * 0.5, "NeonAmber", color.glow, { lift = 6.6, canCollide = false })
	place(model, "HutMast", Vector3.new(0.35, 6, 0.35), base, span * 0.42, -span * 0.42, "Metal", color.dark, { lift = 10.6, reflectance = 0.25 })
	ironBand(model, "HutMastBand", base, span * 0.42, 12.4, -span * 0.42, 0.7, 0.7, color.accent)
	place(model, "HutMastArm", Vector3.new(2.4, 0.25, 0.25), base, span * 0.42 - 1, -span * 0.42, "MetalDark", color.dark, { lift = 16 })
	DetailKit.crate(model, base * CFrame.new(span * 0.5 + 2.8, 0, span * 0.3) * CFrame.Angles(0, 0.25, 0), 2.2, { color = color.base })
	DetailKit.crate(model, base * CFrame.new(span * 0.5 + 2.7, 2.2, span * 0.32) * CFrame.Angles(0, -0.2, 0), 1.7, { color = color.base })
	DetailKit.barrel(model, base * CFrame.new(-span * 0.5 - 2.4, 0, span * 0.1), 2, { color = color.dark })
	DetailKit.rope(model, base * CFrame.new(-span * 0.5 - 2.2, 0, -span * 0.18), 1.3)
	lantern(model, base, -span * 0.5 - 1.6, span * 0.5 - 1.4, 7, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, span * 0.8, landmark.x * 23 + landmark.z * 5, color.dark)
end

-- A cave mouth in a rock face with a stone arch and a cold glow inside.
local function cave(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 26
	local height = size * 0.9
	place(model, "CaveFace", Vector3.new(size, height, 4), base, 0, size * 0.4, "Rock", color.dark)
	place(model, "CavePillarA", Vector3.new(4, height, 5), base, -size * 0.55, size * 0.4, "Rock", color.base, { yaw = 6 })
	place(model, "CavePillarB", Vector3.new(4.4, height * 1.1, 5), base, size * 0.55, size * 0.4, "Rock", color.base, { yaw = -8 })
	place(model, "CaveFootA", Vector3.new(5.6, 1.2, 6), base, -size * 0.55, size * 0.4, "StoneDark", color.dark)
	place(model, "CaveFootB", Vector3.new(6, 1.2, 6), base, size * 0.55, size * 0.4, "StoneDark", color.dark)
	capCourse(model, "CavePillarCapA", base, -size * 0.55, size * 0.4, 4.6, 5.6, height)
	capCourse(model, "CavePillarCapB", base, size * 0.55, size * 0.4, 5, 5.6, height * 1.1)
	place(model, "CaveLintel", Vector3.new(size + 8, 3.4, 5.4), base, 0, size * 0.4, "Rock", color.dark, { lift = height * 0.92 })
	capCourse(model, "CaveLintelCap", base, 0, size * 0.4, size + 8.6, 6, height * 0.92 + 3.4, "Cobblestone", color.base)
	-- A framed stone arch around the mouth, then a stepped threshold.
	DetailKit.arch(model, "CaveArch", base, 0, size * 0.55, size * 0.74, height * 0.72, {
		key = "StoneDark",
		color = color.dark,
		depth = 2.2,
		lantern = false,
	})
	place(model, "CaveStep", Vector3.new(size * 0.8, 0.8, 6), base, 0, size * 0.62, "Stone", color.dark)
	place(model, "CaveStepLip", Vector3.new(size * 0.86, 0.2, 6.4), base, 0, size * 0.62, "Cobblestone", color.base, { lift = 0.8, canCollide = false })
	place(model, "CaveGlow", Vector3.new(size * 0.4, height * 0.5, 0.6), base, 0, size * 0.2, "NeonTeal", color.glow, { transparency = 0.25 })
	place(model, "CaveFloor", Vector3.new(size * 0.7, 0.4, size * 0.4), base, 0, size * 0.15, "Slate", color.base, { lift = 0.8 })
	for index = 1, 3 do
		place(model, "IceCrag", Vector3.new(1.6, 5 - index, 1.6), base, -size * 0.4 + index * 3, size * 0.66, "Crystal", color.base, {
			lift = 0.8,
			yaw = index * 24,
		})
		place(model, "IceCragTip", Vector3.new(0.6, 1, 0.6), base, -size * 0.4 + index * 3, size * 0.66, "NeonTeal", color.glow, {
			lift = 5.2 - index,
			canCollide = false,
		})
	end
	place(model, "CaveIce", Vector3.new(size * 0.9, 1.2, 7), base, 0, size * 0.75, "Glass", color.base, { transparency = 0.4 })
	lantern(model, base, -size * 0.42, size * 0.72, 8, color.glow, { plinthColor = color.dark, material = "NeonTeal" })
	groundFinish(model, base, size * 0.7, landmark.x * 5 + landmark.z * 13, color.dark)
end

-- A cliff shrine: stepped plinth, four pillars, layered roof and an orb.
local function shrine(model, def, landmark, base)
	local color = paletteOf(def)
	local size = math.max(14, landmark.scale or 18)
	place(model, "ShrineStepA", Vector3.new(size * 1.5, 0.8, size * 1.5), base, 0, 0, "Slate", color.dark)
	place(model, "ShrineStepACap", Vector3.new(size * 1.56, 0.2, size * 1.56), base, 0, 0, "Cobblestone", color.base, { lift = 0.8, canCollide = false })
	place(model, "ShrineStepB", Vector3.new(size * 1.2, 0.9, size * 1.2), base, 0, 0, "Stone", color.base, { lift = 0.8 })
	place(model, "ShrineFloor", Vector3.new(size, 0.6, size), base, 0, 0, "Stone", color.base, { lift = 1.7 })
	place(model, "ShrineFloorPanel", Vector3.new(size * 0.56, 0.1, size * 0.56), base, 0, 0, "Cobblestone", color.dark, { lift = 2.3, canCollide = false })

	-- Four real pillars with plinths, capitals and finials.
	for index = 1, 4 do
		local x = (index % 2 == 0) and size * 0.34 or -size * 0.34
		local z = (index < 3) and size * 0.34 or -size * 0.34
		DetailKit.pillar(model, "ShrinePost", base, x, z, size * 0.62, {
			key = "Stone",
			color = color.accent,
			width = 1.5,
			lift = 2.3,
			finial = false,
		})
	end
	-- Roof: a cornice band, a pitched cap and a finial plate.
	local roofY = 2.3 + size * 0.62 + 0.9
	place(model, "ShrineRoof", Vector3.new(size * 1.05, 0.55, size * 1.05), base, 0, 0, "Slate", color.dark, { lift = roofY })
	capCourse(model, "ShrineRoofCornice", base, 0, 0, size * 1.12, size * 1.12, roofY + 0.55, "Cobblestone", color.base)
	pitchedRoof(model, "ShrineCap", base, 0, 0, size * 0.9, size * 0.9, size * 0.22, roofY + 0.9, "Slate", color.dark)
	place(model, "ShrineAltar", Vector3.new(3.4, 1.4, 3.4), base, 0, 0, "StoneDark", color.dark, { lift = 2.3 })
	place(model, "ShrineAltarFace", Vector3.new(2.6, 0.6, 3.5), base, 0, 0, "NeonTeal", color.glow, { lift = 2.5, canCollide = false })
	place(model, "ShrineOrb", Vector3.new(2, 2, 2), base, 0, 0, "NeonTeal", color.glow, { lift = 3.7 })
	place(model, "ShrineOrbRing", Vector3.new(2.8, 0.25, 2.8), base, 0, 0, "Metal", color.accent, { lift = 3.7, canCollide = false })
	place(model, "ShrineBrazierA", Vector3.new(2, 2.2, 2), base, -size * 0.6, size * 0.5, "Stone", color.dark)
	place(model, "ShrineBrazierB", Vector3.new(2, 2.2, 2), base, size * 0.6, -size * 0.5, "Stone", color.dark)
	place(model, "ShrineBrazierCapA", Vector3.new(2.6, 0.3, 2.6), base, -size * 0.6, size * 0.5, "Iron", color.accent, { lift = 2.2, canCollide = false })
	place(model, "ShrineBrazierCapB", Vector3.new(2.6, 0.3, 2.6), base, size * 0.6, -size * 0.5, "Iron", color.accent, { lift = 2.2, canCollide = false })
	place(model, "ShrineFlameA", Vector3.new(1, 1.2, 1), base, -size * 0.6, size * 0.5, "NeonAmber", color.glow, { lift = 2.5 })
	place(model, "ShrineFlameB", Vector3.new(1, 1.2, 1), base, size * 0.6, -size * 0.5, "NeonAmber", color.glow, { lift = 2.5 })
	place(model, "ShrineSnow", Vector3.new(size * 1.4, 0.35, size * 0.8), base, 0, -size * 0.7, "Glass", color.base, { transparency = 0.3 })
	lantern(model, base, -size * 0.72, size * 0.16, 5.4, color.glow, { plinthColor = color.dark, material = "NeonTeal" })
	groundFinish(model, base, size * 0.85, landmark.x * 29 + landmark.z * 11, color.dark)
end

-- Temple gate: broad steps, tall pillars, a split lintel and a pediment.
local function temple(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 26
	for step = 1, 3 do
		local width = size * 1.4 - step * 2
		place(model, "TempleStep", Vector3.new(width, 1, width), base, 0, 0, "Slate", color.dark, { lift = (step - 1) * 1 })
		place(model, "TempleStepCap", Vector3.new(width - 0.2, 0.16, width - 0.2), base, 0, 0, "Cobblestone", color.base, { lift = step, canCollide = false })
	end
	local top = 3
	for index = 1, 4 do
		local x = (index % 2 == 0) and size * 0.42 or -size * 0.42
		local z = (index < 3) and -size * 0.3 or size * 0.3
		local height = 14 - (index % 2) * 4
		place(model, "TemplePillarFoot", Vector3.new(3.6, 0.8, 3.6), base, x, z, "StoneDark", color.dark, { lift = top })
		place(model, "TemplePillar", Vector3.new(2.8, height, 2.8), base, x, z, "Sandstone", color.accent, { lift = top + 0.8 })
		place(model, "TemplePillarBand", Vector3.new(3.1, 0.3, 3.1), base, x, z, "Cobblestone", color.dark, { lift = top + 0.8 + height * 0.4, canCollide = false })
		place(model, "TemplePillarCap", Vector3.new(3.6, 0.7, 3.6), base, x, z, "Limestone", color.base, { lift = top + 0.8 + height })
		place(model, "TemplePillarCapTop", Vector3.new(3.9, 0.24, 3.9), base, x, z, "StoneDark", color.dark, { lift = top + 1.5 + height, canCollide = false })
	end
	place(model, "TempleLintel", Vector3.new(size * 1.1, 1.8, 3), base, 0, -size * 0.3, "Sandstone", color.base, { lift = top + 12.8 })
	capCourse(model, "TempleLintelCap", base, 0, -size * 0.3, size * 1.16, 3.6, top + 14.6, "Cobblestone", color.dark)
	place(model, "TempleLintelCrack", Vector3.new(2, 2.6, 3.2), base, -2, -size * 0.3, "StoneDark", color.dark, { lift = top + 10.2 })
	-- Pediment: two wedges above the cornice.
	pitchedRoof(model, "TemplePediment", base, 0, -size * 0.3, size * 1.08, 3.2, 2.6, top + 15.1, "Sandstone", color.base)
	place(model, "TempleDoorLeft", Vector3.new(size * 0.28, 9, 0.9), base, -size * 0.15, -size * 0.3, "StoneDark", color.dark, { lift = top })
	place(model, "TempleDoorRight", Vector3.new(size * 0.22, 8, 0.9), base, size * 0.2, -size * 0.3, "StoneDark", color.dark, { lift = top })
	doorFrame(model, "TempleDoorFrame", base, 0, -size * 0.28, size * 0.52, 9.4, top, "StoneDark", color.dark)
	place(model, "TempleGlow", Vector3.new(3, 0.8, 3), base, 0, -size * 0.3, "NeonTeal", color.glow, { lift = top })
	place(model, "TempleGlowPanel", Vector3.new(1.4, 4, 0.3), base, 0, -size * 0.3 + 0.6, "NeonTeal", color.glow, { lift = top + 2, canCollide = false })
	-- Roots split the stone and hang from the lintel.
	for index = 1, 4 do
		local x = -size * 0.35 + index * size * 0.22
		place(model, "TempleRoot", Vector3.new(0.7, 5 + index, 0.7), base, x, -size * 0.3 + 1, "Wood", color.dark, { lift = top })
		place(model, "TempleVine", Vector3.new(0.5, 4 + index, 0.5), base, x + 0.6, -size * 0.3 - 0.8, "Grass", color.base, { lift = top + 6 })
	end
	for index = 1, 3 do
		place(model, "TempleMoss", Vector3.new(5 - index, 0.25, 4), base, -size * 0.4 + index * 4, size * 0.5, "Grass", color.base, { lift = 3 })
	end
	-- Braziers at the foot of the steps.
	for side = -1, 1, 2 do
		place(model, "TempleBrazier", Vector3.new(1.8, 1.8, 1.8), base, side * size * 0.62, size * 0.5, "StoneDark", color.dark)
		place(model, "TempleBrazierRim", Vector3.new(2.2, 0.3, 2.2), base, side * size * 0.62, size * 0.5, "Iron", color.accent, { lift = 1.8, canCollide = false })
		place(model, "TempleBrazierFlame", Vector3.new(0.9, 1.1, 0.9), base, side * size * 0.62, size * 0.5, "NeonAmber", color.glow, { lift = 2.1 })
	end
	lantern(model, base, size * 0.72, size * 0.62, 8.6, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, size * 0.8, landmark.x * 3 + landmark.z * 7, color.dark)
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
					-- A single cap course, so 24 wall segments stay inside the budget.
					place(model, "MazeWallCap", Vector3.new(length + 0.6, 0.45, 3.8), base, wallX, z, "Cobblestone", color.base, { lift = height, canCollide = false })
					-- Moss sits on the wall, not in the gap beside it.
					place(model, "MazeMoss", Vector3.new(2.4, 1.4, 3.4), base, wallX, z, "Grass", color.base, { lift = height - 2.6 })
				else
					local x = (side == "east") and half or -half
					local wallZ = gapSide and offset or offset * 0.6
					place(model, "MazeWall", Vector3.new(3, height, length), base, x, wallZ, "StoneDark", color.dark)
					place(model, "MazeWallCap", Vector3.new(3.8, 0.45, length + 0.6), base, x, wallZ, "Cobblestone", color.base, { lift = height, canCollide = false })
				end
			end
		end
	end
	place(model, "MazePlinth", Vector3.new(14, 3, 14), base, 0, 0, "StoneDark", color.dark)
	place(model, "MazePlinthTop", Vector3.new(11, 0.5, 11), base, 0, 0, "Stone", color.base, { lift = 3 })
	capCourse(model, "MazePlinthCap", base, 0, 0, 11.6, 11.6, 3.5, "Cobblestone", color.dark)
	place(model, "MazeCore", Vector3.new(4, 5, 4), base, 0, 0, "Stone", color.accent, { lift = 4 })
	place(model, "MazeCoreCap", Vector3.new(4.6, 0.4, 4.6), base, 0, 0, "Cobblestone", color.base, { lift = 9, canCollide = false })
	place(model, "MazeCoreGlow", Vector3.new(2.4, 2.4, 2.4), base, 0, 0, "NeonTeal", color.glow, { lift = 6.4 })
	for index = 1, 4 do
		local angle = math.rad(index * 90 + 20)
		place(model, "MazeRoot", Vector3.new(1, 6, 1), base, math.cos(angle) * 22, math.sin(angle) * 22, "Wood", color.dark, { yaw = index * 30 })
	end
	local spot = landmark.shortcut or { x = 0, z = 100 }
	local gate = place(model, "ShortcutGate", Vector3.new(16, 11, 3), base, spot.x, spot.z, "Glass", color.glow, { transparency = 0.35 })
	gate.Material = Enum.Material.ForceField
	BuildKit.signFace(gate, Enum.NormalId.Front, "VINE GATE · CLOSED", { color = color.glow })
	-- The gate frame gets pilasters, a cap course and a lit lintel.
	for side = -1, 1, 2 do
		DetailKit.pillar(model, "GateFrame", base, spot.x + side * 8.6, spot.z, 11, {
			key = "StoneDark",
			color = color.dark,
			width = 1.8,
			finialColor = color.glow,
		})
	end
	place(model, "GateLintel", Vector3.new(19.4, 1.2, 3), base, spot.x, spot.z, "StoneDark", color.dark, { lift = 12.4 })
	capCourse(model, "GateLintelCap", base, spot.x, spot.z, 20, 3.6, 13.6, "Cobblestone", color.base)
	place(model, "GateLintelGlow", Vector3.new(14, 0.4, 3.2), base, spot.x, spot.z, "NeonTeal", color.glow, { lift = 14.2, canCollide = false })
	place(model, "GateRubble", Vector3.new(2.4, 1.2, 2.4), base, spot.x + 6.4, spot.z + 2.4, "Stone", color.dark, { yaw = math.deg(random() * 60) })
	lantern(model, base, 6, 6, 9, color.glow, { plinthColor = color.dark, material = "NeonTeal" })
	groundFinish(model, base, 26, 90210, color.dark)
	return gate
end

-- A root arch over a jungle track.
local function arch(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 22
	place(model, "ArchFootA", Vector3.new(6, 1.2, 6), base, -size * 0.5, 0, "Stone", color.dark)
	place(model, "ArchFootB", Vector3.new(6, 1.2, 6), base, size * 0.5, 0, "Stone", color.dark)
	capCourse(model, "ArchFootCapA", base, -size * 0.5, 0, 6.4, 6.4, 1.2, "Cobblestone", color.base)
	capCourse(model, "ArchFootCapB", base, size * 0.5, 0, 6.4, 6.4, 1.2, "Cobblestone", color.base)
	place(model, "ArchLegA", Vector3.new(3, size, 3), base, -size * 0.5, 0, "StoneDark", color.base, { lift = 1.2 })
	place(model, "ArchLegB", Vector3.new(3, size, 3), base, size * 0.5, 0, "StoneDark", color.base, { lift = 1.2 })
	place(model, "ArchImpostA", Vector3.new(3.8, 0.5, 3.8), base, -size * 0.5, 0, "Limestone", color.accent, { lift = 1.2 + size - 0.5 })
	place(model, "ArchImpostB", Vector3.new(3.8, 0.5, 3.8), base, size * 0.5, 0, "Limestone", color.accent, { lift = 1.2 + size - 0.5 })
	place(model, "ArchBeam", Vector3.new(size + 8, 2.6, 4), base, 0, 0, "StoneDark", color.base, { lift = 1.2 + size })
	place(model, "ArchBeamFace", Vector3.new(size + 6, 1.2, 4.2), base, 0, 0, "Stone", color.base, { lift = 1.9 + size, canCollide = false })
	capCourse(model, "ArchBeamCap", base, 0, 0, size + 9, 5, 3.8 + size, "Cobblestone", color.base)
	place(model, "ArchKeystone", Vector3.new(3, 3, 4.4), base, 0, 0, "Stone", color.dark, { lift = 1.2 + size - 0.4 })
	place(model, "ArchKeystoneGlyph", Vector3.new(1.2, 1.6, 4.5), base, 0, 0, "NeonTeal", color.glow, { lift = 2.2 + size, canCollide = false })
	place(model, "ArchRootA", Vector3.new(1.4, 7, 1.4), base, -size * 0.3, 1.6, "Wood", color.dark, { yaw = 12 })
	place(model, "ArchRootB", Vector3.new(1.2, 5, 1.2), base, size * 0.34, 1.9, "Wood", color.dark, { yaw = -16 })
	place(model, "ArchVineA", Vector3.new(0.6, 8, 0.6), base, -size * 0.2, 0.6, "Grass", color.accent, { lift = 1.2 + size - 7 })
	place(model, "ArchVineB", Vector3.new(0.5, 5, 0.5), base, size * 0.1, 0.4, "Grass", color.accent, { lift = 1.2 + size - 4 })
	place(model, "ArchPath", Vector3.new(6, 0.3, size * 1.2), base, 0, 0, "Stone", color.dark, { lift = 1.2 })
	for index = 1, 3 do
		place(model, "ArchMoss", Vector3.new(3, 0.3, 2), base, -4 + index * 3, -2.4, "Grass", color.base, { lift = 1.4 })
	end
	DetailKit.rope(model, base * CFrame.new(size * 0.42, 1.2, 2.4), 1.2)
	lantern(model, base, -size * 0.68, 1.6, 7.2, color.glow, { plinthColor = color.dark, material = "NeonTeal" })
	groundFinish(model, base, size * 0.62, landmark.x * 31 + landmark.z * 3, color.dark)
end

-- Basalt columns around a glowing vent, joined by a broken architrave.
local function columns(model, def, landmark, base)
	local color = paletteOf(def)
	place(model, "ColumnFloor", Vector3.new(46, 0.8, 46), base, 0, 0, "Slate", color.dark)
	for _, side in ipairs({ { 0, 22.6, 45, 0.8 }, { 0, -22.6, 45, 0.8 }, { 22.6, 0, 0.8, 45 }, { -22.6, 0, 0.8, 45 } }) do
		place(model, "ColumnKerb", Vector3.new(side[3], 0.5, side[4]), base, side[1], side[2], "StoneDark", color.dark, { canCollide = false })
	end
	local caps = {}
	for index = 1, 6 do
		local angle = math.rad(index * 60)
		local x = math.cos(angle) * 14
		local z = math.sin(angle) * 14
		local height = 8 + (index % 4) * 4
		place(model, "BasaltColumnFoot", Vector3.new(5, 0.7, 5), base, x, z, "StoneDark", color.dark)
		place(model, "BasaltColumn", Vector3.new(4, height, 4), base, x, z, "Slate", color.base, { lift = 0.7, yaw = index * 15 })
		place(model, "ColumnBand", Vector3.new(4.4, 0.3, 4.4), base, x, z, "Cobblestone", color.dark, { lift = 0.7 + height * 0.55, canCollide = false })
		capCourse(model, "ColumnCap", base, x, z, 4.6, 4.6, height + 0.7, "Cobblestone", color.base)
		caps[index] = { x = x, z = z, y = height + 0.7 }
		if index % 3 == 0 then
			place(model, "BrokenColumn", Vector3.new(3.6, 3, 3.6), base, x * 1.5, z * 1.5, "Slate", color.base, { yaw = 40 })
			place(model, "BrokenColumnCap", Vector3.new(4, 0.3, 4), base, x * 1.5, z * 1.5, "Cobblestone", color.dark, { lift = 3, canCollide = false })
		end
	end
	-- Two architrave beams between neighbouring column tops.
	for index = 1, 3 do
		local a = caps[index * 2 - 1]
		local b = caps[index * 2]
		local mx, mz = (a.x + b.x) * 0.5, (a.z + b.z) * 0.5
		local dx, dz = b.x - a.x, b.z - a.z
		local length = math.sqrt(dx * dx + dz * dz)
		local yaw = math.atan2(dx, dz)
		local beam = place(model, "ColumnArchitrave", Vector3.new(length, 1, 1.4), base, mx, mz, "Stone", color.base, { lift = math.min(a.y, b.y) + 0.6 })
		beam.CFrame = base * CFrame.new(mx, math.min(a.y, b.y) + 1.1, mz) * CFrame.Angles(0, yaw - math.pi * 0.5, 0)
	end
	place(model, "VentRim", Vector3.new(10, 1.6, 10), base, 0, 0, "Slate", color.dark)
	place(model, "VentMouth", Vector3.new(4, 1, 4), base, 0, 0, "NeonAmber", color.glow, { lift = 1.6 })
	capCourse(model, "VentRimCap", base, 0, 0, 10.6, 10.6, 1.6, "Cobblestone", color.base)
	for index = 1, 5 do
		place(model, "VentGrate", Vector3.new(0.35, 0.35, 4.6), base, -1.6 + index * 0.7, 0, "Iron", color.accent, { lift = 1.7, canCollide = false })
	end
	place(model, "VentRamp", Vector3.new(3, 0.6, 6), base, 0, 6, "Slate", color.dark)
	for index = 1, 4 do
		place(model, "LavaCrack", Vector3.new(1.2, 0.15, 8 - index), base, -18 + index * 9, -12 + index * 3, "NeonAmber", color.glow, {
			lift = 0.8,
			yaw = index * 22,
		})
	end
	lantern(model, base, 10.5, 10.5, 6.4, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, 16, landmark.x * 37 + landmark.z * 17, color.dark)
end

-- A cone vent with steam, rock shards and a capped pylon.
local function vent(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 22
	BuildKit.ball(model, "VentCone", Vector3.new(size, size * 0.9, size), base * CFrame.new(0, size * 0.45 - 0.2, 0), "Slate", { canCollide = false }).Color = color.base
	place(model, "VentRim", Vector3.new(size * 0.5, 1.4, size * 0.5), base, 0, 0, "Slate", color.dark)
	place(model, "VentMouth", Vector3.new(size * 0.3, 0.6, size * 0.3), base, 0, 0, "NeonAmber", color.glow, { lift = 1.4 })
	capCourse(model, "VentRimCap", base, 0, 0, size * 0.56, size * 0.56, 1.4, "Cobblestone", color.base)
	for index = 1, 4 do
		place(model, "VentGrate", Vector3.new(size * 0.26, 0.3, 0.4), base, 0, 0, "Iron", color.accent, { lift = 1.5, yaw = index * 45, canCollide = false })
	end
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
	place(model, "VentPylonFoot", Vector3.new(1.6, 0.5, 1.6), base, -size * 0.7, size * 0.4, "StoneDark", color.dark)
	place(model, "VentPylon", Vector3.new(0.8, 9, 0.8), base, -size * 0.7, size * 0.4, "Metal", color.dark, { lift = 0.5, reflectance = 0.2 })
	ironBand(model, "VentPylonBand", base, -size * 0.7, 4.4, size * 0.4, 1.1, 1.1, color.accent)
	place(model, "VentPylonArm", Vector3.new(3, 0.4, 0.4), base, -size * 0.7 + 1, size * 0.4, "MetalDark", color.dark, { lift = 9.1 })
	place(model, "VentPylonLamp", Vector3.new(0.8, 0.8, 0.8), base, -size * 0.7 + 2.4, size * 0.4, "NeonAmber", color.glow, { lift = 8.9, canCollide = false })
	place(model, "VentPylonCap", Vector3.new(1.3, 0.3, 1.3), base, -size * 0.7, size * 0.4, "Cobblestone", color.base, { lift = 9.4 })
	place(model, "VentAsh", Vector3.new(9, 0.3, 7), base, size * 0.6, -size * 0.5, "Slate", color.dark, { lift = 0.2 })
	lantern(model, base, size * 0.62, size * 0.5, 7.2, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, size * 0.66, landmark.x * 41 + landmark.z * 13, color.dark)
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
			if index % 2 == 0 then
				local cap = place(model, "CraterRimCap", Vector3.new(width * 0.7, 0.5, radius * 0.16), base, x, z, "Cobblestone", color.base, { lift = height * 0.95 })
				cap.CFrame = base * CFrame.new(x, height * 0.98, z) * CFrame.Angles(0, angle + math.rad(90), math.rad(4))
			end
		end
	end
	place(model, "CraterFloor", Vector3.new(radius * 1.2, 0.5, radius * 1.2), base, 0, 0, "Slate", color.base)
	place(model, "CraterGlow", Vector3.new(radius * 0.5, 0.3, radius * 0.5), base, 0, 0, "NeonAmber", color.glow, { lift = 0.5, transparency = 0.25 })
	-- A stone stair down the near rim.
	for step = 1, 3 do
		place(model, "CraterStep", Vector3.new(8, 0.5, 2.6), base, 0, radius - 2 - step * 2.2, "Slate", color.dark, { lift = 0.6 + step * 0.5 })
	end
	for index = 1, 4 do
		local angle = math.rad(index * 90 + 30)
		place(model, "CraterRock", Vector3.new(3, 2, 3), base, math.cos(angle) * radius * 0.55, math.sin(angle) * radius * 0.55, "Rock", color.dark, { yaw = index * 33 })
	end
	place(model, "CraterSpireBase", Vector3.new(4, 0.6, 4), base, radius * 0.2, -radius * 0.18, "StoneDark", color.dark, { lift = 0.5 })
	place(model, "CraterSpire", Vector3.new(2, 7, 2), base, radius * 0.2, -radius * 0.18, "Crystal", color.accent, { lift = 1.1, yaw = 14 })
	place(model, "CraterSpireRing", Vector3.new(3, 0.25, 3), base, radius * 0.2, -radius * 0.18, "Iron", color.accent, { lift = 5.4, canCollide = false })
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
	lantern(model, base, -radius * 0.5, radius * 0.4, 8.4, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, radius * 0.7, landmark.x * 7 + landmark.z * 11, color.dark)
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
	place(model, "BowlInlayFrame", Vector3.new(radius * 0.66, 0.12, radius * 0.66), base, 0, 0, "Slate", color.dark, { lift = 1.15, canCollide = false })
	for index = 1, 8 do
		local angle = math.rad(index * 45)
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local height = 3.4 + (index % 3)
		place(model, "BowlRimFoot", Vector3.new(radius * 0.38, 0.5, 3), base, x, z, "StoneDark", color.dark, { yaw = index * 45 })
		place(model, "BowlRim", Vector3.new(radius * 0.34, height, 2.6), base, x, z, "Slate", color.dark, { lift = 0.5, yaw = index * 45 })
		capCourse(model, "BowlRimCap", base, x, z, radius * 0.4, 3.2, height + 0.5, "Cobblestone", color.base, math.rad(index * 45))
		place(model, "BowlRimLamp", Vector3.new(0.7, 0.4, 0.7), base, x, z, "NeonTeal", color.glow, { lift = height + 0.9, canCollide = false })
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
	-- Two entrance pylons with framed caps.
	for side = -1, 1, 2 do
		DetailKit.pillar(model, "BowlPylon", base, side * 5.5, -radius - 2, 7.4, {
			key = "Slate",
			color = color.dark,
			width = 1.8,
			finialColor = color.glow,
		})
		place(model, "BowlPylonLamp", Vector3.new(0.7, 0.5, 0.7), base, side * 5.5, -radius - 2, "NeonTeal", color.glow, { lift = 8.6, canCollide = false })
	end
	place(model, "BowlGateBeam", Vector3.new(13, 0.7, 1.2), base, 0, -radius - 2, "StoneDark", color.dark, { lift = 8.4 })
	lantern(model, base, 12, -radius - 1.4, 5.8, color.glow, { plinthColor = color.dark, material = "NeonTeal" })
	groundFinish(model, base, radius * 0.55, landmark.x * 19 + landmark.z * 23, color.dark)
end

-- A fallen beacon: a tilted mast, broken arm and a lit lens on the ground.
local function beacon(model, def, landmark, base)
	local color = paletteOf(def)
	local height = landmark.scale or 30
	place(model, "BeaconPad", Vector3.new(12, 1.2, 12), base, 0, 0, "Slate", color.dark)
	place(model, "BeaconPadTop", Vector3.new(9, 0.4, 9), base, 0, 0, "MetalDark", color.base, { lift = 1.2, reflectance = 0.1 })
	capCourse(model, "BeaconPadCap", base, 0, 0, 12.6, 12.6, 1.2, "Cobblestone", color.base)
	place(model, "BeaconMastFoot", Vector3.new(4.4, 0.8, 4.4), base, 0, 0, "StoneDark", color.dark, { lift = 1.6 })
	local mast = place(model, "BeaconMast", Vector3.new(2.4, height, 2.4), base, 0, 0, "Metal", color.dark, { lift = 2.4, reflectance = 0.25 })
	mast.CFrame = base * CFrame.new(0, height * 0.5 + 1.2, 0) * CFrame.Angles(math.rad(9), 0, math.rad(-6))
	ironBand(model, "BeaconMastBandA", base, 0, 6, 0, 3, 3, color.accent)
	ironBand(model, "BeaconMastBandB", base, -0.6, height * 0.6, 0, 3, 3, color.accent)
	place(model, "BeaconRingA", Vector3.new(4, 0.5, 4), base, 0, 0, "MetalDark", color.base, { lift = 7, reflectance = 0.2 })
	place(model, "BeaconRingB", Vector3.new(3.4, 0.5, 3.4), base, 0, 0, "MetalDark", color.base, { lift = height * 0.55, reflectance = 0.2 })
	place(model, "BeaconLensFrame", Vector3.new(4.4, 4.4, 4.4), base, 1.2, 0, "Iron", color.dark, { lift = height * 0.72, canCollide = false })
	place(model, "BeaconLens", Vector3.new(3.6, 3.6, 3.6), base, 1.2, 0, "NeonTeal", color.glow, { lift = height * 0.72, canCollide = false })
	place(model, "BeaconLensCap", Vector3.new(4.2, 0.4, 4.2), base, 1.2, 0, "Cobblestone", color.base, { lift = height * 0.72 + 3.6, canCollide = false })
	BuildKit.light(model:FindFirstChild("BeaconLens"), color.glow, 1.6, 26, false)
	place(model, "BeaconArm", Vector3.new(11, 1, 1), base, -6, 3, "Metal", color.dark, { lift = 0.8, reflectance = 0.2, yaw = 28 })
	ironBand(model, "BeaconArmBandA", base, -3.6, 1.1, 1.6, 1.3, 1.3, color.accent)
	ironBand(model, "BeaconArmBandB", base, -6.6, 1.1, 0, 1.3, 1.3, color.accent)
	place(model, "BeaconDebrisA", Vector3.new(4, 0.6, 2.4), base, 5, -4, "MetalDark", color.base, { yaw = -18 })
	place(model, "BeaconDebrisB", Vector3.new(3, 0.5, 1.6), base, -4, -5, "MetalDark", color.base, { yaw = 42 })
	place(model, "BeaconCable", Vector3.new(0.4, 0.4, 9), base, -2.4, 4, "MetalDark", color.dark, { yaw = 12 })
	place(model, "BeaconCrate", Vector3.new(2, 1.6, 2), base, 3.6, -2, "WoodPlanks", color.base, { yaw = 16 })
	place(model, "BeaconCrystalBase", Vector3.new(2.4, 0.4, 2.4), base, 4.4, 2.6, "StoneDark", color.dark)
	place(model, "BeaconCrystal", Vector3.new(1.6, 4, 1.6), base, 4.4, 2.6, "Crystal", color.accent, { lift = 0.4, yaw = 22 })
	for index = 1, 3 do
		place(model, "BeaconRock", Vector3.new(2.4, 1.4, 2), base, -8 + index * 6, -7 - index, "Rock", color.dark, { yaw = index * 31 })
	end
	groundFinish(model, base, 9, landmark.x * 43 + landmark.z * 7, color.dark)
end

-- A geothermal stack: metal hall, chimney with glowing slots and a lamp.
local function stack(model, def, landmark, base)
	local color = paletteOf(def)
	local size = landmark.scale or 28
	place(model, "StackPad", Vector3.new(size * 0.9, 1.4, size * 0.9), base, 0, 0, "Slate", color.dark)
	capCourse(model, "StackPadCap", base, 0, 0, size * 0.94, size * 0.94, 1.4, "Cobblestone", color.base)
	place(model, "StackHall", Vector3.new(size * 0.7, 9, size * 0.5), base, 2, 0, "Metal", color.base, { lift = 1.4, reflectance = 0.2 })
	-- Panel strips and a framed door on the hall.
	for index = 1, 2 do
		place(model, "StackPanel", Vector3.new(0.25, 7.6, size * 0.52), base, 2 - size * 0.18 + index * size * 0.24, 0, "MetalDark", color.dark, { lift = 2.1, canCollide = false })
	end
	place(model, "StackDoor", Vector3.new(4, 5.4, 0.3), base, 2, size * 0.25 + 0.2, "MetalDark", color.dark, { lift = 1.4 })
	doorFrame(model, "StackDoorFrame", base, 2, size * 0.25 + 0.25, 4, 5.4, 1.4, "Iron", color.accent)
	windowFrame(model, "StackWindowFrame", base, -size * 0.16, size * 0.25 + 0.2, 3, 2, 8, "Iron", color.accent)
	place(model, "StackWindow", Vector3.new(3, 2, 0.24), base, -size * 0.16, size * 0.25 + 0.14, "Glass", color.glow, { lift = 8, transparency = 0.3 })
	pitchedRoof(model, "StackHallRoof", base, 2, 0, size * 0.76, size * 0.56, 2.2, 10.4, "Metal", color.dark)
	place(model, "StackChimneyFoot", Vector3.new(7.2, 0.6, 7.2), base, -size * 0.22, 0, "StoneDark", color.dark, { lift = 1.4 })
	place(model, "StackChimneyA", Vector3.new(6, size * 0.6, 6), base, -size * 0.22, 0, "Metal", color.dark, { lift = 2, reflectance = 0.25 })
	place(model, "StackChimneyB", Vector3.new(5, size * 0.4, 5), base, -size * 0.22, 0, "MetalDark", color.base, { lift = 2 + size * 0.6, reflectance = 0.2 })
	for index = 1, 3 do
		ironBand(model, "StackChimneyBand", base, -size * 0.22, 2 + size * 0.22 * index, 0, 6.2, 6.2, color.accent)
	end
	place(model, "StackCap", Vector3.new(6.4, 0.7, 6.4), base, -size * 0.22, 0, "Metal", color.accent, { lift = 2 + size, reflectance = 0.25 })
	place(model, "StackCapLamp", Vector3.new(2.2, 0.4, 2.2), base, -size * 0.22, 0, "NeonAmber", color.glow, { lift = 2.7 + size, canCollide = false })
	for index = 1, 3 do
		place(model, "StackSlot", Vector3.new(0.4, 1.4, 4), base, -size * 0.22 + 2.9, 0, "NeonAmber", color.glow, {
			lift = 4 + index * 4,
			canCollide = false,
		})
	end
	place(model, "StackPipe", Vector3.new(size * 0.6, 1.6, 1.6), base, size * 0.1, size * 0.3, "Metal", color.dark, { lift = 7.4, reflectance = 0.2 })
	ironBand(model, "StackPipeBand", base, size * 0.1, 8.2, size * 0.3, 1.2, 2, color.accent)
	place(model, "StackValve", Vector3.new(2.4, 2.4, 2.4), base, size * 0.42, size * 0.3, "Copper", color.accent, { lift = 6.2, shape = Enum.PartType.Ball })
	place(model, "StackLadder", Vector3.new(0.9, 9, 0.2), base, size * 0.3, -size * 0.24, "MetalDark", color.dark, { lift = 1.4 })
	for rung = 1, 4 do
		place(model, "StackRung", Vector3.new(1.2, 0.14, 0.14), base, size * 0.3, -size * 0.24, "Metal", color.dark, { lift = 2.4 + rung * 2 })
	end
	place(model, "StackVent", Vector3.new(3, 0.4, 3), base, -size * 0.22, 0, "NeonAmber", color.glow, { lift = 2.7 + size, canCollide = false })
	DetailKit.crate(model, base * CFrame.new(size * 0.42, 0, -size * 0.3) * CFrame.Angles(0, 0.28, 0), 2.1, { color = color.dark })
	DetailKit.barrel(model, base * CFrame.new(-size * 0.42, 0, size * 0.3), 1.9, { color = color.dark })
	lantern(model, base, size * 0.34, size * 0.34, 6.6, color.glow, { plinthColor = color.dark })
	groundFinish(model, base, size * 0.5, landmark.x * 11 + landmark.z * 43, color.dark)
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
