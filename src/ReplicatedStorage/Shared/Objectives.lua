--!nocheck
-- Objectives: pure progress for the always-visible objective chain. One step
-- at a time, advances on the matching gameplay event, never twice for the same
-- event, and the caller pays the reward that comes back.
local root = script.Parent.Parent
local Config = require(root.Config.Objectives)

local Objectives = {}

function Objectives.index(data, config)
	config = config or Config
	local index = math.floor(tonumber(data and data.objective and data.objective.index) or 1)
	return math.clamp(index, 1, #config.steps + 1)
end

function Objectives.current(data, config)
	config = config or Config
	local step = config.steps[Objectives.index(data, config)]
	return step
end

function Objectives.snapshot(data, config)
	config = config or Config
	local index = Objectives.index(data, config)
	local step = config.steps[index]
	if not step then
		return {
			index = #config.steps,
			total = #config.steps,
			done = true,
			title = "Chain complete",
			text = "Every first-session objective is done. Keep exploring.",
			reward = { cash = 0, research = 0 },
		}
	end
	return {
		index = index,
		total = #config.steps,
		done = false,
		title = step.title,
		text = step.text,
		kind = step.kind,
		reward = step.reward,
	}
end

-- Returns { advanced, step, finished, reward }. The index moves as soon as the
-- step completes, so a repeated event cannot pay the same step twice.
function Objectives.advance(data, event, config)
	config = config or Config
	if type(data) ~= "table" or type(event) ~= "table" or type(event.kind) ~= "string" then
		return { advanced = false }
	end
	if type(data.objective) ~= "table" then
		data.objective = { index = 1 }
	end
	local index = Objectives.index(data, config)
	local step = config.steps[index]
	if not step or step.kind ~= event.kind then
		return { advanced = false, index = index }
	end
	data.objective.index = index + 1
	local finished = data.objective.index > #config.steps
	local reward = step.reward or { cash = 0, research = 0 }
	if finished then
		reward = {
			cash = (reward.cash or 0) + ((config.finishReward and config.finishReward.cash) or 0),
			research = (reward.research or 0) + ((config.finishReward and config.finishReward.research) or 0),
		}
	end
	return {
		advanced = true,
		index = index,
		step = step,
		finished = finished,
		reward = reward,
	}
end

return Objectives
