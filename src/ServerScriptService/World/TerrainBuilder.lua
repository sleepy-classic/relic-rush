--!nocheck
-- TerrainBuilder: the rolling ground around the outpost. A heightfield of
-- grass parts (24 studs each) instead of one flat slab, plus a ridge, a small
-- valley, a creek that sits lower than the fields, boulders, a treeline and
-- distant hills so the horizon is never empty.
local BuildKit = require(script.Parent.BuildKit)
local WorldPalette = require(script.Parent.WorldPalette)
local Layout = require(script.Parent.OutpostLayout)

local TerrainBuilder = {}

local random = Random.new(77123)

local function smoothstep(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function distance2(x, z, cx, cz)
	local dx, dz = x - cx, z - cz
	return math.sqrt(dx * dx + dz * dz)
end

-- The creek line: a gentle curve through the south-east fields.
local function creekX(z)
	return 252 + 26 * math.sin(z * 0.009)
end

local function rawHeight(x, z)
	local h = 2.4 * math.sin(x * 0.0105) * math.cos(z * 0.0125)
		+ 1.5 * math.sin((x + z) * 0.016)
		+ 0.9 * math.cos(x * 0.029 - z * 0.022)

	-- Ridge line across the north edge.
	local ridge = math.exp(-((z + 336) ^ 2) / (2 * 62 ^ 2))
	h = h + 30 * ridge * (0.85 + 0.15 * math.sin(x * 0.019))

	-- A small valley in the south-east, between the outpost and the creek.
	local vx, vz = 176, 226
	local valley = math.exp(-((distance2(x, z, vx, vz) ^ 2)) / (2 * 96 ^ 2))
	h = h - 9 * valley

	-- Creek channel: lower than the fields on both sides.
	if z > 20 then
		local bank = smoothstep((z - 20) / 70)
		local d = math.abs(x - creekX(z))
		h = h - 6.5 * bank * math.exp(-(d * d) / (2 * 26 ^ 2))
	end

	-- Land lifts toward the border so the skyline closes in.
	local radius = math.sqrt(x * x + z * z)
	h = h + smoothstep((radius - 300) / 110) * 14
	return h
end

local function flattened(height, x, z, spots)
	local result = height
	for _, spot in ipairs(spots) do
		local d = distance2(x, z, spot.x, spot.z)
		if d < spot.r then
			local weight = smoothstep(d / spot.r)
			result = result * weight
		end
	end
	return result
end

-- spots: { {x=, z=, r=}, ... } areas that must stay flat and walkable.
local activeSpots = {}

function TerrainBuilder.HeightAt(x, z, spots)
	return flattened(rawHeight(x, z), x, z, spots or activeSpots)
end

function TerrainBuilder.FlatSpots()
	local spots = {
		{ x = 0, z = 0, r = Layout.FlattenOutpostRadius },
	}
	for _, center in ipairs(Layout.PlotCenters()) do
		table.insert(spots, { x = center.X, z = center.Z, r = Layout.FlattenPlotRadius })
	end
	return spots
end

local function addSiteSpots(spots, sites)
	for _, site in ipairs(sites or {}) do
		table.insert(spots, { x = site.position.X, z = site.position.Z, r = Layout.FlattenSiteRadius })
	end
	return spots
end

local function tile(parent, x, z, top, size)
	-- Deep enough that the ridge and the raised border still meet the far plane.
	local depth = 60
	BuildKit.part(
		parent,
		"Ground",
		Vector3.new(size + 1, depth, size + 1),
		CFrame.new(x, top - depth / 2, z),
		top < -1 and "Dirt" or (top > 16 and "Rock" or "Grass")
	)
end

local function tree(parent, x, z, scale, baseY)
	local height = 10 * scale
	baseY = baseY or 0
	BuildKit.part(parent, "Trunk", Vector3.new(1.6 * scale, height, 1.6 * scale), CFrame.new(x, baseY + height / 2 - 0.4, z), "Wood")
	local crown = BuildKit.ball(parent, "Crown", Vector3.new(10 * scale, 7 * scale, 10 * scale), CFrame.new(x, baseY + height + 1.2 * scale, z), "GrassDark", {
		canCollide = false,
	})
	crown.CanQuery = false
	local crownTop = BuildKit.ball(parent, "CrownTop", Vector3.new(6.6 * scale, 5.2 * scale, 6.6 * scale), CFrame.new(x + 1.2, baseY + height + 3.4 * scale, z - 0.8), "Grass", {
		canCollide = false,
	})
	crownTop.CanQuery = false
end

local function conifer(parent, x, z, scale, baseY)
	local height = 13 * scale
	baseY = baseY or 0
	BuildKit.part(parent, "Trunk", Vector3.new(1.2 * scale, height, 1.2 * scale), CFrame.new(x, baseY + height / 2 - 0.5, z), "WoodDark")
	for level = 1, 3 do
		local width = (9 - level * 2) * scale
		local cone = BuildKit.part(parent, "Boughs", Vector3.new(width, 5.5 * scale, width), CFrame.new(x, baseY + height * 0.55 + level * 3.2 * scale, z), "GrassDark", {
			shape = Enum.PartType.Cylinder,
			canCollide = false,
		})
		cone.CanQuery = false
	end
end

local function boulder(parent, x, z, scale, baseY)
	BuildKit.ball(parent, "Boulder", Vector3.new(6 * scale, 4.4 * scale, 5.2 * scale), CFrame.new(x, (baseY or 0) + 1.1 * scale, z) * CFrame.Angles(0, math.rad(random:NextInteger(0, 180)), 0), "Rock", {
		reflectance = 0.02,
	})
end

local function farHill(parent, x, z, width, height)
	BuildKit.ball(parent, "FarHill", Vector3.new(width, height, width * 0.8), CFrame.new(x, height * 0.28 - 2, z), "GrassDark", {
		canCollide = false,
		canQuery = false,
	})
end

local function distantRuin(parent, x, z, rotation)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotation), 0)
	for index = 1, 3 do
		local height = 26 + index * 9
		BuildKit.part(parent, "FarTower", Vector3.new(9, height, 9), base * CFrame.new(index * 5, height / 2 - 1, 0), "StoneDark", {
			canCollide = false,
			canQuery = false,
		})
	end
	BuildKit.part(parent, "FarWall", Vector3.new(56, 12, 6), base * CFrame.new(0, 5, 22), "Stone", {
		canCollide = false,
		canQuery = false,
	})
