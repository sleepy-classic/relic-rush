--!nocheck
-- 30 permanent equipment upgrades across five lines.
-- A purchase is permanent: owning an upgrade applies its stats. The server
-- checks the prerequisite chain, the research gate and the station gate.
local Equipment = {}

Equipment.lines = {
	{ id = "scanner", name = "Scanners", hint = "Reach further and read weaker signals." },
	{ id = "tool", name = "Extraction Tools", hint = "Better condition and wider timing windows." },
	{ id = "support", name = "Support Gear", hint = "Carry more and stay out longer." },
	{ id = "module", name = "Research Modules", hint = "Unlocked by research projects." },
	{ id = "gear", name = "Outpost Gear", hint = "Built from outpost stations." },
	{ id = "transport", name = "Transport", hint = "Travel faster, carry more, lift heavy finds." },
	{ id = "hazard", name = "Hazard Gear", hint = "Survive the cold, the heat and the deep signals." },
}

Equipment.order = {
	"field_scanner", "echo_scanner", "deep_signal_scanner", "spectral_scanner", "quantum_array", "anomaly_tracker",
	"hand_excavator", "precision_pick", "powered_drill", "stabilized_extractor", "resonance_cutter", "deepcore_rig",
	"field_backpack", "reinforced_storage", "portable_generator", "survey_drone", "recovery_cart", "transport_vehicle",
	"signal_booster", "thermal_visor", "survey_toolkit", "core_sampler", "containment_case", "target_analyzer",
	"workshop_bench", "power_relay", "vault_expansion", "lab_refit", "museum_lighting", "transport_lift",
	"route_chart", "cargo_frame", "heavy_sling",
	"thermal_field_suit", "heat_shield_rig", "anomaly_lens",
}

