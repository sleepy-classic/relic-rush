--!nocheck
-- DetailKit: the shared look kit. It turns flat slabs into built surfaces:
-- paved floors with joints, brick walls with a cap course and pillars, arches,
-- framed doors and windows, crates, barrels, lamps, banners, rope and rubble.
-- Every function takes a ground CFrame and returns parts that sit on it, so
-- nothing floats. Colours and materials come from WorldPalette only.
local BuildKit = require(script.Parent.BuildKit)
local WorldPalette = require(script.Parent.WorldPalette)

local DetailKit = {}

-- Deterministic random, so a rebuild gives the same world.
local function makeRandom(seed)
	local state = math.abs(math.floor(seed or 1)) % 2147483647
	if state <= 0 then
		state = state + 2147483646
	end
	return function()
		state = (16807 * state) % 2147483647
		return (state - 1) / 2147483646
	end
end

function DetailKit.random(seed)
	return makeRandom(seed)
end

-- Move a colour toward white (amount > 0) or black (amount < 0).
function DetailKit.shade(color, amount)
	local r, g, b = color.R, color.G, color.B
	if amount >= 0 then
		r = r + (1 - r) * amount
		g = g + (1 - g) * amount
		b = b + (1 - b) * amount
	else
		local k = 1 + amount
		r, g, b = r * k, g * k, b * k
	end
	return Color3.fromRGB(
		math.floor(math.clamp(r, 0, 1) * 255 + 0.5),
		math.floor(math.clamp(g, 0, 1) * 255 + 0.5),
		math.floor(math.clamp(b, 0, 1) * 255 + 0.5)
	)
end

local function p(parent, name, size, cframe, key, options)
	return BuildKit.part(parent, name, size, cframe, key, options)
end

local function tint(part, color)
	if color then
		part.Color = color
	end
	return part
end

