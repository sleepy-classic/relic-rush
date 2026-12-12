--!nocheck
-- Tutorial script. Seven steps, driven by server events so the tracker cannot
-- be advanced by the client alone.
local Tutorial = {}

Tutorial.steps = {
	{
		id = 1,
		title = "Report In",
		text = "Walk up to Ranger Arden at the outpost and use the Talk prompt.",
		hook = "arrive",
	},
	{
		id = 2,
		title = "Read the Board",
		text = "Listen to Arden, then open the scanner panel at the bottom of the screen.",
		hook = "talk",
	},
	{
		id = 3,
		title = "First Sweep",
		text = "Stand near a site marker and press SCAN. The needle shows signal strength.",
		hook = "scan",
	},
	{
		id = 4,
		title = "Dig It Out",
		text = "Press DIG at the site, then tap when the marker enters the amber window.",
		hook = "extract",
	},
	{
		id = 5,
		title = "Decide Its Fate",
		text = "Sell, research or display the relic. Each choice gives something different.",
		hook = "decide",
	},
	{
		id = 6,
		title = "Upgrade Your Kit",
		text = "Open GEAR and buy one upgrade you can afford.",
		hook = "upgrade",
	},
	{
		id = 7,
		title = "Open Creek Dig",
		text = "Open MAP and unlock the Creek Dig zone south-east of the outpost.",
		hook = "zone",
	},
}

Tutorial.reward = { cash = 200, research = 15 }

Tutorial.skipText = "Skipping ends the tutorial and pays nothing extra. You can replay it from Settings."

return Tutorial
