--!nocheck
-- Six playable regions. Each entry carries its palette, landmark plan, spawn
-- pad, travel gate, unlock requirements, site mix and published odds.
-- Positions are LOCAL to the region centre; Regions.world() converts them.
local Regions = {}

Regions.order = {
	"meadowlands",
	"desert",
	"frostline",
	"overgrown",
	"voltic",
	"astral",
}

Regions.defs = {
	meadowlands = {
		id = "meadowlands",
		name = "Meadowlands",
		available = true,
		depth = 1,
		blurb = "Green hills, old field ruins and easy surface finds. The outpost sits in the middle.",
		knownFor = "Starter ground. Every family appears, no tier above Legendary.",
		accent = Color3.fromRGB(126, 176, 120),
		center = Vector3.new(0, 0, 0),
		size = Vector3.new(760, 120, 760),
		spawn = Vector3.new(0, 6, 12),
		spawnLocal = { x = 0, z = 12 },
		ground = { color = Color3.fromRGB(96, 132, 78), material = "Grass" },
		palette = {
			base = Color3.fromRGB(126, 176, 120),
			accent = Color3.fromRGB(242, 166, 59),
			dark = Color3.fromRGB(76, 100, 74),
			glow = Color3.fromRGB(63, 208, 201),
		},
		families = { "instrument", "expedition", "fossil", "meteor", "crystal", "machine", "culture", "anomaly" },
		rarityWeights = { standard = 5800, unusual = 2400, rare = 1200, exceptional = 450, legendary = 150 },
		zones = {
			fields = { id = "fields", name = "Survey Fields", blurb = "Open ground, easy signals.", center = Vector3.new(-110, 0, -140), radius = 190, lockedByDefault = false },
			creek = { id = "creek", name = "Creek Dig", blurb = "Wet banks and older ruins. Tutorial unlock.", center = Vector3.new(150, 0, 150), radius = 175, lockedByDefault = true },
		},
		unlock = nil,
		-- Base mood: the values the place was built with. Atmosphere.lua
		-- snapshots them on join, so returning here restores exactly this.
		mood = {
			fogStart = 0,
			fogEnd = 100000,
			fogColor = Color3.fromRGB(192, 200, 208),
			density = 0.3,
			haze = 1.5,
			color = Color3.fromRGB(224, 217, 201),
			decay = Color3.fromRGB(107, 102, 92),
			glare = 0.1,
			tint = Color3.fromRGB(255, 252, 242),
		},
		sky = {
			clockTime = 15,
			brightness = 2,
			ambient = Color3.fromRGB(51, 56, 61),
			outdoorAmbient = Color3.fromRGB(117, 128, 138),
			exposure = 0.2,
		},
	},
	desert = {
		id = "desert",
		name = "Dustfall Desert",
		available = true,
		depth = 2,
		blurb = "Dunes over buried structures and dry canyons. Sandstorms change the scan band.",
		knownFor = "Fossils and ancient instruments inside sealed caches.",
		accent = Color3.fromRGB(206, 164, 96),
		center = Vector3.new(4000, 0, 0),
		size = Vector3.new(780, 120, 780),
		spawn = Vector3.new(4000, 6, 210),
		spawnLocal = { x = 0, z = 210 },
		ground = { color = Color3.fromRGB(210, 178, 124), material = "Sand" },
		palette = {
			base = Color3.fromRGB(210, 178, 124),
			accent = Color3.fromRGB(224, 146, 86),
			dark = Color3.fromRGB(126, 98, 68),
			glow = Color3.fromRGB(250, 196, 110),
		},
		families = { "fossil", "instrument", "expedition", "culture", "crystal", "machine", "meteor", "anomaly" },
		rarityWeights = { standard = 5000, unusual = 2600, rare = 1400, exceptional = 650, legendary = 280, mythic = 70 },
		landmarks = {
			{ kind = "ruin", x = -170, z = -150, scale = 22, label = "Sunken Colonnade" },
			{ kind = "dune", x = 150, z = -190, scale = 44, label = "Glass Dune" },
			{ kind = "wall", x = -40, z = 120, scale = 28, label = "Dry Canyon" },
			{ kind = "tower", x = -250, z = 110, scale = 24, label = "Survey Derrick" },
			{ kind = "field", x = 230, z = 60, scale = 15, label = "Cache Ring" },
		},
		siteCount = 20,
		siteMix = { { type = "buried", weight = 30 }, { type = "fossil", weight = 25 }, { type = "cache", weight = 15 }, { type = "structure", weight = 15 }, { type = "surface", weight = 10 }, { type = "crystal", weight = 5 } },
		blocked = {},
		gate = { x = 0, z = 240 },
		hazard = "sandstorm",
		unlock = { cash = 3500, equipment = "reinforced_storage", research = "region_dustfall" },
		-- Warm dust hanging in the air; the sun is low and wide.
		mood = {
			fogStart = 80,
			fogEnd = 620,
			fogColor = Color3.fromRGB(219, 199, 158),
			density = 0.42,
			haze = 2.4,
			color = Color3.fromRGB(219, 199, 158),
			decay = Color3.fromRGB(128, 107, 77),
			glare = 0.12,
			tint = Color3.fromRGB(255, 246, 228),
		},
		sky = {
			clockTime = 14,
			brightness = 2.1,
			ambient = Color3.fromRGB(66, 61, 51),
			outdoorAmbient = Color3.fromRGB(140, 128, 107),
			exposure = 0.25,
		},
	},
	frostline = {
		id = "frostline",
		name = "Frostline",
		available = true,
		depth = 3,
		blurb = "Snow cliffs, ice caves and abandoned research huts. The far cliffs need cold gear.",
		knownFor = "Preserved specimens and ice-locked artefacts.",
		accent = Color3.fromRGB(148, 190, 214),
		center = Vector3.new(-4000, 0, 0),
		size = Vector3.new(780, 140, 780),
		spawn = Vector3.new(-4000, 6, 210),
		spawnLocal = { x = 0, z = 210 },
		ground = { color = Color3.fromRGB(226, 235, 242), material = "Snow" },
		palette = {
			base = Color3.fromRGB(226, 235, 242),
			accent = Color3.fromRGB(120, 176, 206),
			dark = Color3.fromRGB(96, 112, 128),
			glow = Color3.fromRGB(150, 226, 236),
		},
		families = { "fossil", "expedition", "machine", "crystal", "instrument", "culture", "meteor", "anomaly" },
		rarityWeights = { standard = 4910, unusual = 2600, rare = 1450, exceptional = 720, legendary = 300, exotic = 20 },
		landmarks = {
			{ kind = "spire", x = -170, z = -150, scale = 34, label = "Ice Spire Field" },
			{ kind = "hut", x = 130, z = -170, scale = 20, label = "Frozen Research Hut" },
			{ kind = "cave", x = -40, z = 140, scale = 26, label = "Blue Crevasse" },
			{ kind = "shrine", x = -240, z = 80, scale = 18, label = "Cliff Shrine" },
			{ kind = "tower", x = 220, z = 110, scale = 22, label = "Cold Signal Mast" },
		},
		siteCount = 20,
		siteMix = { { type = "surface", weight = 20 }, { type = "buried", weight = 20 }, { type = "crystal", weight = 20 }, { type = "structure", weight = 15 }, { type = "cache", weight = 15 }, { type = "fossil", weight = 10 } },
		deep = { count = 6, equipment = "thermal_field_suit", label = "Far Cliffs" },
		blocked = {},
		gate = { x = 0, z = 240 },
		hazard = "cold",
		unlock = { cash = 12000, equipment = "portable_generator", research = "region_frostline" },
		-- Cold blue fog and a pale, high sun.
		mood = {
			fogStart = 60,
			fogEnd = 520,
			fogColor = Color3.fromRGB(184, 209, 235),
			density = 0.38,
			haze = 2.0,
			color = Color3.fromRGB(184, 209, 235),
			decay = Color3.fromRGB(77, 92, 115),
			glare = 0.08,
			tint = Color3.fromRGB(235, 247, 255),
		},
		sky = {
			clockTime = 11,
			brightness = 1.9,
			ambient = Color3.fromRGB(51, 58, 66),
			outdoorAmbient = Color3.fromRGB(128, 140, 150),
			exposure = 0.15,
		},
	},
	overgrown = {
		id = "overgrown",
		name = "Overgrown Ruins",
		available = true,
		depth = 4,
		blurb = "Collapsed temples under dense growth. A wall maze hides the inner chambers.",
		knownFor = "Mechanical relics in hidden chambers. One shortcut opens late.",
		accent = Color3.fromRGB(118, 158, 110),
		center = Vector3.new(0, 0, 4000),
		size = Vector3.new(800, 140, 800),
		spawn = Vector3.new(0, 6, 250),
		spawnLocal = { x = 0, z = 250 },
		ground = { color = Color3.fromRGB(88, 118, 76), material = "Ground" },
		palette = {
			base = Color3.fromRGB(86, 116, 74),
			accent = Color3.fromRGB(150, 186, 108),
			dark = Color3.fromRGB(62, 78, 58),
			glow = Color3.fromRGB(220, 236, 140),
		},
		families = { "machine", "instrument", "culture", "fossil", "crystal", "expedition", "anomaly", "meteor" },
		rarityWeights = { standard = 4800, unusual = 2600, rare = 1500, exceptional = 750, legendary = 300, mythic = 45, exotic = 5 },
		landmarks = {
			{ kind = "temple", x = 0, z = -190, scale = 26, label = "Temple Gate" },
			{ kind = "maze", x = 0, z = -20, scale = 130, label = "Vine Maze" },
			{ kind = "arch", x = -230, z = 150, scale = 22, label = "Root Arch" },
			{ kind = "ruin", x = 220, z = -110, scale = 20, label = "Sunken Courtyard" },
			{ kind = "tower", x = 210, z = 170, scale = 20, label = "Overlook" },
		},
		siteCount = 20,
		siteMix = { { type = "structure", weight = 30 }, { type = "buried", weight = 20 }, { type = "cache", weight = 20 }, { type = "surface", weight = 15 }, { type = "fossil", weight = 10 }, { type = "crystal", weight = 5 } },
		blocked = {},
		gate = { x = 0, z = 280 },
		shortcut = { x = 0, z = 100, label = "Vine Gate", discoveriesNeeded = 2 },
		hazard = "maze",
		unlock = { cash = 35000, equipment = "recovery_cart", research = "region_overgrown" },
		-- Green haze under a canopy.
		mood = {
			fogStart = 70,
			fogEnd = 560,
			fogColor = Color3.fromRGB(168, 199, 153),
			density = 0.44,
			haze = 2.2,
			color = Color3.fromRGB(168, 199, 153),
			decay = Color3.fromRGB(66, 102, 61),
			glare = 0.1,
			tint = Color3.fromRGB(242, 255, 235),
		},
		sky = {
			clockTime = 13,
			brightness = 1.8,
			ambient = Color3.fromRGB(46, 56, 44),
			outdoorAmbient = Color3.fromRGB(120, 136, 112),
			exposure = 0.2,
		},
	},
	voltic = {
		id = "voltic",
		name = "Voltic Basin",
		available = true,
		depth = 5,
		blurb = "Volcanic rock, mineral fields and geothermal plants. Heat drains coolant.",
		knownFor = "Crystal relics and heat-locked caldera sites.",
		accent = Color3.fromRGB(214, 112, 76),
		center = Vector3.new(0, 0, -4000),
		size = Vector3.new(780, 140, 780),
		spawn = Vector3.new(0, 6, 220),
		spawnLocal = { x = 0, z = 220 },
		ground = { color = Color3.fromRGB(62, 54, 56), material = "Basalt" },
		palette = {
			base = Color3.fromRGB(62, 54, 56),
			accent = Color3.fromRGB(214, 112, 76),
			dark = Color3.fromRGB(38, 34, 36),
			glow = Color3.fromRGB(255, 156, 72),
		},
		families = { "crystal", "machine", "meteor", "anomaly", "instrument", "expedition", "fossil", "culture" },
		rarityWeights = { standard = 4600, unusual = 2600, rare = 1550, exceptional = 790, legendary = 350, mythic = 80, exotic = 25, unknown = 5 },
		landmarks = {
			{ kind = "stack", x = -180, z = -140, scale = 28, label = "Geothermal Stack" },
			{ kind = "columns", x = 150, z = -170, scale = 26, label = "Basalt Columns" },
			{ kind = "vent", x = 0, z = 120, scale = 22, label = "Ash Vent Field" },
			{ kind = "hut", x = -240, z = 120, scale = 18, label = "Coolant Station" },
			{ kind = "crater", x = 220, z = 110, scale = 40, label = "Caldera Rim" },
		},
		siteCount = 20,
		siteMix = { { type = "crystal", weight = 30 }, { type = "anomaly", weight = 20 }, { type = "structure", weight = 20 }, { type = "buried", weight = 15 }, { type = "surface", weight = 10 }, { type = "cache", weight = 5 } },
		deep = { count = 6, equipment = "heat_shield_rig", label = "Caldera Floor" },
		blocked = {
			{ x = -80, z = -40, radius = 40 },
			{ x = 120, z = 60, radius = 34 },
			{ x = -190, z = -20, radius = 30 },
		},
		gate = { x = 0, z = 250 },
		hazard = "heat",
		unlock = { cash = 90000, equipment = "portable_generator", research = "region_voltic" },
		-- Red heat haze over black rock.
		mood = {
			fogStart = 60,
			fogEnd = 500,
			fogColor = Color3.fromRGB(184, 128, 107),
			density = 0.4,
			haze = 2.1,
			color = Color3.fromRGB(184, 128, 107),
			decay = Color3.fromRGB(115, 66, 51),
			glare = 0.16,
			tint = Color3.fromRGB(255, 242, 230),
		},
		sky = {
			clockTime = 16.5,
			brightness = 1.9,
			ambient = Color3.fromRGB(56, 40, 36),
			outdoorAmbient = Color3.fromRGB(130, 100, 88),
			exposure = 0.3,
		},
	},
	astral = {
		id = "astral",
		name = "Astral Crater",
		available = true,
		depth = 6,
		blurb = "Meteor landscape with low-gravity pockets and glowing minerals. Endgame survey.",
		knownFor = "Anomaly fragments and exotic relics. Deep signals need the Anomaly Lens.",
		accent = Color3.fromRGB(160, 132, 224),
		center = Vector3.new(4000, 0, 4000),
		size = Vector3.new(800, 140, 800),
		spawn = Vector3.new(4000, 6, 230),
		spawnLocal = { x = 0, z = 230 },
		ground = { color = Color3.fromRGB(58, 52, 68), material = "Slate" },
		palette = {
			base = Color3.fromRGB(58, 52, 68),
			accent = Color3.fromRGB(160, 132, 224),
			dark = Color3.fromRGB(36, 32, 44),
			glow = Color3.fromRGB(150, 236, 220),
		},
		families = { "meteor", "anomaly", "crystal", "instrument", "expedition", "machine", "culture", "fossil" },
		rarityWeights = { standard = 4000, unusual = 2500, rare = 1700, exceptional = 950, legendary = 550, mythic = 200, exotic = 70, unknown = 30 },
		landmarks = {
			{ kind = "crater", x = 0, z = -190, scale = 52, label = "Crater Rim" },
			{ kind = "bowl", x = 150, z = 120, scale = 44, label = "Low-Gravity Bowl" },
			{ kind = "beacon", x = -200, z = -110, scale = 30, label = "Fallen Beacon" },
			{ kind = "field", x = -120, z = 180, scale = 20, label = "Glow Fields" },
			{ kind = "spire", x = 220, z = -120, scale = 30, label = "Impact Spire" },
		},
		siteCount = 20,
		siteMix = { { type = "anomaly", weight = 30 }, { type = "crystal", weight = 20 }, { type = "surface", weight = 15 }, { type = "buried", weight = 15 }, { type = "structure", weight = 10 }, { type = "cache", weight = 10 } },
		deep = { count = 6, equipment = "anomaly_lens", label = "Crater Core" },
		blocked = {
			{ x = 0, z = -190, radius = 46 },
		},
		gate = { x = 0, z = 260 },
		lowGravity = { x = 150, z = 120, radius = 90, multiplier = 0.45 },
		hazard = "gravity",
		unlock = { cash = 240000, equipment = "quantum_array", research = "region_astral" },
		-- Purple night: dark air, a low blue-violet glow.
		mood = {
			fogStart = 90,
			fogEnd = 700,
			fogColor = Color3.fromRGB(117, 107, 158),
			density = 0.3,
			haze = 1.6,
			color = Color3.fromRGB(117, 107, 158),
			decay = Color3.fromRGB(56, 51, 102),
			glare = 0.14,
			tint = Color3.fromRGB(240, 235, 255),
		},
		sky = {
			clockTime = 0,
			brightness = 1.2,
			ambient = Color3.fromRGB(34, 30, 44),
			outdoorAmbient = Color3.fromRGB(70, 66, 92),
			exposure = 0.35,
		},
	},
}

function Regions.get(id)
	return Regions.defs[id]
end

-- Sum of a region weight table, used by the published odds display.
function Regions.weightTotal(weights)
	local total = 0
	for _, weight in pairs(weights or {}) do
		total = total + weight
	end
	return total
end

-- Local region coordinates to world position.
function Regions.world(def, x, z, y)
	if not def then
		return Vector3.new(0, 0, 0)
	end
	local center = def.center or Vector3.new(0, 0, 0)
	return Vector3.new(center.X + (x or 0), y or 0, center.Z + (z or 0))
end

function Regions.gateWorld(def)
	local gate = def and def.gate
	if not gate then
		return nil
	end
	return Regions.world(def, gate.x, gate.z, 0)
end

function Regions.spawnWorld(def)
	return def and def.spawn or Vector3.new(0, 6, 12)
end

function Regions.halfSize(def)
	return (def and def.size and def.size.X or 760) * 0.5
end

return Regions
