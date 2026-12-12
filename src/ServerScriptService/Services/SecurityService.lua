--!nocheck
-- SecurityService: rate limits, payload validation and suspicious-activity logs.
-- Every remote call goes through here before a service sees it.
local Players = game:GetService("Players")

local Security = {}

-- Tokens per action. A bucket refills tokens / seconds.
local RULES = {
	Sync = { tokens = 6, seconds = 2 },
	Scan = { tokens = 3, seconds = 1.1 },
	Travel = { tokens = 2, seconds = 2 },
	UnlockZone = { tokens = 1, seconds = 1 },
	StartExtraction = { tokens = 2, seconds = 1 },
	Hit = { tokens = 6, seconds = 1 },
	Careful = { tokens = 1, seconds = 1 },
	Finish = { tokens = 2, seconds = 1 },
	Abort = { tokens = 2, seconds = 1 },
	Decide = { tokens = 3, seconds = 1 },
	Lock = { tokens = 3, seconds = 1 },
	Favourite = { tokens = 3, seconds = 1 },
	BuyEquipment = { tokens = 2, seconds = 1 },
	BuyStation = { tokens = 2, seconds = 1 },
	Research = { tokens = 2, seconds = 1 },
	AcceptContract = { tokens = 2, seconds = 1 },
	AbandonContract = { tokens = 2, seconds = 1 },
	ClaimContract = { tokens = 2, seconds = 1 },
	Tutorial = { tokens = 2, seconds = 1 },
	Settings = { tokens = 4, seconds = 1 },
	RemoveDisplay = { tokens = 2, seconds = 1 },
	ReturnToOutpost = { tokens = 2, seconds = 2 },
}

local DEFAULT_RULE = { tokens = 3, seconds = 1 }
local buckets = {} -- [userId] = { [action] = { tokens, stamp } }
local strikes = {} -- [userId] = number

local function now()
	return os.clock()
end

function Security.Allow(player, action)
	if not player or not player.Parent then
		return false
	end
	local userId = player.UserId
	local bucket = buckets[userId]
	if not bucket then
		bucket = {}
		buckets[userId] = bucket
	end
	local rule = RULES[action] or DEFAULT_RULE
	local entry = bucket[action]
	local stamp = now()
	if not entry then
		entry = { tokens = rule.tokens, stamp = stamp }
		bucket[action] = entry
	end
	local elapsed = math.max(0, stamp - entry.stamp)
	entry.tokens = math.min(rule.tokens, entry.tokens + elapsed * (rule.tokens / rule.seconds))
	entry.stamp = stamp
	if entry.tokens < 1 then
		strikes[userId] = (strikes[userId] or 0) + 1
		if strikes[userId] >= 80 then
			Security.Log(player, "rate_limit_kick", action)
			player:Kick("Too many requests. Rejoin in a minute.")
		end
		return false
	end
	entry.tokens = entry.tokens - 1
	return true
end

function Security.Log(player, kind, detail)
	local name = player and player.Name or "?"
	local userId = player and player.UserId or 0
	warn(string.format("[RelicRush][security] %s user=%s (%d) %s", tostring(kind), name, userId, tostring(detail or "")))
end

-- Flat payload only: no nested tables, no huge strings, no functions.
function Security.ValidPayload(payload)
	if payload == nil then
		return true
	end
	if type(payload) ~= "table" then
		return false
	end
	local count = 0
	for key, value in pairs(payload) do
		count = count + 1
		if count > 12 then
			return false
		end
		local keyType = type(key)
		if keyType ~= "string" and keyType ~= "number" then
			return false
		end
		local valueType = type(value)
		if valueType == "table" then
			return false
		elseif valueType == "string" then
			if #value > 64 then
				return false
			end
		elseif valueType ~= "number" and valueType ~= "boolean" and valueType ~= "nil" then
			return false
		end
	end
	return true
end

function Security.sanitizeNumber(value, low, high)
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	if value < low or value > high then
		return nil
	end
	return value
end

function Security.sanitizeId(value, maxLength)
	if type(value) ~= "string" then
		return nil
	end
	if #value == 0 or #value > (maxLength or 48) then
		return nil
	end
	if string.match(value, "^[%w_%-]+$") == nil then
		return nil
	end
	return value
end

function Security.sanitizeBool(value)
	if type(value) ~= "boolean" then
		return nil
	end
	return value
end

function Security.ClearPlayer(userId)
	buckets[userId] = nil
	strikes[userId] = nil
end

Players.PlayerRemoving:Connect(function(player)
	Security.ClearPlayer(player.UserId)
end)

return Security
