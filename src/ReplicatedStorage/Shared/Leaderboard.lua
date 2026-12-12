--!nocheck
-- Leaderboard: server-scoped find rankings. Three boards share one entry list:
-- deepest relic, most relics and rarest family. Pure ranking, no networking.
local Leaderboard = {}

local function ranked(entries, key, limit)
	local list = {}
	for _, entry in ipairs(entries or {}) do
		if (entry[key] or 0) > 0 then
			table.insert(list, entry)
		end
	end
	table.sort(list, function(a, b)
		if (a[key] or 0) ~= (b[key] or 0) then
			return (a[key] or 0) > (b[key] or 0)
		end
		if (a.relics or 0) ~= (b.relics or 0) then
			return (a.relics or 0) > (b.relics or 0)
		end
		return tostring(a.name or "") < tostring(b.name or "")
	end)
	local out = {}
	for index = 1, math.min(limit, #list) do
		out[index] = list[index]
	end
	return out
end

function Leaderboard.build(entries, limit)
	limit = math.max(0, math.floor(tonumber(limit) or 5))
	return {
		deepest = ranked(entries, "deepest", limit),
		most = ranked(entries, "relics", limit),
		rarest = ranked(entries, "rarestTier", limit),
	}
end

return Leaderboard
