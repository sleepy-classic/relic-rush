--!nocheck
-- GoalService: daily and weekly goals. Progress is tracked by the server from
-- gameplay events, the reward is paid once, and the period resets at midnight
-- and Monday 00:00 UTC (see Shared/Goals).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Goals)
local Goals = require(ReplicatedStorage.Shared.Goals)
local PlayerData = require(script.Parent.PlayerDataService)

local GoalService = {}

local REASONS = {
	already_claimed = "That goal was already claimed.",
	not_complete = "That goal is not complete yet.",
	bad_goal = "Unknown goal.",
	bad_period = "Unknown goal period.",
}

function GoalService.claim(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local def, reason = Goals.claim(data, payload.period, payload.id, os.time(), Config)
	if not def then
		return { ok = false, error = REASONS[reason] or "That goal cannot be claimed." }
	end
	PlayerData.GrantCash(player, def.reward.cash)
	PlayerData.GrantResearch(player, def.reward.research)
	PlayerData.Toast(player, string.format("%s complete: +$%d, +%d research.", def.title, def.reward.cash, def.reward.research), "success")
	PlayerData.Touch(player)
	return { ok = true, data = { id = def.id, cash = def.reward.cash, research = def.reward.research } }
end

-- Called by the services that generate gameplay events.
function GoalService.track(player, event)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local moved, completed = Goals.track(data, event, os.time(), Config)
	for _, def in ipairs(completed) do
		PlayerData.Toast(player, "Goal ready to claim: " .. def.title, "success")
	end
	if moved > 0 then
		PlayerData.MarkDirty(player)
	end
end

function GoalService.Handle(player, action, payload)
	if action == "ClaimGoal" then
		return GoalService.claim(player, payload)
	end
	return { ok = false, error = "Unknown goal action." }
end

function GoalService.Start()
	PlayerData.Ready:Connect(function(player)
		local data = PlayerData.Get(player)
		if data then
			Goals.ensure(data, os.time(), Config)
			PlayerData.MarkDirty(player)
		end
	end)

	-- Push a fresh snapshot when a new day or week starts while players wait.
	task.spawn(function()
		while true do
			task.wait(30)
			local stamp = os.time()
			for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
				local data = PlayerData.Get(player)
				if data then
					local reset = Goals.ensure(data, stamp, Config)
					if reset.dayReset or reset.weekReset then
						PlayerData.MarkDirty(player)
						PlayerData.PushState(player)
					end
				end
			end
		end
	end)
end

return GoalService
