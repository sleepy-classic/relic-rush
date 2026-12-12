--!nocheck
-- The relic catalogue: 96 original relics, 12 per family.
-- Row order: id, name, family, rarity, base sale value, research points,
-- site types, regions, description. No duplicates and no borrowed names.
local Rarities = require(script.Parent.Rarities)
local Families = require(script.Parent.Families)
local SiteTypes = require(script.Parent.SiteTypes)

local ROWS = {
	-- Ancient Instruments -----------------------------------------------------
	{ "sextant_shard", "Brass Sextant Shard", "instrument", "standard", 95, 6, { "surface", "structure" }, { "meadowlands" }, "A bent arc of a navigator's sextant, still warm to the touch." },
	{ "river_reed_flute", "River-Reed Flute", "instrument", "standard", 88, 5, { "buried", "surface" }, { "meadowlands" }, "Four holes drilled by hand into a hollow reed stem." },
	{ "bell_clapper", "Oxide Bell Clapper", "instrument", "standard", 105, 7, { "structure", "buried" }, { "desert" }, "Green-black clapper from a bell nobody can find." },
	{ "tuning_fork", "Silver Tuning Fork", "instrument", "unusual", 240, 15, { "structure" }, { "meadowlands" }, "Holds a note for longer than the room should allow." },
	{ "wind_harp", "Fractured Wind Harp", "instrument", "unusual", 265, 17, { "surface", "structure" }, { "frostline" }, "Cracked frame strung with wire that hums in cold wind." },
	{ "drum_ring", "Ceremonial Drum Ring", "instrument", "rare", 620, 34, { "buried", "structure" }, { "meadowlands" }, "A tension ring with a rhythm cut into its rim." },
	{ "sun_dial", "Sun-Dial Gear Plate", "instrument", "rare", 680, 38, { "surface", "structure" }, { "overgrown" }, "Tooth-edged plate marked for hours that no longer match." },
	{ "horn_bell", "Deep Horn Bell", "instrument", "exceptional", 1650, 82, { "structure" }, { "meadowlands" }, "A horn-bell mouth that turns a shout into a low chord." },
	{ "temple_resonator", "Temple Resonator", "instrument", "exceptional", 1850, 95, { "structure", "buried" }, { "overgrown" }, "Hollow bronze vessel tuned to one hidden chamber." },
	{ "echo_lyre", "Echo Lyre Frame", "instrument", "legendary", 4600, 210, { "structure" }, { "meadowlands" }, "The frame survived; the strings did not. It still answers sound." },
	{ "chime_altar", "Seven-Tone Chime Altar", "instrument", "mythic", 12800, 620, { "structure", "buried" }, { "astral" }, "Seven suspended rods that ring in a sequence nobody has finished." },
	{ "singing_obelisk", "Singing Obelisk Core", "instrument", "unknown", 36000, 1900, { "anomaly", "structure" }, { "astral" }, "A stone core that produces its own quiet, steady note." },

	-- Lost Expedition Gear ---------------------------------------------------
	{ "canteen_lid", "Battered Canteen Lid", "expedition", "standard", 82, 5, { "surface", "cache" }, { "meadowlands" }, "Dented lid with a team number scratched into the rim." },
	{ "map_case", "Tin Map Case", "expedition", "standard", 96, 6, { "cache", "surface" }, { "meadowlands" }, "Sealed case. The maps inside are pulp, the case is perfect." },
	{ "boot_cleat", "Ice Boot Cleat", "expedition", "standard", 110, 8, { "surface", "cache" }, { "frostline" }, "Spiked cleat worn down to a smooth crescent." },
	{ "signal_lamp", "Rusted Signal Lamp", "expedition", "unusual", 225, 14, { "cache" }, { "meadowlands" }, "Shutter still opens. The wick is a fossil of itself." },
	{ "rope_reel", "Expedition Rope Reel", "expedition", "unusual", 255, 16, { "cache", "surface" }, { "overgrown" }, "Reel and rope fused into one solid coil by weather." },
	{ "altitude_gauge", "Brass Altitude Gauge", "expedition", "rare", 590, 32, { "cache", "structure" }, { "meadowlands" }, "The needle stopped at a height this valley does not have." },
	{ "field_journal", "Water-Logged Journal", "expedition", "rare", 640, 36, { "cache" }, { "desert" }, "Pages welded together, but the cover notes are readable." },
	{ "camp_stove", "Folding Camp Stove", "expedition", "exceptional", 1520, 76, { "cache" }, { "meadowlands" }, "Folds into a plate. Still smells faintly of fuel." },
	{ "survey_scope", "Surveyor's Long Scope", "expedition", "exceptional", 1780, 92, { "cache", "structure" }, { "frostline" }, "Long brass tube with a cracked but usable lens." },
	{ "captain_compass", "Midnight Compass", "expedition", "legendary", 5200, 240, { "cache", "surface" }, { "meadowlands" }, "Points at a fixed star that is not in the sky." },
	{ "radio_pack", "Lost Radio Backpack", "expedition", "mythic", 13200, 650, { "cache" }, { "voltic" }, "Dead set, fused wiring. It clicks when the ground shakes." },
	{ "flare_launcher", "Signal Flare Launcher", "expedition", "exotic", 29500, 1500, { "cache", "surface" }, { "astral" }, "Launcher with one cartridge that is warm and unspent." },

	-- Fossils and Preserved Specimens ---------------------------------------
	{ "ammonite_coil", "Ammonite Coil", "fossil", "standard", 90, 6, { "fossil", "surface" }, { "meadowlands" }, "A tight spiral shell with clean chamber lines." },
	{ "fern_slab", "Fern Imprint Slab", "fossil", "standard", 85, 5, { "fossil" }, { "meadowlands" }, "Flat slab printed with a fern that no longer grows here." },
	{ "fish_plate", "Dry Fish Plate", "fossil", "standard", 108, 8, { "fossil" }, { "desert" }, "A whole fish pressed into pale stone, scales intact." },
	{ "amber_beetle", "Amber Beetle Drop", "fossil", "unusual", 245, 15, { "fossil" }, { "meadowlands" }, "A beetle preserved mid-step in a drop of amber." },
	{ "rib_fragment", "Giant Rib Fragment", "fossil", "unusual", 270, 18, { "fossil", "buried" }, { "desert" }, "Rib section wider than a person, mineralised solid." },
	{ "shell_cluster", "Shell Cluster Stone", "fossil", "rare", 605, 33, { "fossil", "crystal" }, { "meadowlands" }, "Dozens of shells cemented into one glittering block." },
	{ "frost_fern", "Frost-Preserved Fern", "fossil", "rare", 665, 37, { "fossil" }, { "frostline" }, "Fern held in clear ice that refuses to melt." },
	{ "skull_cap", "Crested Skull Cap", "fossil", "exceptional", 1600, 80, { "fossil", "buried" }, { "meadowlands" }, "The crest is a single thin plate, unbroken." },
	{ "glass_wing", "Glass Insect Wing", "fossil", "exceptional", 1820, 94, { "fossil" }, { "overgrown" }, "A wing replaced by mineral, vein by vein." },
	{ "crowned_tooth", "Crowned Fossil Tooth", "fossil", "legendary", 4850, 225, { "fossil" }, { "meadowlands" }, "Worn crown of a large plant eater, enamel still bright." },
	{ "nest_cluster", "Petrified Nest Cluster", "fossil", "mythic", 12500, 600, { "fossil", "buried" }, { "desert" }, "Six eggs turned to stone in a nest turned to stone." },
	{ "leviathan_ear", "Leviathan Ear Stone", "fossil", "unknown", 34500, 1800, { "fossil", "anomaly" }, { "astral" }, "An ear bone larger than the animal should allow." },

	-- Meteor Fragments -------------------------------------------------------
	{ "slag_chip", "Scorched Slag Chip", "meteor", "standard", 92, 6, { "anomaly", "surface" }, { "meadowlands" }, "A chip with a glassy skin and a rough grey core." },
	{ "iron_pebble", "Iron Pebble", "meteor", "standard", 100, 7, { "anomaly" }, { "meadowlands" }, "Small, heavy, and much colder than the ground." },
	{ "glass_bead", "Desert Glass Bead", "meteor", "standard", 112, 8, { "anomaly", "surface" }, { "desert" }, "Sand melted into a bead by a passing fireball." },
	{ "nickel_core", "Nickel Core Shard", "meteor", "unusual", 235, 15, { "anomaly", "buried" }, { "meadowlands" }, "The dense middle of a fragment, ringed with rust." },
	{ "fusion_crust", "Fusion Crust Shell", "meteor", "unusual", 275, 18, { "anomaly" }, { "voltic" }, "A thin crust that cooled in ridges mid-flight." },
	{ "magnet_stone", "Paleomagnetic Stone", "meteor", "rare", 615, 34, { "anomaly", "buried" }, { "meadowlands" }, "Holds a needle steady in a direction of its own." },
	{ "icy_chunk", "Ice-Cored Meteor Chunk", "meteor", "rare", 675, 38, { "anomaly" }, { "frostline" }, "Rock shell around ice older than the valley." },
	{ "pallasite_slice", "Pallasite Slice", "meteor", "exceptional", 1700, 84, { "anomaly" }, { "meadowlands" }, "A cut slab of metal threaded with green crystals." },
	{ "impact_bulb", "Impact Glass Bulb", "meteor", "exceptional", 1880, 96, { "anomaly", "surface" }, { "desert" }, "A hollow bulb of glass shaped by the hit that made it." },
	{ "black_star", "Black Star Stone", "meteor", "legendary", 5100, 240, { "anomaly" }, { "meadowlands" }, "A fragment that swallows a flashlight beam whole." },
	{ "iron_tear", "Fallen Iron Tear", "meteor", "mythic", 13800, 670, { "anomaly", "buried" }, { "astral" }, "Tear-shaped iron, smooth as cast, twice as heavy." },
	{ "sky_heart", "Sky-Heart Fragment", "meteor", "exotic", 31000, 1600, { "anomaly" }, { "astral" }, "Still warm. The thermometer says otherwise." },

	-- Crystal Artefacts ------------------------------------------------------
	{ "quartz_point", "Cloudy Quartz Point", "crystal", "standard", 98, 7, { "crystal", "surface" }, { "meadowlands" }, "A single cloudy point, chipped at the base." },
	{ "river_shard", "Green River Shard", "crystal", "standard", 86, 5, { "crystal" }, { "meadowlands" }, "Water-worn green shard, smooth on every face." },
	{ "salt_prism", "Salt Prism", "crystal", "standard", 115, 8, { "crystal" }, { "desert" }, "A clear prism grown in dry ground, brittle as sugar." },
	{ "blue_lattice", "Blue Lattice Cluster", "crystal", "unusual", 250, 16, { "crystal", "buried" }, { "meadowlands" }, "Blue needles crossing in a lattice that should not hold." },
	{ "frost_lens", "Frost Lens Crystal", "crystal", "unusual", 280, 19, { "crystal" }, { "frostline" }, "Flat crystal that focuses cold instead of light." },
	{ "amber_wedge", "Amber Wedge Crystal", "crystal", "rare", 630, 35, { "crystal" }, { "meadowlands" }, "A warm-coloured wedge with a clean cutting edge." },
	{ "heat_bloom", "Heat Bloom Crystal", "crystal", "rare", 690, 39, { "crystal" }, { "voltic" }, "Petals of crystal that opened as the rock cooled." },
	{ "prism_core", "Multi-Prism Core", "crystal", "exceptional", 1750, 86, { "crystal" }, { "meadowlands" }, "One core, seven faces, seven different colours." },
	{ "echo_column", "Echoing Crystal Column", "crystal", "exceptional", 1920, 98, { "crystal", "structure" }, { "overgrown" }, "A column that repeats a tap back a half second later." },
	{ "sun_crystal", "Sun-Fed Crystal Heart", "crystal", "legendary", 5300, 250, { "crystal" }, { "meadowlands" }, "A heart-shaped growth, warm at the centre." },
	{ "void_prism", "Void Prism", "crystal", "mythic", 14200, 690, { "crystal", "anomaly" }, { "voltic" }, "No light leaves it. None seems to enter either." },
	{ "star_seed", "Star Lattice Seed", "crystal", "unknown", 37500, 1950, { "crystal", "anomaly" }, { "astral" }, "A seed-shaped lattice with a moving point of light inside." },

	-- Mechanical Devices -----------------------------------------------------
	{ "gear_tooth", "Brass Gear Tooth", "machine", "standard", 94, 6, { "structure", "buried" }, { "meadowlands" }, "A single cut tooth, worn to a shine on one side." },
	{ "spring_coil", "Tension Spring Coil", "machine", "standard", 104, 7, { "structure" }, { "meadowlands" }, "A coil that still pushes back after all this time." },
	{ "valve_wheel", "Corroded Valve Wheel", "machine", "standard", 118, 8, { "structure" }, { "voltic" }, "Six-spoke wheel, stiff but still turning." },
	{ "counter_gear", "Counting Gear Cluster", "machine", "unusual", 240, 15, { "structure" }, { "meadowlands" }, "Three gears meshed to count in an unfamiliar base." },
	{ "copper_arm", "Copper Link Arm", "machine", "unusual", 268, 17, { "structure", "buried" }, { "overgrown" }, "A jointed arm with a gripping claw at the end." },
	{ "clock_cage", "Clockwork Cage", "machine", "rare", 625, 34, { "structure" }, { "meadowlands" }, "A cage of gears that turns with no spring attached." },
	{ "pump_valve", "Pressure Pump Valve", "machine", "rare", 685, 38, { "structure" }, { "frostline" }, "Frozen valve that releases a breath of warm air." },
	{ "gyro_ring", "Balanced Gyro Ring", "machine", "exceptional", 1680, 83, { "structure" }, { "meadowlands" }, "Three rings on three axes, balanced on one worn point." },
	{ "automaton_hand", "Brass Automaton Hand", "machine", "exceptional", 1900, 97, { "structure", "buried" }, { "overgrown" }, "Five articulated fingers, each with its own tiny pin." },
	{ "steam_core", "Steam Core Cylinder", "machine", "legendary", 5000, 235, { "structure" }, { "meadowlands" }, "Sealed cylinder. Something inside still turns." },
	{ "thinking_wheel", "Thinking Wheel", "machine", "mythic", 13000, 640, { "structure" }, { "voltic" }, "A wheel with a rim of teeth that reorders itself." },
	{ "engine_heart", "Engine Heart", "machine", "exotic", 30500, 1550, { "structure", "anomaly" }, { "astral" }, "A compact engine with no intake, no exhaust and no fuel." },

	-- Forgotten Cultural Objects --------------------------------------------
	{ "clay_bead", "Painted Clay Bead", "culture", "standard", 84, 5, { "surface" }, { "meadowlands" }, "A bead with two bands of red paint still visible." },
	{ "bone_needle", "Bone Sewing Needle", "culture", "standard", 92, 6, { "surface", "buried" }, { "meadowlands" }, "Thin bone needle with a hole drilled by stone." },
	{ "carved_tile", "Carved Wall Tile", "culture", "standard", 112, 8, { "structure" }, { "desert" }, "A wall tile carved with a pattern of water lines." },
	{ "mask_fragment", "Painted Mask Fragment", "culture", "unusual", 230, 14, { "structure", "surface" }, { "meadowlands" }, "Half a face in painted wood, calm and exact." },
	{ "offering_bowl", "Offering Bowl", "culture", "unusual", 260, 17, { "buried" }, { "overgrown" }, "A shallow bowl with a rim worn by many hands." },
	{ "river_token", "Woven River Token", "culture", "rare", 600, 33, { "surface", "buried" }, { "meadowlands" }, "A small woven disc with a knot count that matters." },
	{ "story_stone", "Story Stone Piece", "culture", "rare", 660, 37, { "structure" }, { "frostline" }, "A flat stone carved with four linked scenes." },
	{ "bead_chain", "Ceremonial Bead Chain", "culture", "exceptional", 1580, 80, { "buried", "structure" }, { "meadowlands" }, "Forty beads, each a different stone, restrung once." },
	{ "mirror_disc", "Polished Mirror Disc", "culture", "exceptional", 1840, 95, { "structure" }, { "overgrown" }, "A bronze disc polished to a usable mirror." },
	{ "first_surveyor_mask", "Mask of the First Surveyor", "culture", "legendary", 4900, 230, { "structure", "buried" }, { "meadowlands" }, "A mask with a small brass sighting notch at the brow." },
	{ "sun_banner", "Sun Banner Fragment", "culture", "mythic", 12700, 620, { "structure" }, { "desert" }, "Dyed cloth with a sun and a line of tiny figures." },
	{ "naming_stone", "Naming Stone", "culture", "unknown", 35500, 1850, { "structure", "anomaly" }, { "astral" }, "Covered in names. One of them is yours, older than the stone." },

	-- Anomaly Fragments ------------------------------------------------------
	{ "dull_shard", "Dull Anomaly Shard", "anomaly", "standard", 102, 7, { "anomaly", "surface" }, { "meadowlands" }, "A grey shard that makes the scanner click twice." },
	{ "hum_core", "Low Hum Core", "anomaly", "standard", 110, 8, { "anomaly" }, { "meadowlands" }, "A palm-sized core that hums below hearing." },
	{ "cold_marble", "Cold Marble", "anomaly", "standard", 120, 9, { "anomaly" }, { "frostline" }, "A smooth marble that stays at the same cold temperature." },
	{ "flicker_stone", "Flicker Stone", "anomaly", "unusual", 255, 16, { "anomaly", "buried" }, { "meadowlands" }, "Bright for a moment, then dull. No pattern found." },
	{ "static_dust", "Static Dust Vial", "anomaly", "unusual", 285, 19, { "anomaly", "cache" }, { "desert" }, "Sealed vial of dust that clings to the glass." },
	{ "echo_shell", "Echo Shell", "anomaly", "rare", 640, 35, { "anomaly", "structure" }, { "meadowlands" }, "A shell that repeats sounds made an hour ago." },
	{ "tilt_fragment", "Tilt Fragment", "anomaly", "rare", 700, 39, { "anomaly" }, { "voltic" }, "A level placed beside it refuses to agree with itself." },
	{ "quiet_lens", "Quiet Lens", "anomaly", "exceptional", 1720, 85, { "anomaly" }, { "meadowlands" }, "A lens that removes sound instead of bending light." },
	{ "drift_cube", "Drifting Cube", "anomaly", "exceptional", 1960, 99, { "anomaly", "buried" }, { "overgrown" }, "A small cube that moves a hand's width when unobserved." },
	{ "still_point", "Still Point", "anomaly", "legendary", 5400, 255, { "anomaly" }, { "meadowlands" }, "A point in space holding a single grain of sand." },
	{ "hollow_hour", "Hollow Hour", "anomaly", "mythic", 14500, 700, { "anomaly" }, { "astral" }, "A glass hour with no sand and a full measure of time." },
	{ "unnamed_signal", "Unnamed Signal", "anomaly", "exotic", 32000, 1650, { "anomaly" }, { "astral" }, "Not an object. A repeating pattern in a small stone." },
}

