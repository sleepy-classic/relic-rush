--!nocheck
-- EventService is a planned milestone 5 system.
-- NOT WIRED: no event is scheduled, GetActive() returns nil and the HUD event
-- chip stays hidden. Nothing in the game claims that events are running.
local EventService = {}

EventService.planned = {
	{ id = "meteor_shower", name = "Meteor Shower", desc = "Temporary anomaly sites across the region." },
	{ id = "sandstorm", name = "Sandstorm Survey", desc = "Special desert signals, shorter scanner range." },
	{ id = "convoy", name = "Research Convoy", desc = "Co-op shared shipment goal." },
	{ id = "ancient_opening", name = "Ancient Site Opening", desc = "Limited-time group dig area." },
	{ id = "double_research", name = "Double Research Weekend", desc = "Research points doubled for a window." },
}

EventService.available = false

function EventService.GetActive()
	return nil
end

function EventService.Start()
	-- Intentionally empty until milestone 5.
end

return EventService
