--!nocheck
-- PrestigeService is a planned milestone 5 system.
-- NOT WIRED: no remote action is registered, no UI calls it and it grants
-- nothing. It exists so the reset logic has one obvious place to live later.
local PrestigeService = {}

PrestigeService.available = false

function PrestigeService.preview()
	return {
		available = false,
		reason = "Expedition Prestige comes with the long-term progression milestone (M5).",
		resets = {},
		keeps = {},
	}
end

function PrestigeService.apply()
	return { ok = false, error = "Expedition Prestige is not available yet." }
end

return PrestigeService
