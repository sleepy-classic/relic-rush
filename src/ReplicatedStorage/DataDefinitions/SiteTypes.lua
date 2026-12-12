--!nocheck
-- Seven discovery site types. Each has a silhouette hint for the world model,
-- a signal pattern used by the scanner display, and a small extraction effect.
local SiteTypes = {}

SiteTypes.order = {
	"surface",
	"buried",
	"structure",
	"crystal",
	"fossil",
	"cache",
	"anomaly",
}

SiteTypes.defs = {
	surface = {
		id = "surface",
		name = "Surface Find",
		color = Color3.fromRGB(150, 176, 132),
		signal = "steady",
		signalText = "Steady double pulse",
		qualityBonus = 0,
		surveyEffort = 1,
		blurb = "Loose artefacts resting on open ground. Good place to start.",
	},
	buried = {
		id = "buried",
		name = "Buried Deposit",
		color = Color3.fromRGB(186, 148, 102),
		signal = "slow",
		signalText = "Slow deep swell",
		qualityBonus = 3,
		surveyEffort = 1.2,
		blurb = "Soft earth over a compact deposit. Needs a careful dig.",
	},
	structure = {
		id = "structure",
		name = "Ancient Structure",
		color = Color3.fromRGB(172, 160, 196),
		signal = "ranged",
		signalText = "Sharp narrow ping",
		qualityBonus = 4,
		surveyEffort = 1.35,
		blurb = "Collapsed masonry. Relics survive in wall cavities.",
	},
	crystal = {
		id = "crystal",
		name = "Crystal Seam",
		color = Color3.fromRGB(96, 208, 214),
		signal = "harmonic",
		signalText = "Harmonic ring",
		qualityBonus = 5,
		surveyEffort = 1.3,
		blurb = "A singing seam in the rock. Cutting it clean keeps quality.",
	},
	fossil = {
		id = "fossil",
		name = "Fossil Bed",
		color = Color3.fromRGB(198, 170, 132),
		signal = "layered",
		signalText = "Layered thumps",
		qualityBonus = 2,
		surveyEffort = 1.4,
		blurb = "Layered sediment. Slow tools preserve the plate.",
	},
	cache = {
		id = "cache",
		name = "Damaged Research Cache",
		color = Color3.fromRGB(232, 152, 92),
		signal = "burst",
		signalText = "Fast irregular burst",
		qualityBonus = 1,
		surveyEffort = 1.0,
		blurb = "A previous team's cache. Something inside is still sealed.",
	},
	anomaly = {
		id = "anomaly",
		name = "Unstable Anomaly",
		color = Color3.fromRGB(224, 108, 176),
		signal = "warped",
		signalText = "Warped shifting tone",
		qualityBonus = 6,
		surveyEffort = 1.5,
		blurb = "Signals bend around it. Best recorded, not trusted.",
	},
}

function SiteTypes.get(id)
	return SiteTypes.defs[id]
end

return SiteTypes