local Relics = {
	list = {},
	byId = {},
	byFamily = {},
	byRarity = {},
	byRegion = {},
	bySite = {},
}

local seenIds = {}
for _, row in ipairs(ROWS) do
	local entry = {
		id = row[1],
		name = row[2],
		family = row[3],
		rarity = row[4],
		baseValue = row[5],
		research = row[6],
		sites = row[7],
		regions = row[8],
		desc = row[9],
	}
	assert(not seenIds[entry.id], "duplicate relic id " .. tostring(entry.id))
	seenIds[entry.id] = true
	assert(Rarities.defs[entry.rarity], "bad rarity " .. tostring(entry.rarity))
	assert(Families.defs[entry.family], "bad family " .. tostring(entry.family))
	assert(entry.baseValue > 0 and entry.research > 0, "bad value on " .. entry.id)
	assert(#entry.regions > 0 and #entry.sites > 0, "missing region or site on " .. entry.id)
	for _, site in ipairs(entry.sites) do
		assert(SiteTypes.defs[site], "bad site " .. tostring(site) .. " on " .. entry.id)
	end

	table.insert(Relics.list, entry)
	Relics.byId[entry.id] = entry
	Relics.byFamily[entry.family] = Relics.byFamily[entry.family] or {}
	table.insert(Relics.byFamily[entry.family], entry)
	Relics.byRarity[entry.rarity] = Relics.byRarity[entry.rarity] or {}
	table.insert(Relics.byRarity[entry.rarity], entry)
	for _, region in ipairs(entry.regions) do
		Relics.byRegion[region] = Relics.byRegion[region] or {}
		table.insert(Relics.byRegion[region], entry)
	end
	for _, site in ipairs(entry.sites) do
		Relics.bySite[site] = Relics.bySite[site] or {}
		table.insert(Relics.bySite[site], entry)
	end
end

Relics.count = #Relics.list

function Relics.get(id)
	return Relics.byId[id]
end

-- Candidate pool for a region + site type + rarity. Falls back to any relic of
-- that rarity in the region so a roll never returns nothing.
function Relics.candidates(regionId, siteType, rarity)
	local regional = Relics.byRegion[regionId] or {}
	local exact = {}
	local byRarity = {}
	for _, entry in ipairs(regional) do
		if entry.rarity == rarity then
			table.insert(byRarity, entry)
			for _, site in ipairs(entry.sites) do
				if site == siteType then
					table.insert(exact, entry)
					break
				end
			end
		end
	end
	if #exact > 0 then
		return exact
	end
	if #byRarity > 0 then
		return byRarity
	end
	return nil
end

return Relics
