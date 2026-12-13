--!nocheck
-- Juice: the tuning for feedback and motion. Nothing here changes a drop, a
-- price or a saved value. The effect pools read their caps from this file, so
-- the budget has one source.
local Juice = {}

-- Fixed pool sizes, built once at boot. No effect instance is made later.
Juice.limits = {
	dust = 16,
	sparks = 24,
	machine = 8,
	ring = 1,
	relic = 2,
	coin = 6,
}

-- How long each effect lives, in seconds.
Juice.durations = {
	dust = 0.55,
	spark = 0.7,
	machinePuff = 0.9,
	ringFade = 0.45,
	shake = 0.3,
	coin = 0.55,
	flash = 0.6,
}

-- The loot moment: rise, spin, then fly to the player. The sum must stay
-- under 1.5 seconds, and a tap skips straight to the end.
Juice.loot = {
	rise = 0.55,
	hold = 0.4,
	fly = 0.35,
}

function Juice.lootSeconds()
	return Juice.loot.rise + Juice.loot.hold + Juice.loot.fly
end

-- Region arrival: fade, name card, fade back. Under one second in total.
Juice.region = {
	fadeIn = 0.15,
	hold = 0.55,
	fadeOut = 0.25,
}

function Juice.regionSeconds()
	return Juice.region.fadeIn + Juice.region.hold + Juice.region.fadeOut
end

-- The dig ring: one flat ring of segments on the mound.
Juice.ring = {
	segments = 12,
	-- Around the mound, not through it: the widest mound is about 11 studs.
	radius = 5.6,
	height = 0.15,
}

-- One small looping motion per machine. The cycle time also sets when the dust
-- puff fires, so the puff always lands at the end of a cycle.
Juice.machine = {
	gear = { cycle = 3.0, speed = 2.0 },
	wheel = { cycle = 2.4, speed = 2.6 },
	hammer = { cycle = 1.6, speed = 3.2 },
	pulse = { cycle = 2.4, speed = 2.4 },
}

Juice.machineMotion = { "gear", "wheel", "hammer", "pulse" }

function Juice.machineKinds()
	return Juice.machineMotion
end

-- Stars are a count of small star glyphs, never an emoji. One to five.
Juice.stars = {
	standard = 1,
	unusual = 2,
	rare = 2,
	exceptional = 3,
	legendary = 3,
	mythic = 4,
	exotic = 4,
	unknown = 5,
}

function Juice.starsFor(rarityId)
	return Juice.stars[rarityId] or 1
end

-- The short, quiet sound that marks each rarity. Cubed into three steps so a
-- rare find sounds different from a common one without getting loud.
Juice.rarityCue = {
	standard = "rarity",
	unusual = "rarity",
	rare = "rarity",
	exceptional = "rarityHigh",
	legendary = "rarityHigh",
	mythic = "rarityTop",
	exotic = "rarityTop",
	unknown = "rarityTop",
}

function Juice.cueForRarity(rarityId)
	return Juice.rarityCue[rarityId] or "rarity"
end

-- Every cue the effects use, by meaning.
Juice.cues = {
	dig = "dig",
	digDone = "digDone",
	machine = "machine",
	prestige = "prestige",
	purchase = "purchase",
	coin = "coin",
	travel = "travel",
}

-- Colours the counter flashes when a sale pays. Kept here so the HUD and the
-- effects use the same gold.
Juice.gold = "gold"

-- Caps that are not part pools but still keep the frame work small.
Juice.machineBind = 40
Juice.machineCueSeconds = 2
Juice.machineCueRange = 22

return Juice
