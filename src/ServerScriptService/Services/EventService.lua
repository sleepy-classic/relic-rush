--!nocheck
-- EventService: one scheduled server event at a time. The clock is shared, the
-- effects are applied by ExtractionService and EconomyService, and the reward
-- is paid once per player when the event ends. An empty server ends the event
-- cleanly: no payout and no stale run.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Events)
local EventSchedule = require(ReplicatedStorage.Shared.EventSchedule)
local EventReward = require(ReplicatedStorage.Shared.EventReward)
local PlayerData = require(script.Parent.PlayerDataService)

local EventService = {}

EventService.available = true

-- participants[cycleKey][userId] = true, cleared when the event is paid out.
local participants = {}
local announcedCycle = nil
local wasActive = false

local function scheduleAt(stamp)
	return EventSchedule.at(stamp or os.time(), Config.cycleSeconds, Config.activeSeconds, #Config.list)
end

local function defFor(schedule)
	return Config.list[schedule.eventIndex]
end

function EventService.current(stamp)
	local schedule = scheduleAt(stamp)
	return defFor(schedule), schedule
end

-- The running event definition, or nil outside the event window.
function EventService.Active(stamp)
	local def, schedule = EventService.current(stamp)
	if not schedule.active then
		return nil, schedule
	end
	return def, schedule
end

local function participantCount(cycleKey)
	local set = participants[cycleKey]
	if not set then
		return 0
	end
	local total = 0
	for _ in pairs(set) do
		total = total + 1
	end
	return total
end

-- Sent inside every state snapshot: id, countdown, effect and reward.
function EventService.Snapshot(stamp)
	local schedule = scheduleAt(stamp)
	local def = defFor(schedule)
	if not def then
		return nil
	end
	return {
		id = def.id,
		name = def.name,
		short = def.short,
		desc = def.desc,
		effect = def.effect,
		active = schedule.active,
		secondsLeft = schedule.secondsLeft,
		nextStart = schedule.nextStart,
		luckBonus = def.luckBonus or 0,
		qualityBonus = def.qualityBonus or 0,
		researchMult = def.researchMult or 1,
		reward = { cash = def.reward.cash, research = def.reward.research },
		participants = schedule.active and participantCount(schedule.cycleKey) or 0,
		cycleKey = schedule.cycleKey,
	}
end

function EventService.LuckBonus(stamp)
	local def = EventService.Active(stamp)
	return (def and def.luckBonus) or 0
end

function EventService.QualityBonus(stamp)
	local def = EventService.Active(stamp)
	return (def and def.qualityBonus) or 0
end

function EventService.ResearchMultiplier(stamp)
	local def = EventService.Active(stamp)
	return (def and def.researchMult) or 1
end

-- A player who digs during the event shares in the reward.
function EventService.Mark(player, stamp)
	local def, schedule = EventService.Active(stamp)
	if not def or not player then
		return false
	end
	participants[schedule.cycleKey] = participants[schedule.cycleKey] or {}
	participants[schedule.cycleKey][player.UserId] = true
	return true
end

local function announce(text)
	for _, player in ipairs(Players:GetPlayers()) do
		PlayerData.Toast(player, text, "info")
	end
end

local function payOut(cycleKey, def)
	local set = participants[cycleKey]
	participants[cycleKey] = nil
	if not set or not def then
		return 0
	end
	local paid = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if set[player.UserId] then
			local data = PlayerData.Get(player)
			local claim = data and EventReward.claim(data, cycleKey, def)
			if claim then
				PlayerData.GrantCash(player, claim.cash)
				PlayerData.GrantResearch(player, claim.research)
				PlayerData.Toast(player, string.format("%s over: +$%d, +%d research.", def.name, claim.cash, claim.research), "success")
				PlayerData.Touch(player)
				paid = paid + 1
			end
		end
	end
	return paid
end

function EventService.Start()
	task.spawn(function()
		while true do
			task.wait(Config.tickSeconds)
			local schedule = scheduleAt(os.time())
			local def = defFor(schedule)
			if #Players:GetPlayers() == 0 then
				-- No players: drop the run without paying anything.
				participants = {}
				announcedCycle = nil
				wasActive = false
			elseif schedule.active then
				if announcedCycle ~= schedule.cycleKey and def then
					announcedCycle = schedule.cycleKey
					announce(string.format("SERVER EVENT: %s. %s Reward at the end: $%d and %d research.",
						def.name, def.effect, def.reward.cash, def.reward.research))
				end
			elseif wasActive and announcedCycle == schedule.cycleKey then
				payOut(schedule.cycleKey, def)
				announcedCycle = nil
			end
			wasActive = schedule.active
		end
	end)
end

return EventService
