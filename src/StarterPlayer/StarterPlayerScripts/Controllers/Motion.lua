--!nocheck
-- Motion: the one shared tick. Every moving effect registers a step here and
-- this file owns the only Heartbeat connection used for motion, so the whole
-- game adds one tick instead of one per effect. A step may move a part or
-- change a colour. A step must never create an instance.
local RunService = game:GetService("RunService")

local Motion = {}

local updaters = {}
local order = {}
local warned = {}
local elapsed = 0
local frames = 0
local running = false

local function step(delta)
	-- A lag spike must not teleport the effects across the screen.
	local dt = math.min(math.max(delta, 0), 0.1)
	elapsed = elapsed + dt
	frames = frames + 1
	for index = 1, #order do
		local name = order[index]
		local update = updaters[name]
		if update then
			local ok, err = pcall(update, dt, elapsed)
			if not ok and not warned[name] then
				warned[name] = true
				warn(string.format("[RelicRush] Motion step %s stopped: %s", name, tostring(err)))
			end
		end
	end
end

function Motion.start()
	if running then
		return
	end
	running = true
	RunService.Heartbeat:Connect(step)
end

function Motion.every(name, update)
	if not updaters[name] then
		table.insert(order, name)
	end
	updaters[name] = update
	warned[name] = nil
end

function Motion.stop(name)
	if not updaters[name] then
		return
	end
	updaters[name] = nil
	for index = 1, #order do
		if order[index] == name then
			table.remove(order, index)
			break
		end
	end
end

function Motion.status()
	return {
		running = running,
		steps = #order,
		elapsed = elapsed,
		frames = frames,
	}
end

return Motion
