--!nocheck
-- Regions. Meadowlands is fully playable in this milestone. The other five
-- regions carry real data but are marked available = false: the map screen
-- shows them as locked with the milestone note and the server refuses travel.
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
		blurb = "Green hills, old field ruins and easy surface finds. The outpost sits in the middle.",
		accent = Color3.fromRGB(126, 176, 120),
		center = Vector3.new(0, 0, 0),
		size = Vector3.new(760, 120, 760),
		spawn = Vector3.new(0, 6, 0),
		families = { "instrument", "expedition", "fossil", "meteor", "crystal", "machine", "culture", "anomaly" },
		rarityWeights = { standard = 5800, unusual = 2400, rare = 1200, exceptional = 450, legendary = 150 },
		zones = {
			fields = { id = "fields", name = "Survey Fields", blurb = "Open ground, easy signals.", center = Vector3.new(-110, 0, -140), radius = 190, lockedByDefault = false },
			creek = { id = "creek", name = "Creek Dig", blurb = "Wet banks and older ruins. Tutorial unlock.", center = Vector3.new(150, 0, 150), radius = 175, lockedByDefault = true },
		},
	},
	desert = {
		id = "desert",
		name = "Dustfall Desert",
		available = false,
		note = "World expansion (M3)",
		blurb = "Dunes over buried structures. Sandstorms change the scan band.",
		accent = Color3.fromRGB(206, 164, 96),
		families = { "fossil", "instrument", "expedition" },
		rarityWeights = { standard = 5200, unusual = 2600, rare = 1400, exceptional = 600, legendary = 180, mythic = 20 },
	},
	frostline = {
		id = "frostline",
		name = "Frostline",
		available = false,
		note = "World expansion (M3)",
		blurb = "Snow cliffs and frozen caves. Cold-weather gear opens the lower caves.",
		accent = Color3.fromRGB(148, 190, 214),
		families = { "fossil", "expedition", "machine" },
		rarityWeights = { standard = 5100, unusual = 2600, rare = 1500, exceptional = 650, legendary = 130, mythic = 20 },
	},
	overgrown = {
		id = "overgrown",
		name = "Overgrown Ruins",
		available = false,
		note = "World expansion (M3)",
		blurb = "Collapsed temples under dense growth. Navigation is the challenge.",
		accent = Color3.fromRGB(118, 158, 110),
		families = { "machine", "instrument", "culture" },
		rarityWeights = { standard = 5000, unusual = 2600, rare = 1500, exceptional = 700, legendary = 180, mythic = 20 },
	},
	voltic = {
		id = "voltic",
		name = "Voltic Basin",
		available = false,
		note = "World expansion (M3)",
		blurb = "Volcanic rock and geothermal plants. Heat gear required.",
		accent = Color3.fromRGB(214, 112, 76),
		families = { "crystal", "machine", "meteor" },
		rarityWeights = { standard = 4900, unusual = 2600, rare = 1600, exceptional = 700, legendary = 170, mythic = 25 },
	},
	astral = {
		id = "astral",
		name = "Astral Crater",
		available = false,
		note = "World expansion (M3)",
		blurb = "Meteor landscape with low-gravity pockets. The endgame survey.",
		accent = Color3.fromRGB(160, 132, 224),
		families = { "meteor", "anomaly", "crystal" },
		rarityWeights = { standard = 4400, unusual = 2600, rare = 1700, exceptional = 800, legendary = 240, mythic = 45, exotic = 12, unknown = 4 },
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

return Regions
