--!nocheck
-- TutorialFlow: pure tutorial progress. The server owns the step and the
-- reward, and a step can only advance on its own hook, once.
local root = script.Parent.Parent
local Config = require(root.Config.Tutorial)

local TutorialFlow = {}

function TutorialFlow.current(tutorial, config)
	config = config or Config
	if not tutorial or tutorial.done then
		return nil
	end
	return config.steps[math.clamp(math.floor(tonumber(tutorial.step) or 1), 1, #config.steps)]
end

-- Returns advanced (bool), completed (bool: the finish reward is due now) and
-- the step that was finished.
function TutorialFlow.advance(tutorial, hook, config)
	config = config or Config
	if not tutorial or tutorial.done then
		return false, false, nil
	end
	local step = TutorialFlow.current(tutorial, config)
	if not step or step.hook ~= hook then
		return false, false, nil
	end
	tutorial.step = (tonumber(tutorial.step) or 1) + 1
	if tutorial.step > #config.steps then
		tutorial.done = true
		if not tutorial.rewarded then
			tutorial.rewarded = true
			return true, true, step
		end
	end
	return true, false, step
end

function TutorialFlow.skip(tutorial)
	if not tutorial or tutorial.done then
		return false
	end
	tutorial.skipped = true
	tutorial.done = true
	return true
end

function TutorialFlow.replay(tutorial)
	if not tutorial then
		return false
	end
	tutorial.step = 1
	tutorial.done = false
	tutorial.skipped = false
	return true
end

return TutorialFlow
