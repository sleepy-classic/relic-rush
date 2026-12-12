--!nocheck
-- PrestigeService: Expedition Prestige. The server builds the preview and runs
-- the reset. The reset never touches relic records, the museum, the discovery
-- catalogue or the lifetime stats (see Shared/Prestige).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Prestige = require(ReplicatedStorage.Shared.Prestige)
local PlayerData = require(script.Parent.PlayerDataService)

local PrestigeService = {}

PrestigeService.available = true

function PrestigeService.preview(player)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	return { ok = true, data = Prestige.preview(data) }
end

function PrestigeService.apply(player, stamp)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local result = Prestige.apply(data, stamp or os.time())
	if not result.ok then
		return result
	end
	PlayerData.MarkDirty(player)
	PlayerData.PushState(player)
	PlayerData.Toast(player, string.format(
		"Expedition Prestige %d. Research +%d%%, sales +%d%%, starting cash $%d.",
		result.level,
		math.floor(result.bonus.researchMult * 100 + 0.5),
		math.floor(result.bonus.sellMult * 100 + 0.5),
		result.bonus.startingCash
	), "success")
	return { ok = true, data = result }
end

function PrestigeService.Handle(player, action, payload)
	if action ~= "Prestige" then
		return { ok = false, error = "Unknown prestige action." }
	end
	local command = payload and payload.command
	if command == "preview" then
		return PrestigeService.preview(player)
	elseif command == "confirm" then
		return PrestigeService.apply(player, os.time())
	end
	return { ok = false, error = "Unknown prestige action." }
end

-- The preview is built from the live profile, so there is no Start(): the
-- service has no timers and no state of its own.
return PrestigeService
