--!nocheck
-- Effects: feedback and motion only. One shared tick (Motion) moves every
-- effect, and every prop is built once into a fixed pool at boot, so the tick
-- never creates an instance. Nothing here changes a rule, a price, an odd or a
-- saved value.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Juice = require(ReplicatedStorage.Shared.Juice)
local EffectPool = require(ReplicatedStorage.Shared.EffectPool)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)
local Regions = require(ReplicatedStorage.Config.Regions)
local Rarities = require(ReplicatedStorage.DataDefinitions.Rarities)

local Motion = require(script.Parent.Motion)

local Effects = {}

local appRef = nil
local player = Players.LocalPlayer
local started = false
local folder = nil
local pools = {}
local now = 0
local reducedMotion = false

-- One dig ring at a time, one loot sequence at a time.
local ringItem = nil
local shake = nil
local loot = nil

-- Machines on the plots, found by the MachineMotion attribute the station kit
-- writes. The list only changes when a plot is rebuilt.
local machines = {}
local machineBound = {}
local lastMachineCue = 0

-- Region arrival card.
local fade = nil
local card = nil
local cardName = nil
local cardSub = nil
local cardToken = 0
local lastRegion = nil

-- Rarity badge that sits over the loot moment.
local starPart = nil
local starBillboard = nil
local starLabel = nil
local starSub = nil

local function makePart(name, size, color, material, parent)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.Color = color
	instance.Material = material
	instance.Anchored = true
	instance.CanCollide = false
	instance.CanQuery = false
	instance.CanTouch = false
	instance.CastShadow = false
	instance.Transparency = 1
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = parent or folder
	return instance
end

-- ===== Pools ===============================================================

local function dustFactory(index)
	local puff = makePart("DustPuff", Vector3.new(1.6, 1.2, 1.6), Theme.Color.Base, Enum.Material.Ground)
	puff.Shape = Enum.PartType.Ball
	return {
		part = puff,
		start = 0,
		from = Vector3.new(0, 0, 0),
		size = 1.6,
	}
end

local function sparkFactory(index)
	local spark = makePart("SparkShard", Vector3.new(0.4, 0.4, 0.4), Theme.Color.Amber, Enum.Material.Neon)
	return {
		part = spark,
		start = 0,
		from = Vector3.new(0, 0, 0),
		velocity = Vector3.new(0, 0, 0),
	}
end

local function machineFactory(index)
	local puff = makePart("MachineDust", Vector3.new(1.2, 0.9, 1.2), Theme.Color.Base, Enum.Material.Ground)
	puff.Shape = Enum.PartType.Ball
	return {
		part = puff,
		start = 0,
		from = Vector3.new(0, 0, 0),
		size = 1.2,
	}
end

local function ringFactory(index)
	local model = Instance.new("Model")
	model.Name = "DigRing"
	model.Parent = folder
	local item = {
		model = model,
		segments = {},
		lit = 0,
		total = Juice.ring.segments,
	}
	for segment = 1, Juice.ring.segments do
		local piece = makePart("RingSegment", Vector3.new(1.5, 0.2, 0.42), Theme.Color.Amber, Enum.Material.Neon, model)
		item.segments[segment] = piece
	end
	return item
end

local function relicFactory(index)
	local model = Instance.new("Model")
	model.Name = "RelicShow"
	model.Parent = folder
	local core = makePart("Core", Vector3.new(1.4, 1.4, 1.4), Theme.Color.Amber, Enum.Material.Neon, model)
	core.Shape = Enum.PartType.Ball
	local band = makePart("Band", Vector3.new(2.4, 0.22, 2.4), Theme.Color.Amber, Enum.Material.Metal, model)
	band.Shape = Enum.PartType.Cylinder
	band.CFrame = CFrame.Angles(0, 0, math.rad(90))
	local light = Instance.new("PointLight")
	light.Name = "RelicLight"
	light.Brightness = 1.4
	light.Range = 16
	light.Color = Theme.Color.Amber
	light.Enabled = false
	light.Parent = core
	return {
		model = model,
		core = core,
		band = band,
		light = light,
		angle = 0,
	}
end