Equipment.defs = {
	-- Scanners ---------------------------------------------------------------
	field_scanner = { id = "field_scanner", name = "Field Scanner", line = "scanner", tier = 1, cost = 0, currency = "cash",
		mods = {}, blurb = "Your starting scanner. Short range, clear enough.", ownedAtStart = true },
	echo_scanner = { id = "echo_scanner", name = "Echo Scanner", line = "scanner", tier = 2, cost = 900, currency = "cash",
		requires = "field_scanner", mods = { scanRange = 30, scanCooldown = -0.35 },
		blurb = "Reaches 30 studs further and recharges faster." },
	deep_signal_scanner = { id = "deep_signal_scanner", name = "Deep Signal Scanner", line = "scanner", tier = 3, cost = 4200, currency = "cash",
		requires = "echo_scanner", mods = { scanRange = 45, batteryMax = 25, qualityBonus = 2 },
		blurb = "Finds buried deposits another 45 studs out. Bigger battery." },
	spectral_scanner = { id = "spectral_scanner", name = "Spectral Scanner", line = "scanner", tier = 4, cost = 18000, currency = "cash",
		requires = "deep_signal_scanner", mods = { scanRange = 60, scanCooldown = -0.5, luck = 0.08, conditionBonus = 2 },
		blurb = "+8% luck on rarity rolls and a much faster sweep." },
	quantum_array = { id = "quantum_array", name = "Quantum Array", line = "scanner", tier = 5, cost = 78000, currency = "cash",
		requires = "spectral_scanner", mods = { scanRange = 85, luck = 0.14, tolerance = 0.02, qualityBonus = 3 },
		blurb = "+14% luck, wider extraction window and a long reach." },
	anomaly_tracker = { id = "anomaly_tracker", name = "Anomaly Tracker", line = "scanner", tier = 6, cost = 260000, currency = "cash",
		requires = "quantum_array", mods = { scanRange = 110, luck = 0.22, tolerance = 0.03, conditionBonus = 4 },
		blurb = "Best scanner. Reads unstable sites without losing the signal." },

	-- Extraction tools ------------------------------------------------------
	hand_excavator = { id = "hand_excavator", name = "Hand Excavator", line = "tool", tier = 1, cost = 0, currency = "cash",
		mods = {}, blurb = "A trowel and a brush. It works.", ownedAtStart = true },
	precision_pick = { id = "precision_pick", name = "Precision Pick", line = "tool", tier = 2, cost = 400, currency = "cash",
		requires = "hand_excavator", mods = { tolerance = 0.03, qualityBonus = 2 },
		blurb = "Wider timing window and +2 quality on every find." },
	powered_drill = { id = "powered_drill", name = "Powered Drill", line = "tool", tier = 3, cost = 3600, currency = "cash",
		requires = "precision_pick", mods = { qualityBonus = 4, tolerance = 0.02 },
		blurb = "Faster cut, +4 quality. Slightly louder signal." },
	stabilized_extractor = { id = "stabilized_extractor", name = "Stabilized Extractor", line = "tool", tier = 4, cost = 15000, currency = "cash",
		requires = "powered_drill", mods = { tolerance = 0.05, stabilityBonus = 10 },
		blurb = "Misses cost less stability. Good for careful runs." },
	resonance_cutter = { id = "resonance_cutter", name = "Resonance Cutter", line = "tool", tier = 5, cost = 62000, currency = "cash",
		requires = "stabilized_extractor", mods = { qualityBonus = 8, tolerance = 0.04, conditionBonus = 5 },
		blurb = "+8 quality and +5 condition. Cuts seams clean." },
	deepcore_rig = { id = "deepcore_rig", name = "Deep-Core Rig", line = "tool", tier = 6, cost = 210000, currency = "cash",
		requires = "resonance_cutter", mods = { qualityBonus = 12, tolerance = 0.06, stabilityBonus = 15, conditionBonus = 6 },
		blurb = "Best extractor. Turns hard digs into solid finds." },

	-- Support gear ----------------------------------------------------------
	field_backpack = { id = "field_backpack", name = "Field Backpack", line = "support", tier = 1, cost = 0, currency = "cash",
		mods = {}, blurb = "Holds 8 relics. Enough for one short trip.", ownedAtStart = true },
	reinforced_storage = { id = "reinforced_storage", name = "Reinforced Storage", line = "support", tier = 2, cost = 1200, currency = "cash",
		requires = "field_backpack", mods = { carry = 4 }, blurb = "Carry 4 more relics per trip." },
	portable_generator = { id = "portable_generator", name = "Portable Generator", line = "support", tier = 3, cost = 5000, currency = "cash",
		requires = "reinforced_storage", mods = { batteryMax = 40, batteryRegen = 2 },
		blurb = "+40 battery and faster recharge between scans." },
	survey_drone = { id = "survey_drone", name = "Survey Drone", line = "support", tier = 4, cost = 16000, currency = "cash",
		requires = "portable_generator", mods = { scanRange = 25, batteryCost = -1 },
		blurb = "Adds 25 studs of range and lowers scan cost." },
	recovery_cart = { id = "recovery_cart", name = "Recovery Cart", line = "support", tier = 5, cost = 45000, currency = "cash",
		requires = "survey_drone", mods = { carry = 8, conditionBonus = 3 },
		blurb = "Carry 8 more, and +3 condition from a gentler ride home." },
	transport_vehicle = { id = "transport_vehicle", name = "Transport Vehicle", line = "support", tier = 6, cost = 180000, currency = "cash",
		requires = "recovery_cart", mods = { carry = 20, conditionBonus = 6, museumSlots = 2 },
		blurb = "Carry 20 more relics, plus a larger museum wing." },

	-- Research modules ------------------------------------------------------
	signal_booster = { id = "signal_booster", name = "Signal Booster", line = "module", tier = 2, cost = 3200, currency = "cash",
		requiresResearch = "survey_2", mods = { scanRange = 20, batteryRegen = 1 },
		blurb = "+20 range. Needs the Wide Sweep research project." },
	thermal_visor = { id = "thermal_visor", name = "Thermal Visor", line = "module", tier = 3, cost = 9000, currency = "cash",
		requiresResearch = "survey_3", mods = { conditionBonus = 4 },
		blurb = "+4 condition. Shows the cold seams before you cut." },
	survey_toolkit = { id = "survey_toolkit", name = "Survey Toolkit", line = "module", tier = 3, cost = 12000, currency = "cash",
		requiresResearch = "extract_2", mods = { tolerance = 0.02, stabilityBonus = 6 },
		blurb = "Wider window and steadier hands. Needs Steady Hands." },
	core_sampler = { id = "core_sampler", name = "Core Sampler", line = "module", tier = 4, cost = 24000, currency = "cash",
		requiresResearch = "extract_3", mods = { qualityBonus = 5 },
		blurb = "+5 quality. Needs the Core Sampling project." },
	containment_case = { id = "containment_case", name = "Containment Case", line = "module", tier = 4, cost = 52000, currency = "cash",
		requiresResearch = "archive_2", mods = { carry = 6, conditionBonus = 4 },
		blurb = "Carries 6 more and protects condition. Needs Appraisal Charts." },
	target_analyzer = { id = "target_analyzer", name = "Target Analyzer", line = "module", tier = 5, cost = 70000, currency = "cash",
		requiresResearch = "extract_4", mods = { tolerance = 0.04, qualityBonus = 4 },
		blurb = "Wider window, +4 quality. Needs Resonance Control." },

	-- Outpost gear ----------------------------------------------------------
	workshop_bench = { id = "workshop_bench", name = "Workshop Bench", line = "gear", tier = 2, cost = 15000, currency = "cash",
		requiresStation = { station = "tool_workshop", level = 2 }, mods = { qualityBonus = 3 },
		blurb = "+3 quality. Requires Tool Workshop level 2." },
	power_relay = { id = "power_relay", name = "Power Relay", line = "gear", tier = 2, cost = 8000, currency = "cash",
		requiresStation = { station = "power_station", level = 2 }, mods = { batteryRegen = 2, batteryMax = 20 },
		blurb = "More battery and faster recharge. Requires Power Station 2." },
	vault_expansion = { id = "vault_expansion", name = "Vault Expansion", line = "gear", tier = 2, cost = 26000, currency = "cash",
		requiresStation = { station = "storage_vault", level = 2 }, mods = { carry = 6, museumSlots = 3 },
		blurb = "Carry 6 more, display 3 more. Requires Storage Vault 2." },
	lab_refit = { id = "lab_refit", name = "Lab Refit", line = "gear", tier = 2, cost = 64000, currency = "cash",
		requiresStation = { station = "research_lab", level = 2 }, mods = { researchMult = 0.08 },
		blurb = "+8% research points. Requires Research Lab 2." },
	museum_lighting = { id = "museum_lighting", name = "Museum Lighting", line = "gear", tier = 2, cost = 40000, currency = "cash",
		requiresStation = { station = "museum_gallery", level = 2 }, mods = { museumSlots = 4, sellMult = 0.03 },
		blurb = "4 more display slots and +3% sale value. Requires Museum 2." },
	transport_lift = { id = "transport_lift", name = "Transport Lift", line = "gear", tier = 3, cost = 120000, currency = "cash",
		requiresStation = { station = "transport_garage", level = 3 }, mods = { carry = 10, tolerance = 0.02 },
		blurb = "Carry 10 more, steadier loads. Requires Transport Garage 3." },

	-- Transport --------------------------------------------------------------
	route_chart = { id = "route_chart", name = "Route Chart", line = "transport", tier = 1, cost = 25000, currency = "cash",
		requires = "transport_vehicle", mods = { travelCooldown = -4.5 },
		blurb = "Travel pads recharge in 1.5s instead of 6s." },
	cargo_frame = { id = "cargo_frame", name = "Cargo Frame", line = "transport", tier = 2, cost = 65000, currency = "cash",
		requires = "route_chart", mods = { carry = 6 },
		blurb = "Six more carry slots on every trip." },
	heavy_sling = { id = "heavy_sling", name = "Heavy Sling", line = "transport", tier = 3, cost = 160000, currency = "cash",
		requires = "cargo_frame", mods = { carry = 4 }, flags = { heavyCarry = true },
		blurb = "Lets you bring back heavy relics. Without it they stay in the ground." },

	-- Hazard gear ------------------------------------------------------------
	thermal_field_suit = { id = "thermal_field_suit", name = "Thermal Field Suit", line = "hazard", tier = 1, cost = 9000, currency = "cash",
		requires = "reinforced_storage", mods = { conditionBonus = 3 }, flags = { coldGear = true },
		blurb = "Opens the Far Cliffs sites in Frostline." },
	heat_shield_rig = { id = "heat_shield_rig", name = "Heat Shield Rig", line = "hazard", tier = 2, cost = 48000, currency = "cash",
		requires = "thermal_field_suit", mods = { conditionBonus = 3 }, flags = { heatGear = true },
		blurb = "Cuts coolant drain in Voltic Basin to a trickle." },
	anomaly_lens = { id = "anomaly_lens", name = "Anomaly Lens", line = "hazard", tier = 3, cost = 220000, currency = "cash",
		requires = "quantum_array", mods = { scanRange = 30 }, flags = { deepScanner = true },
		blurb = "Reads the Crater Core signals in Astral Crater." },
}

