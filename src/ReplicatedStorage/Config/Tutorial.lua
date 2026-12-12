--!nocheck
-- First-session tutorial. Six short steps, driven by server events so the
-- tracker cannot be advanced by the client alone. Each step has one line of
-- text and a target: a screen control the gold arrow points at, or "arden"
-- for the ranger in the world.
local Tutorial = {}

Tutorial.steps = {
	{
		id = 1,
		title = "Report In",
		line = "Walk to Ranger Arden and use Talk.",
		hook = "arrive",
		target = "arden",
	},
	{
		id = 2,
		title = "Read the Signal",
		line = "Arden has a lead. The scanner is ready.",
		hook = "talk",
		target = "scan",
	},
	{
		id = 3,
		title = "First Sweep",
		line = "Press SCAN near a site marker.",
		hook = "scan",
		target = "scan",
	},
	{
		id = 4,
		title = "Dig It Out",
		line = "Press DIG, then tap in the amber band.",
		hook = "extract",
		target = "dig",
	},
	{
		id = 5,
		title = "Sell It",
		line = "Press SELL to take the cash.",
		hook = "sell",
		target = "sell",
	},
	{
		id = 6,
		title = "Study A Relic",
		line = "Study a relic or a project in LAB.",
		hook = "research",
		target = "lab",
	},
}

Tutorial.reward = { cash = 200, research = 15 }

Tutorial.skipText = "Skipping ends the tutorial and pays nothing extra. You can replay it from Settings."

return Tutorial