end

local function buildCreek(parent, spots)
	for z = 40, 392, 18 do
		local x = creekX(z)
		local bed = TerrainBuilder.HeightAt(x, z, spots)
		BuildKit.part(parent, "CreekWater", Vector3.new(46, 1.4, 20), CFrame.new(x, math.min(bed + 3.2, -1.2), z), "Dirt", {
			transparency = 0.18,
			canCollide = false,
			canQuery = false,
		})
		local water = BuildKit.part(parent, "CreekSurface", Vector3.new(44, 0.6, 19), CFrame.new(x, math.min(bed + 3.2, -1.2) + 0.7, z), "Grass", {
			transparency = 0.22,
			canCollide = false,
			canQuery = false,
		})
		water.Color = Color3.fromRGB(58, 106, 118)
		water.Material = Enum.Material.Water
		water.Reflectance = 0.12
	end
end

local function isClear(x, z, spots)
	if distance2(x, z, 0, 0) < 70 then
		return false
	end
	for _, spot in ipairs(spots) do
		if distance2(x, z, spot.x, spot.z) < spot.r + 6 then
			return false
		end
	end
	if z > 30 and math.abs(x - creekX(z)) < 40 then
		return false
	end
	return true
end

function TerrainBuilder.Build(parent, sites)
	local model = Instance.new("Model")
	model.Name = "MeadowlandsTerrain"
	model.Parent = parent

	local spots = addSiteSpots(TerrainBuilder.FlatSpots(), sites)
	activeSpots = spots

	-- A base plate far below hides the void past the tiled field.
	local far = BuildKit.part(model, "FarGround", Vector3.new(3200, 6, 3200), CFrame.new(0, -4.5, 0), "GrassDark")
	far.CanQuery = false

	local tileSize = Layout.TileSize
	local extent = Layout.WorldExtent
	local count = math.floor((extent * 2) / tileSize)
	for ix = 0, count - 1 do
		for iz = 0, count - 1 do
			local x = -extent + ix * tileSize + tileSize / 2
			local z = -extent + iz * tileSize + tileSize / 2
			local top = TerrainBuilder.HeightAt(x, z, spots)
			tile(model, x, z, top, tileSize)
		end
	end

	buildCreek(model, spots)

	-- Boulders and trees, kept off the walkable clearings.
	for _ = 1, 26 do
		local angle = random:NextNumber() * math.pi * 2
		local radius = 118 + random:NextNumber() * 250
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		if isClear(x, z, spots) then
			boulder(model, x, z, 0.8 + random:NextNumber() * 0.9, TerrainBuilder.HeightAt(x, z, spots))
		end
	end
	for _ = 1, 38 do
		local angle = random:NextNumber() * math.pi * 2
		local radius = 120 + random:NextNumber() * 260
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		if isClear(x, z, spots) then
			tree(model, x, z, 0.9 + random:NextNumber() * 0.5, TerrainBuilder.HeightAt(x, z, spots))
		end
	end
	for index = 0, 23 do
		local angle = math.rad(index * 15 + 7)
		local radius = 372 + random:NextNumber() * 36
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		conifer(model, x, z, 1.1 + random:NextNumber() * 0.6, TerrainBuilder.HeightAt(x, z, spots))
	end

	-- The horizon: distant hills and two ruined silhouettes.
	local horizon = {
		{ -640, -520, 520, 190 },
		{ -180, -700, 640, 230 },
		{ 360, -640, 560, 205 },
		{ 700, -260, 520, 180 },
		{ 700, 300, 600, 210 },
		{ 380, 680, 560, 190 },
		{ -220, 700, 620, 220 },
		{ -680, 380, 540, 185 },
		{ -720, -120, 500, 170 },
	}
	for _, hillSpot in ipairs(horizon) do
		farHill(model, hillSpot[1], hillSpot[2], hillSpot[3], hillSpot[4])
	end
	distantRuin(model, -470, -300, 18)
	distantRuin(model, 420, 470, -32)

	return model, spots
end

return TerrainBuilder