-- ===== Floors =============================================================
-- A paved floor built from slabs with a real joint between them. The grid is
-- centred on (opts.x, opts.z) in the local space of `origin`.
function DetailKit.paving(parent, origin, opts)
	opts = opts or {}
	local width = opts.width or 24
	local depth = opts.depth or 24
	local y = opts.y or 0.14
	local slabX = opts.slabX or 4
	local slabZ = opts.slabZ or 3
	local joint = opts.joint or 0.22
	local key = opts.key or "Cobblestone"
	local colors = opts.colors or { WorldPalette.Cobble, WorldPalette.CobbleLight, WorldPalette.Stone }
	local random = makeRandom(opts.seed or 7)
	local rows = math.max(1, math.floor(depth / slabZ))
	local cols = math.max(1, math.floor(width / slabX))
	local left = (opts.x or 0) - (cols * slabX) * 0.5
	local back = (opts.z or 0) - (rows * slabZ) * 0.5
	local count = 0
	for row = 0, rows - 1 do
		local shift = (row % 2 == 0) and 0 or slabX * 0.5
		for col = 0, cols - 1 do
			local cx = left + col * slabX + slabX * 0.5 + shift
			if cx - slabX * 0.5 >= left - 0.01 and cx + slabX * 0.5 <= left + cols * slabX + 0.01 then
				local cz = back + row * slabZ + slabZ * 0.5
				local part = p(parent, opts.name or "Paving", Vector3.new(slabX - joint, 0.3, slabZ - joint), origin * CFrame.new(cx, y, cz) * CFrame.Angles(0, math.rad(random() * 2.4 - 1.2), 0), key, {
					canCollide = false,
					castShadow = false,
				})
				part.CanQuery = false
				tint(part, colors[1 + math.floor(random() * #colors)])
				count = count + 1
			end
		end
	end
	return count
end

-- A narrow kerb or step edge with a trimmed cap. Sits with its base at y.
function DetailKit.kerb(parent, name, origin, x, z, length, y, opts)
	opts = opts or {}
	local height = opts.height or 0.5
	local width = opts.width or 0.8
	local key = opts.key or "StoneDark"
	local cframe = origin * CFrame.new(x, y + height * 0.5, z)
	if opts.yaw then
		cframe = cframe * CFrame.Angles(0, opts.yaw, 0)
	end
	local body = p(parent, name, Vector3.new(width, height, length), cframe, key, { canCollide = false, castShadow = false })
	tint(body, opts.color)
	local cap = p(parent, name .. "Cap", Vector3.new(width + 0.35, 0.16, length), origin * CFrame.new(x, y + height + 0.08, z) * CFrame.Angles(0, opts.yaw or 0, 0), "CobbleLight", {
		canCollide = false,
		castShadow = false,
	})
	cap.CanQuery = false
	return body
end

-- ===== Walls and pillars ==================================================
-- A brick wall with a base course, a cap course and panel strips. The cframe
-- is the bottom centre of the wall and the wall runs along its local X axis.
function DetailKit.wall(parent, name, cframe, length, height, thickness, opts)
	opts = opts or {}
	local key = opts.key or "Brick"
	local color = opts.color
	local body = p(parent, name, Vector3.new(length, height, thickness), cframe * CFrame.new(0, height * 0.5, 0), key, {})
	tint(body, color)
	p(parent, name .. "Footing", Vector3.new(length + 0.5, 0.7, thickness + 0.45), cframe * CFrame.new(0, 0.35, 0), "StoneDark", {})
	p(parent, name .. "Cap", Vector3.new(length + 0.9, 0.5, thickness + 0.9), cframe * CFrame.new(0, height + 0.25, 0), "Slate", {
		castShadow = true,
	})
	p(parent, name .. "CapTop", Vector3.new(length + 1.1, 0.18, thickness + 1.1), cframe * CFrame.new(0, height + 0.56, 0), "Stone", {
		canCollide = false,
	})
	-- Panel strips break the brick face into bays that read at a distance.
	local bays = opts.bays or math.max(1, math.floor(length / 8))
	for index = 1, bays - 1 do
		local x = -length * 0.5 + (length / bays) * index
		p(parent, name .. "Bay", Vector3.new(0.32, height - 0.4, thickness + 0.16), cframe * CFrame.new(x, height * 0.5 - 0.1, 0), "StoneDark", {
			canCollide = false,
			castShadow = false,
		})
	end
	if opts.quoins then
		for index = 0, math.floor(height / 2) - 1 do
			local x = length * 0.5 - 0.45
			local y = 0.9 + index * 2
			p(parent, name .. "Quoin", Vector3.new(0.9, 1.5, thickness + 0.3), cframe * CFrame.new(x, y, 0), "Limestone", {
				canCollide = false,
			})
			p(parent, name .. "QuoinL", Vector3.new(0.9, 1.5, thickness + 0.3), cframe * CFrame.new(-x, y + 1, 0), "Limestone", {
				canCollide = false,
			})
		end
	end
	return body
end

-- A square pillar: plinth, shaft, cap course and finial.
function DetailKit.pillar(parent, name, base, x, z, height, opts)
	opts = opts or {}
	local width = opts.width or 2.2
	local key = opts.key or "Brick"
	local color = opts.color
	local lift = opts.lift or 0
	p(parent, name .. "Plinth", Vector3.new(width + 0.9, 0.7, width + 0.9), base * CFrame.new(x, lift + 0.35, z), "StoneDark", {})
	local shaft = p(parent, name, Vector3.new(width, height, width), base * CFrame.new(x, lift + 0.7 + height * 0.5, z), key, {})
	tint(shaft, color)
	p(parent, name .. "Cap", Vector3.new(width + 0.7, 0.5, width + 0.7), base * CFrame.new(x, lift + 0.7 + height + 0.25, z), "Slate", {})
	p(parent, name .. "CapTop", Vector3.new(width + 0.95, 0.2, width + 0.95), base * CFrame.new(x, lift + 0.7 + height + 0.6, z), "Stone", {
		canCollide = false,
	})
	if opts.finial ~= false then
		local ball = BuildKit.ball(parent, name .. "Finial", Vector3.new(width * 0.7, width * 0.7, width * 0.7), base * CFrame.new(x, lift + 0.7 + height + 1.05, z), "Limestone", {
			canCollide = false,
		})
		tint(ball, opts.finialColor)
	end
	return shaft
end

-- A round arch in the XY plane with a keystone and a lantern under it.
function DetailKit.arch(parent, name, base, x, z, span, height, opts)
	opts = opts or {}
	local depth = opts.depth or 2.6
	local key = opts.key or "Brick"
	local color = opts.color
	local thickness = opts.thickness or 1.3
	local radius = span * 0.5
	local spring = math.max(2, height - radius)
	for side = -1, 1, 2 do
		p(parent, name .. "Pier", Vector3.new(1.9, spring, depth), base * CFrame.new(x + side * radius, spring * 0.5, z), key, {})
		p(parent, name .. "Plinth", Vector3.new(2.6, 0.6, depth + 0.5), base * CFrame.new(x + side * radius, 0.3, z), "StoneDark", {})
		p(parent, name .. "Impost", Vector3.new(2.6, 0.45, depth + 0.6), base * CFrame.new(x + side * radius, spring - 0.2, z), "Limestone", {
			canCollide = false,
		})
	end
	local segments = opts.segments or 9
	local segmentLength = radius * math.pi / segments + 0.5
	for index = 0, segments - 1 do
		local angle = math.pi * (index + 0.5) / segments
		local cx = x + math.cos(angle) * radius
		local cy = spring + math.sin(angle) * radius
		local piece = p(parent, name .. "Voussoir", Vector3.new(segmentLength, thickness, depth), base * CFrame.new(cx, cy, z) * CFrame.Angles(0, 0, angle + math.pi * 0.5), key, {})
		tint(piece, color)
	end
	p(parent, name .. "Keystone", Vector3.new(1.5, 2, depth + 0.45), base * CFrame.new(x, spring + radius + 0.35, z), "Limestone", {})
	if opts.lantern ~= false then
		local material = opts.lanternMaterial or "NeonAmber"
		local glass = p(parent, name .. "Lantern", Vector3.new(1.1, 1.5, 1.1), base * CFrame.new(x, spring + radius - 1.1, z), "Glass", {
			transparency = 0.4,
			canCollide = false,
		})
		glass.CanQuery = false
		local lens = p(parent, name .. "Lens", Vector3.new(0.8, 0.9, 0.8), base * CFrame.new(x, spring + radius - 1.2, z), material, {
			canCollide = false,
		})
		lens.CanQuery = false
		BuildKit.light(lens, opts.lightColor or WorldPalette.WarmWhite, opts.brightness or 1.5, opts.range or 24, false)
		p(parent, name .. "Hanger", Vector3.new(0.2, 0.9, 0.2), base * CFrame.new(x, spring + radius - 0.2, z), "Iron", {
			canCollide = false,
		})
	end
	return parent:FindFirstChild(name .. "Keystone")
end

-- A frame around a door or a window: four bars and a lintel.
function DetailKit.frame(parent, name, cframe, width, height, thickness, depth, key, color)
	local halfW = width * 0.5
	for side = -1, 1, 2 do
		local bar = p(parent, name .. "Side", Vector3.new(thickness, height, depth), cframe * CFrame.new(side * (halfW + thickness * 0.5), height * 0.5, 0), key or "Timber", {})
		tint(bar, color)
	end
	local top = p(parent, name .. "Head", Vector3.new(width + thickness * 2, thickness, depth), cframe * CFrame.new(0, height + thickness * 0.5, 0), key or "Timber", {})
	tint(top, color)
	local sill = p(parent, name .. "Sill", Vector3.new(width + thickness * 2.6, thickness * 0.7, depth + 0.5), cframe * CFrame.new(0, -thickness * 0.35, 0), "Stone", {
		canCollide = false,
	})
	sill.CanQuery = false
	return top
end

-- ===== Props ==============================================================
-- A plank crate with metal bands and corner posts. The cframe is the ground
-- centre under the crate.
function DetailKit.crate(parent, cframe, scale, opts)
	opts = opts or {}
	scale = scale or 2.4
	local key = opts.key or "WoodPlanks"
	local color = opts.color
	local body = p(parent, "Crate", Vector3.new(scale, scale, scale), cframe * CFrame.new(0, scale * 0.5, 0) * CFrame.Angles(0, opts.yaw or 0, 0), key, {})
	tint(body, color)
	for _, y in ipairs({ 0.26, 0.76 }) do
		p(parent, "CrateBand", Vector3.new(scale * 1.06, scale * 0.12, scale * 1.06), body.CFrame * CFrame.new(0, (y - 0.5) * scale, 0), "Iron", {
			canCollide = false,
			castShadow = false,
		})
	end
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		p(parent, "CratePost", Vector3.new(scale * 0.13, scale * 1.02, scale * 0.13), body.CFrame * CFrame.new(corner[1] * scale * 0.47, 0, corner[2] * scale * 0.47), "WoodDark", {
			canCollide = false,
			castShadow = false,
		})
	end
	p(parent, "CrateLid", Vector3.new(scale * 1.04, scale * 0.08, scale * 1.04), body.CFrame * CFrame.new(0, scale * 0.5, 0), "WoodDark", {
		canCollide = false,
		castShadow = false,
	})
	return body
end

-- A staved barrel with two iron hoops. The cframe is the ground centre.
function DetailKit.barrel(parent, cframe, scale, opts)
	opts = opts or {}
	scale = scale or 2.2
	local height = scale * 1.25
	local body = BuildKit.cylinder(parent, "Barrel", Vector3.new(height, scale, scale), cframe * CFrame.new(0, height * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), opts.key or "Wood", {})
	tint(body, opts.color)
	for _, y in ipairs({ 0.22, 0.78 }) do
		BuildKit.cylinder(parent, "BarrelHoop", Vector3.new(height * 0.1, scale + 0.14, scale + 0.14), cframe * CFrame.new(0, height * y, 0) * CFrame.Angles(0, 0, math.rad(90)), "Iron", {
			canCollide = false,
			castShadow = false,
		})
	end
	BuildKit.cylinder(parent, "BarrelLid", Vector3.new(0.14, scale * 0.92, scale * 0.92), cframe * CFrame.new(0, height + 0.07, 0) * CFrame.Angles(0, 0, math.rad(90)), "WoodDark", {
		canCollide = false,
		castShadow = false,
	})
	return body
end

-- A lamp post with a warm lantern head and a real PointLight. Returns the head.
function DetailKit.lamp(parent, name, base, x, z, y, height, opts)
	opts = opts or {}
	local postColor = opts.postColor or WorldPalette.Iron
	local lightColor = opts.lightColor or WorldPalette.WarmWhite
	local lift = y or 0
	p(parent, name .. "Plinth", Vector3.new(2, 0.5, 2), base * CFrame.new(x, lift + 0.25, z), "StoneDark", {})
	local post = BuildKit.cylinder(parent, name .. "Post", Vector3.new(height, 0.42, 0.42), base * CFrame.new(x, lift + 0.5 + height * 0.5, z) * CFrame.Angles(0, 0, math.rad(90)), "Iron", {
		reflectance = 0.15,
	})
	tint(post, postColor)
	p(parent, name .. "Arm", Vector3.new(0.28, 0.28, 1.1), base * CFrame.new(x, lift + height + 0.42, z + 0.45), "Iron", {
		canCollide = false,
	})
	p(parent, name .. "Housing", Vector3.new(1.1, 0.42, 1.1), base * CFrame.new(x, lift + height + 0.38, z + 0.95), "Iron", {
		canCollide = false,
	})
	local glass = p(parent, name .. "Glass", Vector3.new(0.85, 0.9, 0.85), base * CFrame.new(x, lift + height + 0.95, z + 0.95), "Glass", {
		transparency = 0.25,
		canCollide = false,
	})
	glass.CanQuery = false
	local lens = p(parent, name .. "Lens", Vector3.new(0.6, 0.65, 0.6), base * CFrame.new(x, lift + height + 0.98, z + 0.95), opts.material or "NeonAmber", {
		canCollide = false,
	})
	lens.CanQuery = false
	tint(lens, opts.lensColor)
	p(parent, name .. "Top", Vector3.new(1.3, 0.18, 1.3), base * CFrame.new(x, lift + height + 1.45, z + 0.95), "Iron", {
		canCollide = false,
	})
	BuildKit.light(lens, lightColor, opts.brightness or 1.2, opts.range or 20, false)
	return lens
end

-- A banner on a pole: pole, crossbar, cloth, trim and a finial.
function DetailKit.banner(parent, name, base, x, z, y, width, opts)
	opts = opts or {}
	local lift = y or 0
	local height = opts.height or 7
	BuildKit.cylinder(parent, name .. "Pole", Vector3.new(height, 0.3, 0.3), base * CFrame.new(x, lift + height * 0.5, z) * CFrame.Angles(0, 0, math.rad(90)), "Timber", {})
	p(parent, name .. "Cross", Vector3.new(width, 0.22, 0.22), base * CFrame.new(x + width * 0.5 - 0.1, lift + height - 0.2, z), "Timber", {
		canCollide = false,
	})
	local cloth = p(parent, name .. "Cloth", Vector3.new(width * 0.86, height * 0.46, 0.14), base * CFrame.new(x + width * 0.46, lift + height * 0.7, z), "Cloth", {
		canCollide = false,
		castShadow = false,
	})
	tint(cloth, opts.color or WorldPalette.Amber)
	p(parent, name .. "Trim", Vector3.new(width * 0.9, 0.2, 0.2), base * CFrame.new(x + width * 0.46, lift + height * 0.46, z), "NeonAmber", {
		canCollide = false,
		castShadow = false,
	})
	local ball = BuildKit.ball(parent, name .. "Finial", Vector3.new(0.5, 0.5, 0.5), base * CFrame.new(x, lift + height + 0.2, z), "Copper", {
		canCollide = false,
	})
	tint(ball, opts.finialColor)
	return cloth
end

-- A rope coil on the ground.
function DetailKit.rope(parent, cframe, scale, opts)
	opts = opts or {}
	scale = scale or 1.6
	for index = 1, 3 do
		local ring = BuildKit.cylinder(parent, "RopeCoil", Vector3.new(0.2, scale * 2 - index * 0.28, scale * 2 - index * 0.28), cframe * CFrame.new(0, 0.1 + index * 0.16, 0) * CFrame.Angles(0, 0, math.rad(90)), "Fabric", {
			canCollide = false,
			castShadow = false,
		})
		ring.Color = opts.color or Color3.fromRGB(188, 168, 128)
		ring.CanQuery = false
	end
end

-- Loose stone rubble, all seated on the ground.
function DetailKit.rubble(parent, name, base, x, z, seed, opts)
	opts = opts or {}
	local random = makeRandom(seed or 11)
	local count = opts.count or 5
	local key = opts.key or "Rock"
	for index = 1, count do
		local size = 0.7 + random() * (opts.spread or 1.2)
		local offsetX = (random() - 0.5) * (opts.radius or 5)
		local offsetZ = (random() - 0.5) * (opts.radius or 5)
		local part = BuildKit.ball(parent, name, Vector3.new(size * 1.4, size, size * 1.2), base * CFrame.new(x + offsetX, size * 0.36, z + offsetZ) * CFrame.Angles(random(), random(), random()), key, {
			canCollide = false,
		})
		tint(part, opts.color)
		part.CanQuery = false
	end
end

-- A soft contact shadow under a structure. Dark and translucent, never lit.
function DetailKit.shadow(parent, name, cframe, size)
	local part = p(parent, name or "ContactShadow", Vector3.new(size.X, 0.06, size.Z), cframe * CFrame.new(0, 0.05, 0), "Slate", {
		canCollide = false,
		canQuery = false,
		castShadow = false,
	})
	part.Color = Color3.fromRGB(24, 22, 24)
	part.Transparency = 0.55
	return part
end

-- A timber beam with iron straps.
function DetailKit.beam(parent, name, cframe, size, opts)
	opts = opts or {}
	local body = p(parent, name, size, cframe, opts.key or "Timber", {})
	tint(body, opts.color)
	local straps = opts.straps or 2
	for index = 1, straps do
		local t = index / (straps + 1)
		local strap = p(parent, name .. "Strap", Vector3.new(size.X * 0.12, size.Y + 0.16, size.Z + 0.16), cframe * CFrame.new((t - 0.5) * size.X * 0.8, 0, 0), "Iron", {
			canCollide = false,
			castShadow = false,
		})
		strap.CanQuery = false
	end
	return body
end

-- A stack of crates: one on the ground, one on top, one beside.
function DetailKit.crateStack(parent, base, x, z, scale, seed, opts)
	local random = makeRandom(seed or 3)
	DetailKit.crate(parent, base * CFrame.new(x, 0, z) * CFrame.Angles(0, random() * 0.7, 0), scale, opts)
	DetailKit.crate(parent, base * CFrame.new(x + scale * 1.06, 0, z + 0.2) * CFrame.Angles(0, random() * 0.7, 0), scale * 0.92, opts)
	local top = DetailKit.crate(parent, base * CFrame.new(x + scale * 0.3, scale, z + 0.1) * CFrame.Angles(0, random() * 0.7, 0), scale * 0.78, opts)
	return top
end

-- A short run of rail fence between two points on the ground.
function DetailKit.fence(parent, base, fromX, fromZ, toX, toZ, opts)
	opts = opts or {}
	local dx, dz = toX - fromX, toZ - fromZ
	local length = math.sqrt(dx * dx + dz * dz)
	local yaw = math.atan2(dx, dz)
	local posts = opts.posts or math.max(2, math.floor(length / 6) + 1)
	for index = 0, posts - 1 do
		local t = index / (posts - 1)
		p(parent, "FencePost", Vector3.new(0.5, 3.2, 0.5), base * CFrame.new(fromX + dx * t, 1.6, fromZ + dz * t), "Timber", {})
		p(parent, "FencePostCap", Vector3.new(0.8, 0.22, 0.8), base * CFrame.new(fromX + dx * t, 3.3, fromZ + dz * t), "Iron", {
			canCollide = false,
		})
	end
	local mid = base * CFrame.new(fromX + dx * 0.5, 0, fromZ + dz * 0.5) * CFrame.Angles(0, yaw, 0)
	for _, y in ipairs({ 1.1, 2.4 }) do
		local rail = p(parent, "FenceRail", Vector3.new(0.24, 0.26, length), mid * CFrame.new(0, y, 0), "WoodPlanks", {
			canCollide = false,
		})
		tint(rail, opts.color)
	end
end

return DetailKit