Equipment.count = #Equipment.order

function Equipment.get(id)
	return Equipment.defs[id]
end

-- Plain-language summary of the most useful stat change on an upgrade.
Equipment.StatNames = {
	scanRange = { name = "Scan range", suffix = " studs", good = 1 },
	scanCooldown = { name = "Scan cooldown", suffix = "s", good = -1 },
	batteryMax = { name = "Battery", suffix = "", good = 1 },
	batteryRegen = { name = "Recharge", suffix = "/s", good = 1 },
	batteryCost = { name = "Scan cost", suffix = "", good = -1 },
	carry = { name = "Carry", suffix = " relics", good = 1 },
	travelCooldown = { name = "Travel recharge", suffix = "s", good = -1 },
	qualityBonus = { name = "Quality", suffix = "", good = 1 },
	conditionBonus = { name = "Condition", suffix = "", good = 1 },
	tolerance = { name = "Window", suffix = "", good = 1, percent = true },
	stabilityBonus = { name = "Stability", suffix = "", good = 1 },
	luck = { name = "Luck", suffix = "", good = 1, percent = true },
	sellMult = { name = "Sale value", suffix = "", good = 1, percent = true },
	researchMult = { name = "Research", suffix = "", good = 1, percent = true },
	museumSlots = { name = "Display slots", suffix = "", good = 1 },
}

Equipment.StatOrder = {
	"scanRange", "scanCooldown", "batteryMax", "batteryRegen", "batteryCost", "carry",
	"qualityBonus", "conditionBonus", "tolerance", "stabilityBonus", "luck", "sellMult", "researchMult", "museumSlots", "travelCooldown",
}

function Equipment.formatMod(key, value)
	local info = Equipment.StatNames[key]
	if not info then
		return tostring(key) .. " " .. tostring(value)
	end
	local shown = value
	local suffix = info.suffix
	if info.percent then
		shown = math.floor(value * 100 + 0.5) .. "%"
		suffix = ""
	elseif value == math.floor(value) then
		shown = tostring(math.floor(value))
	else
		shown = string.format("%.2f", value)
	end
	local sign = ""
	if value > 0 then
		sign = "+"
	end
	return sign .. shown .. suffix .. " " .. info.name
end

return Equipment