local function buildPools()
	pools.dust = EffectPool.new("dust", Juice.limits.dust, dustFactory)
	pools.sparks = EffectPool.new("sparks", Juice.limits.sparks, sparkFactory)
	pools.machine = EffectPool.new("machine", Juice.limits.machine, machineFactory)
	pools.ring = EffectPool.new("ring", Juice.limits.ring, ringFactory)
	pools.relic = EffectPool.new("relic", Juice.limits.relic, relicFactory)
end

local function releaseAll()
	for _, pool in pairs(pools) do
		for _, item in ipairs(pool.items) do
			if item.active then
				pool:release(item)
			end
		end
	end
end

-- ===== Small world effects =================================================

local function puff(position, size)
	local item = pools.dust:acquire()
	if not item then
		return
	end
	local part = item.part
	item.start = now
	item.from = position
	item.size = size or 1.8
	part.Size = Vector3.new(item.size, item.size * 0.7, item.size)
	part.CFrame = CFrame.new(position.X, position.Y, position.Z)
	part.Transparency = 0.25
end

local function machinePuff(position)
	local item = pools.machine:acquire()
	if not item then
		return
	end
	local part = item.part
	item.start = now
	item.from = position
	item.size = 1.4
	part.Size = Vector3.new(item.size, item.size * 0.6, item.size)
	part.CFrame = CFrame.new(position.X, position.Y + 0.4, position.Z)
	part.Transparency = 0.2
end

local function burst(position, color, count)
	local shards = math.clamp(count or 18, 6, Juice.limits.sparks)
	for index = 1, shards do
		local item = pools.sparks:acquire()
		if item then
			local angle = (index / shards) * math.pi * 2 + math.random() * 0.6
			local speed = 6 + math.random() * 8
			item.start = now
			item.from = position
			item.velocity = Vector3.new(math.cos(angle) * speed, 8 + math.random() * 6, math.sin(angle) * speed)
			item.part.Color = color
			item.part.Size = Vector3.new(0.42, 0.42, 0.42)
			item.part.CFrame = CFrame.new(position.X, position.Y + 0.6, position.Z)
			item.part.Transparency = 0.05
		end
	end
end

local function sitePosition(site)
	local x = tonumber(site and site.x) or 0
	local z = tonumber(site and site.z) or 0
	local y = 0.4
	local id = site and site.id
	if id then
		local sitesFolder = Workspace:FindFirstChild("DiscoverySites")
		local model = sitesFolder and sitesFolder:FindFirstChild(id)
		local base = model and model:FindFirstChild("Base")
		if base then
			local ok, position = pcall(function()
				return base.Position
			end)
			if ok and position then
				y = position.Y + 0.6
			end
		end
	end
	return Vector3.new(x, y, z)
end

local function playerTarget()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		return root.Position + Vector3.new(0, 2, 0)
	end
	return nil
end

-- ===== Dig ring and mound shake ============================================

