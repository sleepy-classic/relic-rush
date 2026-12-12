--!nocheck
-- Settings: one allowlist and one normalizer for every saved option. The
-- server action and the client both use this, so an unknown key can never be
-- written to a profile.
local Settings = {}

Settings.defaults = {
	simplifiedExtraction = false,
	reducedMotion = false,
	muted = false,
	textScale = "default",
}

Settings.allowed = {
	simplifiedExtraction = "boolean",
	reducedMotion = "boolean",
	muted = "boolean",
	textScale = "text",
}

Settings.textScales = {
	small = 0.88,
	default = 1,
	large = 1.16,
}

Settings.textOrder = { "small", "default", "large" }

function Settings.validate(key, value)
	if type(key) ~= "string" then
		return false, "bad_key"
	end
	local kind = Settings.allowed[key]
	if not kind then
		return false, "bad_key"
	end
	if kind == "boolean" then
		if type(value) ~= "boolean" then
			return false, "bad_value"
		end
	elseif kind == "text" then
		if type(value) ~= "string" or not Settings.textScales[value] then
			return false, "bad_value"
		end
	end
	return true
end

-- Fills missing keys and replaces invalid ones with the defaults. Never drops
-- a key that is not in the allowlist: old profiles may still hold one.
function Settings.normalize(settings)
	if type(settings) ~= "table" then
		settings = {}
	end
	for key, value in pairs(Settings.defaults) do
		if settings[key] == nil then
			settings[key] = value
		end
	end
	for key, kind in pairs(Settings.allowed) do
		local ok = Settings.validate(key, settings[key])
		if not ok then
			settings[key] = Settings.defaults[key]
		end
	end
	if type(settings.highContrast) ~= "boolean" then
		settings.highContrast = false
	end
	return settings
end

function Settings.set(settings, key, value)
	local ok, reason = Settings.validate(key, value)
	if not ok then
		return false, reason
	end
	settings[key] = value
	return true
end

function Settings.scale(settings)
	local name = settings and settings.textScale
	return Settings.textScales[name] or 1
end

function Settings.nextScale(name)
	for index, candidate in ipairs(Settings.textOrder) do
		if candidate == name then
			return Settings.textOrder[(index % #Settings.textOrder) + 1]
		end
	end
	return "default"
end

function Settings.label(name)
	if name == "small" then
		return "Small"
	elseif name == "large" then
		return "Large"
	end
	return "Default"
end

return Settings
