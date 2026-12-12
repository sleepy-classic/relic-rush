--!nocheck
-- Goals: pure daily and weekly goal maths. The day and week keys come from
-- os.time() in UTC, so every server resets at the same moment. Progress and
-- claims live in the profile, so a rejoin never loses or doubles a claim.
local root = script.Parent.Parent
local Config = require(root.Config.Goals)

local Goals = {}

local SECONDS_PER_DAY = 86400

function Goals.dayKey(stamp)
	return math.floor((tonumber(stamp) or os.time()) / SECONDS_PER_DAY)
end

-- 1970-01-01 was a Thursday. Adding three days puts the week boundary on
-- Monday 00:00 UTC.
function Goals.weekKey(stamp)
	return math.floor((Goals.dayKey(stamp) + 3) / 7)
end

local function fill(list, target)
	for _, def in ipairs(list) do
		local entry = target[def.id]
		if type(entry) ~= "table" then
			entry = { progress = 0, claimed = false }
			target[def.id] = entry
		end
		entry.progress = math.max(0, math.floor(tonumber(entry.progress) or 0))
		entry.claimed = entry.claimed == true
	end
end

-- Starts a new day or week when the clock says so. Returns what was reset.
function Goals.ensure(data, stamp, config)
	config = config or Config
	if type(data.goals) ~= "table" then
		data.goals = {}
	end
	local goals = data.goals
	local day = Goals.dayKey(stamp)
	local week = Goals.weekKey(stamp)
	local dayReset = goals.day ~= day
	local weekReset = goals.week ~= week
	if dayReset then
		goals.day = day
		goals.daily = {}
	end
	if weekReset then
		goals.week = week
		goals.weekly = {}
	end
	if type(goals.daily) ~= "table" then
		goals.daily = {}
	end
	if type(goals.weekly) ~= "table" then
		goals.weekly = {}
	end
	fill(config.daily, goals.daily)
	fill(config.weekly, goals.weekly)
	return { dayReset = dayReset, weekReset = weekReset, day = day, week = week }
end

local function applyEvent(goals, list, event)
	local moved = 0
	local completed = {}
	local amount = math.max(1, math.floor(tonumber(event.amount) or 1))
	for _, def in ipairs(list) do
		local entry = goals[def.id]
		if entry and not entry.claimed and def.kind == event.kind and entry.progress < def.target then
			entry.progress = math.min(def.target, entry.progress + amount)
			moved = moved + 1
			if entry.progress >= def.target then
				table.insert(completed, def)
			end
		end
	end
	return moved, completed
end

-- Applies one gameplay event to both lists. Returns how many goals moved and
-- the goals that just became complete.
function Goals.track(data, event, stamp, config)
	config = config or Config
	if type(event) ~= "table" or type(event.kind) ~= "string" then
		return 0, {}
	end
	Goals.ensure(data, stamp, config)
	local goals = data.goals
	local movedDaily, doneDaily = applyEvent(goals.daily, config.daily, event)
	local movedWeekly, doneWeekly = applyEvent(goals.weekly, config.weekly, event)
	local completed = {}
	for _, def in ipairs(doneDaily) do
		table.insert(completed, def)
	end
	for _, def in ipairs(doneWeekly) do
		table.insert(completed, def)
	end
	return movedDaily + movedWeekly, completed
end

-- Claim once. The reward is paid by the caller only when a def comes back.
function Goals.claim(data, period, id, stamp, config)
	config = config or Config
	if period ~= "daily" and period ~= "weekly" then
		return nil, "bad_period"
	end
	if type(id) ~= "string" or #id > 48 then
		return nil, "bad_goal"
	end
	Goals.ensure(data, stamp, config)
	local list = config[period]
	local def = nil
	for _, candidate in ipairs(list) do
		if candidate.id == id then
			def = candidate
			break
		end
	end
	if not def then
		return nil, "bad_goal"
	end
	local entry = data.goals[period][id]
	if not entry then
		return nil, "bad_goal"
	end
	if entry.claimed then
		return nil, "already_claimed"
	end
	if entry.progress < def.target then
		return nil, "not_complete"
	end
	entry.claimed = true
	return def
end

-- The client view: every goal with its progress, claim state and reward.
function Goals.snapshot(data, stamp, config)
	config = config or Config
	Goals.ensure(data, stamp, config)
	local out = { day = data.goals.day, week = data.goals.week, daily = {}, weekly = {} }
	for _, period in ipairs({ "daily", "weekly" }) do
		for _, def in ipairs(config[period]) do
			local entry = data.goals[period][def.id] or { progress = 0, claimed = false }
			table.insert(out[period], {
				id = def.id,
				title = def.title,
				desc = def.desc,
				kind = def.kind,
				target = def.target,
				progress = math.min(def.target, entry.progress or 0),
				claimed = entry.claimed == true,
				reward = def.reward,
			})
		end
	end
	return out
end

return Goals
