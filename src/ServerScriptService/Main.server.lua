--!nocheck
-- RELIC RUSH server bootstrap.
-- One validated RemoteFunction carries every action. Each action is rate
-- limited, payload checked and wrapped in pcall before a service sees it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = script.Parent.Services
local World = script.Parent.World

local Security = require(Services.SecurityService)
local PlayerData = require(Services.PlayerDataService)
local Scanner = require(Services.ScannerService)
local Extraction = require(Services.ExtractionService)
local Economy = require(Services.EconomyService)
local Equipment = require(Services.EquipmentService)
local Research = require(Services.ResearchService)
local Contracts = require(Services.ContractService)
local Outpost = require(Services.OutpostService)
local PlotService = require(Services.PlotService)
local Region = require(Services.RegionService)
local Tutorial = require(Services.TutorialService)
local Purchase = require(Services.PurchaseService)
local Prestige = require(Services.PrestigeService)
local Events = require(Services.EventService)
local Goals = require(Services.GoalService)
local Leaderboard = require(Services.LeaderboardService)

local MeadowlandsBuilder = require(World.MeadowlandsBuilder)
local RegionBuilder = require(World.RegionBuilder)
local TravelHub = require(World.TravelHub)
local OutpostBuilder = require(World.OutpostBuilder)
local WorldState = require(World.WorldState)
local GravityService = require(Services.GravityService)

local Net = require(ReplicatedStorage.Shared.Net)

Players.CharacterAutoLoads = false

local ACTIONS = {
	Sync = function(player)
		return { ok = true, data = PlayerData.BuildState(player) }
	end,
	Scan = function(player, payload)
		return Scanner.Handle(player, "Scan", payload)
	end,
	StartExtraction = function(player, payload)
		return Extraction.Handle(player, "StartExtraction", payload)
	end,
	Hit = function(player, payload)
		return Extraction.Handle(player, "Hit", payload)
	end,
	Careful = function(player, payload)
		return Extraction.Handle(player, "Careful", payload)
	end,
	Finish = function(player, payload)
		return Extraction.Handle(player, "Finish", payload)
	end,
	Abort = function(player, payload)
		return Extraction.Handle(player, "Abort", payload)
	end,
	Decide = function(player, payload)
		return Economy.Handle(player, "Decide", payload)
	end,
	RemoveDisplay = function(player, payload)
		return Economy.Handle(player, "RemoveDisplay", payload)
	end,
	Lock = function(player, payload)
		return Economy.Handle(player, "Lock", payload)
	end,
	Favourite = function(player, payload)
		return Economy.Handle(player, "Favourite", payload)
	end,
	BuyEquipment = function(player, payload)
		return Equipment.Handle(player, "BuyEquipment", payload)
	end,
	Research = function(player, payload)
		return Research.Handle(player, "Research", payload)
	end,
	BuyStation = function(player, payload)
		return Outpost.Handle(player, "BuyStation", payload)
	end,
	AcceptContract = function(player, payload)
		return Contracts.Handle(player, "AcceptContract", payload)
	end,
	AbandonContract = function(player, payload)
		return Contracts.Handle(player, "AbandonContract", payload)
	end,
	ClaimContract = function(player, payload)
		return Contracts.Handle(player, "ClaimContract", payload)
	end,
	Travel = function(player, payload)
		return Region.Handle(player, "Travel", payload)
	end,
	UnlockZone = function(player, payload)
		return Region.Handle(player, "UnlockZone", payload)
	end,
	UnlockRegion = function(player, payload)
		return Region.Handle(player, "UnlockRegion", payload)
	end,
	ReturnToOutpost = function(player, payload)
		return Region.Handle(player, "ReturnToOutpost", payload)
	end,
	Tutorial = function(player, payload)
		return Tutorial.Handle(player, payload)
	end,
	Settings = function(player, payload)
		local data = PlayerData.Get(player)
		if not data then
			return { ok = false, error = "Profile not ready." }
		end
		local key = payload.key
		local value = payload.value
		local allowed = {
			simplifiedExtraction = "boolean",
			reducedMotion = "boolean",
		}
		if type(key) ~= "string" or not allowed[key] then
			return { ok = false, error = "Unknown setting." }
		end
		if type(value) ~= allowed[key] then
			return { ok = false, error = "Invalid value." }
		end
		data.settings[key] = value
		PlayerData.MarkDirty(player)
		PlayerData.PushState(player)
		return { ok = true }
	end,
	ClaimGoal = function(player, payload)
		return Goals.Handle(player, "ClaimGoal", payload)
	end,
	Prestige = function(player, payload)
		return Prestige.Handle(player, "Prestige", payload)
	end,
}

local function fail(code, message)
	return { ok = false, error = message or code, code = code }
end

Net.Request.OnServerInvoke = function(player, action, payload)
	if type(player) ~= "Instance" or not player:IsA("Player") then
		return fail("bad_player")
	end
	if type(action) ~= "string" or #action > 32 then
		return fail("bad_action", "Invalid request.")
	end
	local handler = ACTIONS[action]
	if not handler then
		return fail("unknown_action", "Unknown request.")
	end
	if not Security.Allow(player, action) then
		return fail("rate_limited", "Slow down a moment.")
	end
	if not Security.ValidPayload(payload) then
		Security.Log(player, "bad_payload", action)
		return fail("bad_payload", "Invalid request data.")
	end
	if not PlayerData.Get(player) then
		return fail("not_ready", "Profile is still loading.")
	end
	local ok, result = pcall(handler, player, payload or {})
	if not ok then
		warn("[RelicRush] action " .. action .. " failed for " .. player.Name .. ": " .. tostring(result))
		Security.Log(player, "handler_error", action .. " " .. tostring(result))
		return fail("server_error", "Something went wrong. Try again.")
	end
	if type(result) ~= "table" then
		return fail("bad_result", "No response.")
	end
	return result
end

-- World first so no player spawns into an empty baseplate.
MeadowlandsBuilder.SetTalkHandler(function(player, payload)
	Tutorial.Handle(player, payload)
end)
MeadowlandsBuilder.Build()

-- World expansion: five more regions, the transport pad hub and the low
-- gravity pockets in Astral Crater.
WorldState.onShortcut = RegionBuilder.OpenShortcut
RegionBuilder.SetReturnHandler(function(player)
	Region.Handle(player, "ReturnToOutpost", {})
end)
TravelHub.SetHandler(function(player, regionId)
	Region.Handle(player, "Travel", { regionId = regionId })
end)
RegionBuilder.BuildAll()
TravelHub.Build()
GravityService.Start()

-- Plots are claimed before any profile loads, and outpost builds read the
-- claim, so a player's plot cannot be another player's plot.
PlotService.Start()

-- Services. PlayerData last: it starts sessions and fires Ready.
PlayerData.SetLeaderboardProvider(Leaderboard.Build)
PlayerData.SetEventProvider(Events.Snapshot)
Tutorial.Start()
Extraction.Start()
Contracts.Start()
Goals.Start()
OutpostBuilder.Start()
Scanner.Start()
Purchase.Start()
Events.Start()
Leaderboard.Start()
PlayerData.Start()

-- Depleted sites come back on a timer. Refreshing on an interval wakes the
-- site models through WorldState.onRefresh without touching the network.
task.spawn(function()
	while true do
		task.wait(10)
		WorldState.refresh(os.time())
	end
end)

print("[RelicRush] server ready: six regions built, 18 services online, 12 plot slots.")
