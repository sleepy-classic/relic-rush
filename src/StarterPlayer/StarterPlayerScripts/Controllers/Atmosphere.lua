--!nocheck
-- Atmosphere: the per-region mood. The outpost keeps the values the place was
-- built with; each region overrides fog, atmosphere and light for its own
-- look. Nothing is saved and no remote is used. Every set and tween is
-- guarded, and a failure warns once per property instead of every state push.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Config.Regions)

local Atmosphere = {}

local DURATION = 1.2
local HOME = "meadowlands"

local base = nil
local atmosphere = nil
local correction = nil
local applied = nil
local warned = {}

local function report(key, err)
	if warned[key] then
		return
	end
	warned[key] = true
	warn(string.format("[RelicRush] Atmosphere could not set %s: %s", key, tostring(err)))
end

local function ensure(class, name)
	local found = Lighting:FindFirstChild(name)
	if found and found:IsA(class) then
		return found
	end
	local ok, created = pcall(function()
		local instance = Instance.new(class)
		instance.Name = name
		instance.Parent = Lighting
		return instance
	end)
	if not ok then
		report(name, created)
		return found
	end
	return created
end

local function read(instance, property, fallback)
	if not instance then
		return fallback
	end
	local ok, value = pcall(function()
		return instance[property]
	end)
	if ok and value ~= nil then
		return value
	end
	return fallback
end

-- Snapshot of the place as it was built, so the outpost mood returns exactly.
local function capture()
	local snapshot = {
		FogStart = read(Lighting, "FogStart", 0),
		FogEnd = read(Lighting, "FogEnd", 100000),
		FogColor = read(Lighting, "FogColor", Color3.fromRGB(192, 200, 208)),
		Ambient = read(Lighting, "Ambient", Color3.fromRGB(51, 56, 61)),
		OutdoorAmbient = read(Lighting, "OutdoorAmbient", Color3.fromRGB(117, 128, 138)),
		Brightness = read(Lighting, "Brightness", 2),
		ClockTime = read(Lighting, "ClockTime", 15),
		ExposureCompensation = read(Lighting, "ExposureCompensation", 0.2),
		Density = read(atmosphere, "Density", 0.3),
		Haze = read(atmosphere, "Haze", 1.5),
		AtmosphereColor = read(atmosphere, "Color", Color3.fromRGB(224, 217, 201)),
		Decay = read(atmosphere, "Decay", Color3.fromRGB(107, 102, 92)),
		Glare = read(atmosphere, "Glare", 0.1),
		TintColor = read(correction, "TintColor", Color3.fromRGB(255, 252, 242)),
		Contrast = read(correction, "Contrast", 0.05),
		Saturation = read(correction, "Saturation", 0.05),
	}
	return snapshot
end

local function tween(instance, goal)
	if not instance then
		return
	end
	local ok, err = pcall(function()
		local info = TweenInfo.new(DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(instance, info, goal):Play()
	end)
	if not ok then
		report("tween", err)
	end
end

local function clamp01(value)
	return math.clamp(value or 0, 0, 1)
end

local function safeColor(value, fallback)
	if typeof(value) == "Color3" then
		return value
	end
	return fallback
end

-- Region mood, or the captured outpost mood when the region has none.
local function moodFor(regionId)
	local def = Regions.get(regionId)
	local mood = def and def.mood
	local sky = def and def.sky
	if regionId == HOME or not mood then
		return {
			fogStart = base.FogStart,
			fogEnd = base.FogEnd,
			fogColor = base.FogColor,
			density = base.Density,
			haze = base.Haze,
			color = base.AtmosphereColor,
			decay = base.Decay,
			glare = base.Glare,
			tint = base.TintColor,
			ambient = base.Ambient,
			outdoorAmbient = base.OutdoorAmbient,
			brightness = base.Brightness,
			clockTime = base.ClockTime,
			exposure = base.ExposureCompensation,
			contrast = base.Contrast,
			saturation = base.Saturation,
		}
	end
	return {
		fogStart = mood.fogStart,
		fogEnd = mood.fogEnd,
		fogColor = mood.fogColor,
		density = mood.density,
		haze = mood.haze,
		color = mood.color,
		decay = mood.decay,
		glare = mood.glare,
		tint = mood.tint,
		ambient = sky and sky.ambient,
		outdoorAmbient = sky and sky.outdoorAmbient,
		brightness = sky and sky.brightness,
		clockTime = sky and sky.clockTime,
		exposure = sky and sky.exposure,
		contrast = nil,
		saturation = nil,
	}
end

local function apply(regionId)
	local mood = moodFor(regionId)
	local fogColor = safeColor(mood.fogColor, base.FogColor)
	local fogStart = math.max(0, mood.fogStart or base.FogStart)
	local fogEnd = math.max(fogStart + 10, mood.fogEnd or base.FogEnd)

	tween(Lighting, {
		FogStart = fogStart,
		FogEnd = fogEnd,
		FogColor = fogColor,
	})
	if mood.ambient then
		tween(Lighting, {
			Ambient = safeColor(mood.ambient, base.Ambient),
			OutdoorAmbient = safeColor(mood.outdoorAmbient, base.OutdoorAmbient),
			Brightness = mood.brightness or base.Brightness,
			ClockTime = mood.clockTime or base.ClockTime,
			ExposureCompensation = mood.exposure or base.ExposureCompensation,
		})
	end
	tween(atmosphere, {
		Density = clamp01(mood.density or base.Density),
		Haze = math.clamp(mood.haze or base.Haze, 0, 10),
		Color = safeColor(mood.color, base.AtmosphereColor),
		Decay = safeColor(mood.decay, base.Decay),
		Glare = clamp01(mood.glare or base.Glare),
	})
	if correction then
		local tint = safeColor(mood.tint, base.TintColor)
		local goal = {
			TintColor = Color3.new(clamp01(tint.R), clamp01(tint.G), clamp01(tint.B)),
		}
		if mood.contrast then
			goal.Contrast = math.clamp(mood.contrast, -1, 1)
		end
		if mood.saturation then
			goal.Saturation = math.clamp(mood.saturation, -1, 1)
		end
		tween(correction, goal)
	end
end

function Atmosphere.init(app)
	atmosphere = ensure("Atmosphere", "Atmosphere")
	correction = ensure("ColorCorrectionEffect", "ColorCorrection")
	base = capture()
	applied = nil
	app.onState(function(state)
		local regionId = state and state.region or HOME
		if regionId == applied then
			return
		end
		applied = regionId
		local ok, err = pcall(apply, regionId)
		if not ok then
			report("apply", err)
		end
	end)
end

return Atmosphere
