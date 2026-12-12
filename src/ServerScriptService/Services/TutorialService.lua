--!nocheck
-- TutorialService: server-owned tutorial progress. Client buttons only send a
-- request; the server decides which step can advance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local PlayerData = require(script.Parent.PlayerDataService)

local TutorialService = {}

local function stepCount()
	return #Tutorial.steps
end

function TutorialService.current(player)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	if data.tutorial.done then
		return nil
	end
	return Tutorial.steps[data.tutorial.step]
end

function TutorialService.advance(player, hook)
	local data = PlayerData.Get(player)
	if not data or data.tutorial.done then
		return false
	end
	local step = Tutorial.steps[data.tutorial.step]
	if not step or step.hook ~= hook then
		return false
	end
	data.tutorial.step = data.tutorial.step + 1
	if data.tutorial.step > stepCount() then
		data.tutorial.done = true
		if not data.tutorial.rewarded then
			data.tutorial.rewarded = true
			PlayerData.GrantCash(player, Tutorial.reward.cash)
			PlayerData.GrantResearch(player, Tutorial.reward.research)
			PlayerData.Toast(player, string.format("Tutorial complete: +$%d and +%d research.", Tutorial.reward.cash, Tutorial.reward.research), "success")
		end
	end
	PlayerData.Touch(player)
	return true
end

function TutorialService.skip(player)
	local data = PlayerData.Get(player)
	if not data or data.tutorial.done then
		return { ok = false, error = "The tutorial is already finished." }
	end
	data.tutorial.skipped = true
	data.tutorial.done = true
	data.tutorial.step = stepCount() + 1
	PlayerData.Toast(player, "Tutorial skipped. Replay it any time from Settings.", "info")
	PlayerData.Touch(player)
	return { ok = true }
end

function TutorialService.replay(player)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	data.tutorial.step = 1
	data.tutorial.done = false
	data.tutorial.skipped = false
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
