--!nocheck
-- LeaderboardService: server-scoped find rankings. Deepest relic, most relics
-- and rarest family are recomputed from the players in this server only, so no
-- global service or extra network traffic is needed. Rankings are pushed with
-- the ordinary state snapshot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Leaderboard = require(ReplicatedStorage.Shared.Leaderboard)

local LeaderboardService = {}

LeaderboardService.available = true
LeaderboardService.topSize = 5

function LeaderboardService.Build(entries)
	return Leaderboard.build(entries, LeaderboardService.topSize)
end

function LeaderboardService.Top(entries)
	return LeaderboardService.Build(entries)
end

function LeaderboardService.Start()
	-- Nothing to start: rankings are derived from live sessions on every push.
end

return LeaderboardService
