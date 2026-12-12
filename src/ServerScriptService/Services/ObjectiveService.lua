--!nocheck
-- ObjectiveService: the always-visible objective chain. The server advances it
-- from gameplay events, pays each step once, and pushes the new goal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Objectives = require(ReplicatedStorage.Shared.Objectives)
local PlayerData = require(script.Parent.PlayerDataService)

local ObjectiveService = {}

function ObjectiveService.track(player, event)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	local result = Objectives.advance(data, event)
	if not result.advanced then
		return false
	end
	local reward = result.reward or { cash = 0, research = 0 }
	PlayerData.GrantCash(player, reward.cash or 0)
	PlayerData.GrantResearch(player, reward.research or 0)
	local nextStep = Objectives.current(data)
	if result.finished then
		PlayerData.Toast(player, string.format(
			"Objective chain complete: +$%d and +%d research.",
			reward.cash or 0, reward.research or 0
		), "success")
	elseif nextStep then
		PlayerData.Toast(player, string.format(
			"Objective done: +$%d and +%d research. Next: %s.",
			reward.cash or 0, reward.research or 0, nextStep.title
		), "success")
	end
	PlayerData.Touch(player)
	return true
end

function ObjectiveService.current(player)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	return Objectives.current(data)
end

function ObjectiveService.Start()
	-- Progress lives in the profile and moves on gameplay events only.
end

return ObjectiveService
