--!nocheck
-- RegionPlanner: deterministic site layout for a region. Pure Lua (its own
-- number generator, no Roblox types) so the server and the data tests agree.
-- Sites keep clear of landmarks, blocked ground, the spawn pad and the gate.
local root = script.Parent.Parent
local Regions = require(root.Config.Regions)

local RegionPlanner = {}

local PREFIX = {
	desert = "des",
	frostline = "fro",
	overgrown = "ove",
	voltic = "vol",
	astral = "ast",
}

local function hash(text)
	local value = 5381
	for index = 1, #text do
		value = (value * 33 + string.byte(text, index)) % 2147483647
	end
	return math.max(1, value)
end

local function makeRandom(seed)
	local state = seed % 2147483647
	if state <= 0 then
		state = state + 2147483646
	end
	return function()
		state = (16807 * state) % 2147483647
		return (state - 1) / 2147483646
	end
end

-- Keep-out radius for a landmark footprint.
function RegionPlanner.keepOut(landmark)
	local scale = landmark.scale or 20
	local kind = landmark.kind
	if kind == "maze" then
		return scale * 0.98
	elseif kind == "crater" or kind == "bowl" then
		return scale * 1.05
	elseif kind == "dune" then
		return scale * 1.1
	end
	return scale * 0.9 + 12
end

function RegionPlanner.half(def)
	return (def.size.X * 0.5) - 70
end

local function inBlocked(def, x, z, margin)
	for _, circle in ipairs(def.blocked or {}) do
		local dx, dz = x - circle.x, z - circle.z
		local radius = (circle.radius or 20) + (margin or 26)
		if dx * dx + dz * dz <= radius * radius then
			return true
		end
	end
	return false
end

local function inLandmark(def, x, z, extra)
	for _, landmark in ipairs(def.landmarks or {}) do
		local dx, dz = x - landmark.x, z - landmark.z
		local radius = RegionPlanner.keepOut(landmark) + (extra or 0)
		if dx * dx + dz * dz <= radius * radius then
			return true
		end
	end
	return false
end

local function pickType(def, random)
	local mix = def.siteMix or { { type = "surface", weight = 1 } }
	local total = 0
	for _, entry in ipairs(mix) do
		total = total + entry.weight
	end
	local roll = random() * total
	for _, entry in ipairs(mix) do
		roll = roll - entry.weight
		if roll <= 0 then
			return entry.type
		end
	end
	return mix[#mix].type
end

-- Plan entries: { id, region, zone, type, x, z, deep, requires }
function RegionPlanner.plan(def)
	local random = makeRandom(hash(def.id))
	local spawn = def.spawnLocal or { x = 0, z = 0 }
	local gate = def.gate or { x = 0, z = 0 }
	local half = RegionPlanner.half(def)
	local candidates = {}

	local step = 96
	for gridX = -half, half, step do
		for gridZ = -half, half, step do
			local x = gridX + (random() * 2 - 1) * 24
			local z = gridZ + (random() * 2 - 1) * 24
			if math.abs(x) <= half and math.abs(z) <= half
				and not inBlocked(def, x, z, 28)
				and not inLandmark(def, x, z, 6)
				and (x - spawn.x) ^ 2 + (z - spawn.z) ^ 2 >= 70 * 70
				and (x - gate.x) ^ 2 + (z - gate.z) ^ 2 >= 60 * 60 then
				table.insert(candidates, { x = x, z = z })
			end
		end
	end

	-- Deterministic shuffle.
	for index = #candidates, 2, -1 do
		local other = math.floor(random() * index) + 1
		candidates[index], candidates[other] = candidates[other], candidates[index]
	end

	local chosen = {}
	local spacing = 62
	local target = def.siteCount or 20
	for pass = 1, 2 do
		for _, candidate in ipairs(candidates) do
			if #chosen >= target then
				break
			end
			local ok = true
			for _, site in ipairs(chosen) do
				if (site.x - candidate.x) ^ 2 + (site.z - candidate.z) ^ 2 < spacing * spacing then
					ok = false
					break
				end
			end
			if ok then
				table.insert(chosen, candidate)
			end
		end
		spacing = 44
	end

	local prefix = PREFIX[def.id] or string.sub(def.id, 1, 3)
	for index, spot in ipairs(chosen) do
		spot.type = pickType(def, random)
		spot.id = string.format("%s_%02d", prefix, index)
	end

	-- Deep sites are the farthest from the spawn pad.
	local deep = def.deep
	if deep and deep.count and deep.count > 0 then
		table.sort(chosen, function(a, b)
			local da = (a.x - spawn.x) ^ 2 + (a.z - spawn.z) ^ 2
			local db = (b.x - spawn.x) ^ 2 + (b.z - spawn.z) ^ 2
			return da > db
		end)
		for index, spot in ipairs(chosen) do
			if index <= deep.count then
				spot.deep = true
				spot.requires = deep.equipment
			else
				spot.deep = false
			end
		end
	end

	local plan = {}
	for _, spot in ipairs(chosen) do
		table.insert(plan, {
			id = spot.id,
			region = def.id,
			zone = "main",
			type = spot.type,
			x = spot.x,
			z = spot.z,
			deep = spot.deep == true,
			requires = spot.requires,
		})
	end
	return plan
end

-- Returns a list of readable problems; empty means the plan is safe.
function RegionPlanner.validate(def, plan)
	local problems = {}
	local spawn = def.spawnLocal or { x = 0, z = 0 }
	local gate = def.gate
	local half = RegionPlanner.half(def)
	if not gate then
		table.insert(problems, def.id .. ": no travel gate")
	end
	if #plan < 18 then
		table.insert(problems, string.format("%s: only %d sites planned", def.id, #plan))
	end
	local spawnDistance = math.sqrt(spawn.x * spawn.x + spawn.z * spawn.z)
	if math.abs(spawn.x) > half or math.abs(spawn.z) > half then
		table.insert(problems, def.id .. ": spawn outside the ground plate")
	end
	if spawnDistance > half then
		table.insert(problems, def.id .. ": spawn too close to the edge")
	end
	for _, site in ipairs(plan) do
		if math.abs(site.x) > half or math.abs(site.z) > half then
			table.insert(problems, site.id .. ": site outside walkable ground")
		end
		if inBlocked(def, site.x, site.z) then
			table.insert(problems, site.id .. ": site inside blocked ground")
		end
		if inLandmark(def, site.x, site.z, 2) then
			table.insert(problems, site.id .. ": site inside a landmark")
		end
	end
	if gate then
		if math.abs(gate.x) > half or math.abs(gate.z) > half then
			table.insert(problems, def.id .. ": gate outside the ground plate")
		end
		if inBlocked(def, gate.x, gate.z) then
			table.insert(problems, def.id .. ": gate on blocked ground")
		end
		if inLandmark(def, gate.x, gate.z, 2) then
			table.insert(problems, def.id .. ": gate inside a landmark")
		end
		local distance = math.sqrt((gate.x - spawn.x) ^ 2 + (gate.z - spawn.z) ^ 2)
		if distance > 320 then
			table.insert(problems, string.format("%s: gate is %.0f studs from spawn", def.id, distance))
		end
	end
	return problems
end

return RegionPlanner
