--!nocheck
-- TutorialService: server-owned tutorial progress. Client buttons only send a
-- request; the pure TutorialFlow module decides which step can advance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local TutorialFlow = require(ReplicatedStorage.Shared.TutorialFlow)
local PlayerData = require(script.Parent.PlayerDataService)

local TutorialService = {}

function TutorialService.current(player)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	return TutorialFlow.current(data.tutorial)
end

-- Advances only when the given hook matches the current step. The finish
-- reward is paid once, by the flag TutorialFlow sets.
function TutorialService.advance(player, hook)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	local advanced, completed = TutorialFlow.advance(data.tutorial, hook)
	if not advanced then
		return false
	end
	if completed then
		PlayerData.GrantCash(player, Tutorial.reward.cash)
		PlayerData.GrantResearch(player, Tutorial.reward.research)
		PlayerData.Toast(player, string.format("Tutorial complete: +$%d and +%d research.", Tutorial.reward.cash, Tutorial.reward.research), "success")
	end
	PlayerData.Touch(player)
	return true
end

function TutorialService.skip(player)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	if not TutorialFlow.skip(data.tutorial) then
		return { ok = false, error = "The tutorial is already finished." }
	end
	PlayerData.Toast(player, "Tutorial skipped. Replay it any time from Settings.", "info")
	PlayerData.Touch(player)
	return { ok = true }
end

function TutorialService.replay(player)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	TutorialFlow.replay(data.tutorial)
	PlayerData.Toast(player, "Tutorial restarted at step 1.", "info")
	PlayerData.Touch(player)
	return { ok = true }
end

function TutorialService.Handle(player, payload)
	local command = payload and payload.command
	if command == "skip" then
		return TutorialService.skip(player)
	elseif command == "replay" then
		return TutorialService.replay(player)
	elseif command == "talk" then
		local advanced = TutorialService.advance(player, "talk")
		return { ok = true, data = { advanced = advanced } }
	end
	return { ok = false, error = "Unknown tutorial command." }
end

function TutorialService.Start()
	PlayerData.Ready:Connect(function(player)
		TutorialService.advance(player, "arrive")
	end)
end

return TutorialService