local function showRing(site)
	if not started then
		return
	end
	local item = pools.ring:acquire()
	if not item then
		return
	end
	if ringItem and ringItem ~= item then
		pools.ring:release(ringItem)
	end
	ringItem = item
	local origin = sitePosition(site)
	item.model.Parent = folder
	local radius = Juice.ring.radius
	for index, segment in ipairs(item.segments) do
		local angle = (index / #item.segments) * math.pi * 2
		segment.CFrame = CFrame.new(origin.X + math.cos(angle) * radius, origin.Y + Juice.ring.height, origin.Z + math.sin(angle) * radius)
			* CFrame.Angles(0, -angle, 0)
		segment.Transparency = 0.85
	end
	item.lit = 0
	item.total = #item.segments
	item.start = now
end

local function setRingProgress(round, rounds)
	if not ringItem then
		return
	end
	local total = math.max(1, tonumber(rounds) or ringItem.total)
	local done = math.clamp(tonumber(round) or 0, 0, total)
	ringItem.lit = math.floor(#ringItem.segments * (done / total) + 0.5)
	ringItem.total = total
end

local function hideRing()
	if not ringItem then
		return
	end
	for _, segment in ipairs(ringItem.segments) do
		segment.Transparency = 1
	end
	pools.ring:release(ringItem)
	ringItem = nil
end

-- Declared before shakeSite uses it: the restore runs below.
local releaseShake = nil

local function shakeSite(site)
	if reducedMotion or not site or not site.id then
		return
	end
	-- Put any running shake back before a new one starts, so the parts never
	-- drift away from their built position.
	releaseShake()
	local sitesFolder = Workspace:FindFirstChild("DiscoverySites")
	local model = sitesFolder and sitesFolder:FindFirstChild(site.id)
	if not model then
		return
	end
	local cache = {}
	local count = 0
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") and child.Anchored and count < 6 then
			count = count + 1
			cache[count] = { part = child, base = child.CFrame }
		end
	end
	if count == 0 then
		return
	end
	shake = { parts = cache, start = now, duration = Juice.durations.shake }
end

releaseShake = function()
	if not shake then
		return
	end
	for _, entry in ipairs(shake.parts) do
		if entry.part and entry.part.Parent then
			entry.part.CFrame = entry.base
		end
	end
	shake = nil
end

-- ===== Machines ============================================================

local function bindMachine(instance)
	if machineBound[instance] or #machines >= Juice.machineBind then
		return
	end
	local kind = instance:GetAttribute("MachineMotion")
	if type(kind) ~= "string" or not Juice.machine[kind] then
		return
	end
	local ok, quality = pcall(function()
		return {
			position = instance.Position,
			cframe = instance.CFrame,
			color = instance.Color,
			transparency = instance.Transparency,
		}
	end)
	if not ok or not quality.position then
		return
	end
	local def = Juice.machine[kind]
	machineBound[instance] = true
	table.insert(machines, {
		part = instance,
		motion = kind,
		base = quality.cframe,
		position = quality.position,
		color = quality.color,
		transparency = quality.transparency,
		angle = 0,
		cycle = def.cycle,
		speed = def.speed,
		nextCycle = now + def.cycle * (0.4 + math.random() * 0.6),
	})
end

local function scanMachines()
	local templates = Workspace:FindFirstChild("OutpostTemplates")
	if not templates then
		return
	end
	for _, descendant in ipairs(templates:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant:GetAttribute("MachineMotion") then
			bindMachine(descendant)
		end
	end
end

-- ===== Loot moment =========================================================

local function hideStars()
	if starBillboard then
		starBillboard.Enabled = false
	end
	if starPart then
		starPart.Transparency = 1
	end
end

local function showStars(position, rarityId, color)
	if not starBillboard then
		return
	end
	local def = Rarities.get(rarityId)
	local stars = Juice.starsFor(rarityId)
	starLabel.Text = string.rep("★", stars)
	starLabel.TextColor3 = color
	starSub.Text = string.upper((def and def.name) or tostring(rarityId or "relic"))
	starSub.TextColor3 = color
	starPart.CFrame = CFrame.new(position.X, position.Y + 4.6, position.Z)
	starPart.Transparency = 1
	starBillboard.Enabled = true
end

local function endLoot(fireCallback)
	if not loot then
		return
	end
	local item = loot.item
	local callback = loot.onDone
	loot = nil
	if item then
		item.model:PivotTo(CFrame.new(0, -60, 0))
		item.light.Enabled = false
		pools.relic:release(item)
	end
	hideStars()
	if fireCallback and callback then
		task.defer(callback)
	end
end

local function updateLoot(dt, elapsed)
	if not loot then
		return
	end
	local item = loot.item
	local age = elapsed - loot.start
	local rise = Juice.loot.rise
	local flyStart = Juice.loot.rise + Juice.loot.hold
	local total = Juice.lootSeconds()
	local origin = loot.origin

	if not loot.stars and age >= rise then
		-- The rarity moment: stars, a burst in the rarity colour, a short cue.
		loot.stars = true
		burst(origin + Vector3.new(0, 2.2, 0), loot.color, 10 + Juice.starsFor(loot.rarity) * 3)
		showStars(origin, loot.rarity, loot.color)
		if appRef and appRef.sound then
			appRef.sound(Juice.cueForRarity(loot.rarity))
		end
	end

	if age < rise then
		local t = age / rise
		local y = origin.Y + 0.3 + t * 3.0
		item.angle = item.angle + dt * 7
		item.model:PivotTo(CFrame.new(origin.X, y, origin.Z) * CFrame.Angles(math.rad(16), item.angle, 0))
	elseif age < flyStart then
		item.angle = item.angle + dt * 9
		item.model:PivotTo(CFrame.new(origin.X, origin.Y + 3.3, origin.Z) * CFrame.Angles(math.rad(16), item.angle, 0))
	else
		local target = playerTarget() or (origin + Vector3.new(0, 6, 0))
		local t = math.clamp((age - flyStart) / math.max(0.01, total - flyStart), 0, 1)
		local eased = t * t
		local from = Vector3.new(origin.X, origin.Y + 3.3, origin.Z)
		local position = from:Lerp(target, eased)
		item.angle = item.angle + dt * 12
		item.model:PivotTo(CFrame.new(position) * CFrame.Angles(math.rad(16), item.angle, 0))
	end
	if age >= total then
		endLoot(false)
	end
end

local function startLoot(site, rarityId, onDone)
	if not started then
		if onDone then
			task.defer(onDone)
		end
		return
	end
	endLoot(false)
	local item = pools.relic:acquire()
	if not item then
		if onDone then
			task.defer(onDone)
		end
		return
	end
	local def = Rarities.get(rarityId)
	local color = (def and def.color) or Theme.Color.Amber
	local origin = sitePosition(site)
	item.core.Color = color
	item.band.Color = color
	item.light.Color = color
	item.light.Enabled = true
	item.angle = 0
	item.model:PivotTo(CFrame.new(origin.X, origin.Y + 0.3, origin.Z))
	loot = {
		item = item,
		origin = origin,
		start = now,
		onDone = onDone,
		rarity = rarityId,
		color = color,
		stars = false,
	}
	-- The site finishes: a sparkle burst where the relic was buried.
	burst(origin + Vector3.new(0, 1.2, 0), color, 10 + Juice.starsFor(rarityId) * 3)
end

-- ===== Region arrival ======================================================

local function playRegionCard(regionId)
	local def = Regions.get(regionId)
	if not def then
		return
	end
	local name = string.upper(def.name)
	if reducedMotion then
		cardName.Text = name
		cardSub.Text = "REGION"
		card.Visible = true
		fade.BackgroundTransparency = 0.45
		task.delay(Juice.region.hold, function()
			card.Visible = false
			fade.BackgroundTransparency = 1
		end)
		return
	end
	cardToken = cardToken + 1
	local token = cardToken
	cardName.Text = name
	cardSub.Text = "REGION"
	card.Visible = true
	card.BackgroundTransparency = 0.08
	cardName.TextTransparency = 0
	cardSub.TextTransparency = 0.1
	fade.BackgroundTransparency = 1
	TweenService:Create(fade, TweenInfo.new(Juice.region.fadeIn), { BackgroundTransparency = 0.25 }):Play()
	task.delay(Juice.region.fadeIn + Juice.region.hold, function()
		if cardToken ~= token then
			return
		end
		TweenService:Create(fade, TweenInfo.new(Juice.region.fadeOut), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(card, TweenInfo.new(Juice.region.fadeOut), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(cardName, TweenInfo.new(Juice.region.fadeOut), { TextTransparency = 1 }):Play()
		TweenService:Create(cardSub, TweenInfo.new(Juice.region.fadeOut), { TextTransparency = 1 }):Play()
		task.delay(Juice.region.fadeOut, function()
			if cardToken == token then
				card.Visible = false
			end
		end)
	end)
end

-- ===== The one tick ========================================================

local function updateDust(dt, elapsed)
	for _, item in ipairs(pools.dust.items) do
		if item.active then
			local age = elapsed - item.start
			local life = Juice.durations.dust
			if age >= life then
				item.part.Transparency = 1
				pools.dust:release(item)
			else
				local t = age / life
				local size = item.size * (1 + t * 1.5)
				item.part.Size = Vector3.new(size, size * 0.7, size)
				item.part.Transparency = 0.25 + t * 0.7
				item.part.CFrame = CFrame.new(item.from.X, item.from.Y + t * 0.9, item.from.Z)
			end
		end
	end
end

local function updateMachineDust(dt, elapsed)
	for _, item in ipairs(pools.machine.items) do
		if item.active then
			local age = elapsed - item.start
			local life = Juice.durations.machinePuff
			if age >= life then
				item.part.Transparency = 1
				pools.machine:release(item)
			else
				local t = age / life
				local size = item.size * (1 + t)
				item.part.Size = Vector3.new(size, size * 0.55, size)
				item.part.Transparency = 0.2 + t * 0.75
				item.part.CFrame = CFrame.new(item.from.X, item.from.Y + 0.4 + t * 0.7, item.from.Z)
			end
		end
	end
end

local function updateSparks(dt, elapsed)
	for _, item in ipairs(pools.sparks.items) do
		if item.active then
			local age = elapsed - item.start
			local life = Juice.durations.spark
			if age >= life then
				item.part.Transparency = 1
				pools.sparks:release(item)
			else
				local t = age / life
				local gravity = -16 * age * age * 0.5
				local position = item.from + item.velocity * age + Vector3.new(0, gravity, 0)
				item.part.CFrame = CFrame.new(position)
				item.part.Transparency = 0.05 + t * 0.9
			end
		end
	end
end

local function updateRing(dt, elapsed)
	if not ringItem then
		return
	end
	for index, segment in ipairs(ringItem.segments) do
		local lit = index <= ringItem.lit
		segment.Transparency = lit and 0.05 or 0.82
		segment.Color = lit and Theme.Color.Amber or Theme.Color.Teal
	end
end

local function updateShake(dt, elapsed)
	if not shake then
		return
	end
	local age = elapsed - shake.start
	if age >= shake.duration then
		releaseShake()
		return
	end
	local t = age / shake.duration
	local strength = (1 - t) * 0.18
	local offset = math.sin(age * 46) * strength
	for _, entry in ipairs(shake.parts) do
		if entry.part and entry.part.Parent then
			entry.part.CFrame = entry.base * CFrame.new(offset, 0, offset * 0.6)
		end
	end
end

local function updateMachines(dt, elapsed)
	local camera = Workspace.CurrentCamera
	for index = #machines, 1, -1 do
		local machine = machines[index]
		local part = machine.part
		if not part or not part.Parent then
			-- A rebuilt plot leaves old parts behind: drop them from the list.
			if part then
				machineBound[part] = nil
			end
			table.remove(machines, index)
		else
			local motion = machine.motion
			if motion == "gear" or motion == "wheel" then
				machine.angle = (machine.angle + dt * machine.speed) % (math.pi * 2)
				part.CFrame = machine.base * CFrame.Angles(machine.angle, 0, 0)
			elseif motion == "hammer" then
				local phase = (elapsed / machine.cycle) % 1
				local lift = math.max(0, math.sin(phase * math.pi * 2)) * 0.3
				part.CFrame = machine.base * CFrame.new(0, lift, 0)
			elseif motion == "pulse" then
				local phase = (elapsed / machine.cycle) % 1
				local glow = 0.5 + 0.5 * math.sin(phase * math.pi * 2)
				part.Color = machine.color:Lerp(Color3.new(1, 0.93, 0.8), glow * 0.5)
			end
			if elapsed >= machine.nextCycle then
				machine.nextCycle = elapsed + machine.cycle
				local position = machine.position
				if camera and position then
					local eye = camera.CFrame.Position
					local dx, dz = position.X - eye.X, position.Z - eye.Z
					if dx * dx + dz * dz < Juice.machineCueRange * Juice.machineCueRange then
						machinePuff(position)
						if appRef and appRef.sound and elapsed - lastMachineCue > Juice.machineCueSeconds then
							lastMachineCue = elapsed
							appRef.sound(Juice.cues.machine)
						end
					end
				end
			end
		end
	end
end

local function update(dt, elapsed)
	now = elapsed
	updateDust(dt, elapsed)
	updateMachineDust(dt, elapsed)
	updateSparks(dt, elapsed)
	updateRing(dt, elapsed)
	updateShake(dt, elapsed)
	updateMachines(dt, elapsed)
	updateLoot(dt, elapsed)
end

-- ===== Public API ==========================================================

function Effects.digBegin(site)
	if not started then
		return
	end
	hideStars()
	showRing(site)
end

function Effects.digHit(site, round, rounds)
	if not started then
		return
	end
	setRingProgress(round, rounds)
	if reducedMotion then
		return
	end
	local position = sitePosition(site)
	puff(position + Vector3.new(0, 0.2, 0), 1.8)
	shakeSite(site)
end

function Effects.digEnd(site)
	hideRing()
	releaseShake()
end

function Effects.loot(site, rarityId, onDone)
	startLoot(site, rarityId, onDone)
end

function Effects.skipLoot()
	if loot then
		endLoot(true)
	end
end

function Effects.machineCount()
	return #machines
end

function Effects.status()
	local status = { tick = Motion.status().steps, machines = #machines }
	for name, pool in pairs(pools) do
		status[name] = pool.created
	end
	return status
end

function Effects.init(app)
	if started then
		return
	end
	started = true
	appRef = app

	folder = Instance.new("Folder")
	folder.Name = "RelicRushEffects"
	folder.Parent = Workspace

	buildPools()

	-- Rarity badge, built once and reused for every find.
	starPart = makePart("RarityBadge", Vector3.new(1, 1, 1), Theme.Color.Amber, Enum.Material.SmoothPlastic)
	starBillboard = Instance.new("BillboardGui")
	starBillboard.Name = "RarityBadge"
	starBillboard.Size = UDim2.fromOffset(240, 58)
	starBillboard.MaxDistance = 80
	starBillboard.LightInfluence = 0
	starBillboard.Enabled = false
	starBillboard.Parent = starPart
	starLabel = UIBuild.text({
		Parent = starBillboard,
		Text = "★",
		Font = Theme.Font.Display,
		TextSize = 22,
		TextColor3 = Theme.Color.Amber,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 30),
	})
	starSub = UIBuild.text({
		Parent = starBillboard,
		Text = "",
		Font = Theme.Font.Body,
		TextSize = 10,
		TextColor3 = Theme.Color.Amber,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, 16),
	})

	-- Region card and fade.
	local gui = app.ensureGui("JuiceUI", 30, "Effects")
	gui.Enabled = true
	local root = UIBuild.new("Frame", {
		Parent = gui,
		Name = "Root",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	})
	fade = UIBuild.new("Frame", {
		Parent = root,
		Name = "Fade",
		BackgroundColor3 = Theme.Color.Void,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	})
	card = UIBuild.new("Frame", {
		Parent = root,
		Name = "RegionCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.new(0, 300, 0, 74),
		BackgroundColor3 = Theme.Color.Base,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
	})
	UIBuild.corner(card, Theme.Radius.Card)
	UIBuild.stroke(card, Theme.Color.Amber, 1)
	cardName = UIBuild.text({
		Parent = card,
		Text = "",
		Font = Theme.Font.Display,
		TextSize = 24,
		TextColor3 = Theme.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, 0, 0, 32),
	})
	cardSub = UIBuild.text({
		Parent = card,
		Text = "REGION",
		TextSize = 10,
		TextColor3 = Theme.Color.TextMuted,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 42),
		Size = UDim2.new(1, 0, 0, 16),
	})

	scanMachines()
	local templates = Workspace:FindFirstChild("OutpostTemplates")
	if templates then
		templates.DescendantAdded:Connect(function(descendant)
			task.defer(function()
				if descendant:IsA("BasePart") and descendant.Parent then
					bindMachine(descendant)
				end
			end)
		end)
	end

	Motion.every("effects", update)
	Motion.start()

	app.onState(function(state)
		reducedMotion = state and state.settings and state.settings.reducedMotion == true
		local regionId = state and state.region
		if regionId and regionId ~= lastRegion then
			local first = lastRegion == nil
			lastRegion = regionId
			if not first and appRef.sound then
				appRef.sound(Juice.cues.travel)
			end
			if not first then
				playRegionCard(regionId)
			end
		end
	end)

	local status = Effects.status()
	print(string.format(
		"[RelicRush Effects] boot: pools dust %d, sparks %d, machine %d, ring %d, relic %d, coin %d, tick 1",
		status.dust or 0,
		status.sparks or 0,
		status.machine or 0,
		status.ring or 0,
		status.relic or 0,
		Juice.limits.coin
	))
end

function Effects.release()
	releaseAll()
	hideRing()
	releaseShake()
	hideStars()
end

return Effects
