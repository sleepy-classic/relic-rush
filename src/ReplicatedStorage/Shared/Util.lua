--!nocheck
-- Util: small pure helpers shared by server and client.
local Util = {}

function Util.clamp(value, low, high)
	if value < low then
		return low
	elseif value > high then
		return high
	end
	return value
end

function Util.round(value)
	if value >= 0 then
		return math.floor(value + 0.5)
	end
	return -math.floor(-value + 0.5)
end

function Util.lerp(a, b, t)
	return a + (b - a) * t
end

function Util.isFiniteNumber(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function Util.isInteger(value)
	return Util.isFiniteNumber(value) and value == math.floor(value)
end

function Util.deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in pairs(value) do
		copy[key] = Util.deepCopy(inner)
	end
	return copy
end

function Util.shallowCopy(value)
	local copy = {}
	for key, inner in pairs(value) do
		copy[key] = inner
	end
	return copy
end

-- Compact, readable numbers: 1234 -> "1.2K", 1530000 -> "1.5M".
function Util.formatNumber(value)
	value = tonumber(value) or 0
	local sign = ""
	if value < 0 then
		sign = "-"
		value = -value
	end
	if value < 1000 then
		return sign .. tostring(math.floor(value))
	elseif value < 1000000 then
		local k = value / 1000
		if k >= 100 then
			return sign .. string.format("%dK", Util.round(k))
		elseif k >= 10 then
			return sign .. string.format("%.1fK", k)
		end
		return sign .. string.format("%.2fK", k)
	elseif value < 1000000000 then
		local m = value / 1000000
		if m >= 100 then
			return sign .. string.format("%dM", Util.round(m))
		end
		return sign .. string.format("%.2fM", m)
	end
	return sign .. string.format("%.1fB", value / 1000000000)
end

-- Exact numbers with separators, used for prices.
function Util.formatCash(value)
	value = Util.round(tonumber(value) or 0)
	local text = tostring(math.abs(value))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return (value < 0 and "-" or "") .. out
end

function Util.formatDuration(seconds)
	seconds = math.max(0, math.floor(tonumber(seconds) or 0))
	local minutes = math.floor(seconds / 60)
	local hours = math.floor(minutes / 60)
	if hours > 0 then
		return string.format("%dh %dm", hours, minutes % 60)
	elseif minutes > 0 then
		return string.format("%dm %ds", minutes, seconds % 60)
	end
	return string.format("%ds", seconds)
end

local uidCounter = 0
function Util.uid(prefix)
	uidCounter = uidCounter + 1
	local stamp = math.floor(os.time() % 100000)
	return string.format("%s%05x%04x%02x", (prefix or "r"), stamp, uidCounter % 65536, math.random(0, 255))
end

function Util.pickWeighted(random, list, weightFn)
	local total = 0
	for _, entry in ipairs(list) do
		local weight = math.max(0, weightFn(entry) or 0)
		total = total + weight
	end
	if total <= 0 then
		return list[1]
	end
	local roll = random:NextNumber() * total
	local acc = 0
	for _, entry in ipairs(list) do
		acc = acc + math.max(0, weightFn(entry) or 0)
		if roll <= acc then
			return entry
		end
	end
	return list[#list]
end

function Util.shuffle(random, list)
	for index = #list, 2, -1 do
		local other = random:NextInteger(1, index)
		list[index], list[other] = list[other], list[index]
	end
	return list
end

function Util.startsId(text)
	return type(text) == "string" and #text > 0 and #text <= 48 and string.match(text, "^[a-z0-9_]+$") ~= nil
end

return Util
