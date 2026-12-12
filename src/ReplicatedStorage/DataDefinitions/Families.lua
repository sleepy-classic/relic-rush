--!nocheck
-- The eight relic families. Each family owns a model silhouette, an accent
-- colour and a collection set (used by the catalogue and museum milestones).
local Families = {}

Families.order = {
	"instrument",
	"expedition",
	"fossil",
	"meteor",
	"crystal",
	"machine",
	"culture",
	"anomaly",
}

Families.defs = {
	instrument = {
		id = "instrument",
		name = "Ancient Instruments",
		short = "Instruments",
		color = Color3.fromRGB(242, 196, 110),
		silhouette = "ring",
		blurb = "Tools for measuring sky, sound and tide.",
	},
	expedition = {
		id = "expedition",
		name = "Lost Expedition Gear",
		short = "Expedition",
		color = Color3.fromRGB(188, 206, 176),
		silhouette = "box",
		blurb = "Field kits of teams that never came back.",
	},
	fossil = {
		id = "fossil",
		name = "Fossils and Specimens",
		short = "Fossils",
		color = Color3.fromRGB(206, 176, 132),
		silhouette = "spiral",
		blurb = "Stone that remembers living things.",
	},
	meteor = {
		id = "meteor",
		name = "Meteor Fragments",
		short = "Meteor",
		color = Color3.fromRGB(200, 130, 96),
		silhouette = "shard",
		blurb = "Fallen material with a melted skin.",
	},
	crystal = {
		id = "crystal",
		name = "Crystal Artefacts",
		short = "Crystal",
		color = Color3.fromRGB(96, 214, 212),
		silhouette = "cluster",
		blurb = "Cut, grown and grown-over stone.",
	},
	machine = {
		id = "machine",
		name = "Mechanical Devices",
		short = "Machines",
		color = Color3.fromRGB(160, 176, 196),
		silhouette = "gear",
		blurb = "Gears and linkages that still move.",
	},
	culture = {
		id = "culture",
		name = "Forgotten Cultural Objects",
		short = "Culture",
		color = Color3.fromRGB(228, 148, 148),
		silhouette = "mask",
		blurb = "Objects people made to be seen and kept.",
	},
	anomaly = {
		id = "anomaly",
		name = "Anomaly Fragments",
		short = "Anomaly",
		color = Color3.fromRGB(206, 132, 220),
		silhouette = "cube",
		blurb = "Material the instruments argue about.",
	},
}

function Families.get(id)
	return Families.defs[id]
end

return Families
