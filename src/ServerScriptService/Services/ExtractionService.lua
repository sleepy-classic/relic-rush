--!nocheck
-- ExtractionService: the signature interaction.
-- Flow: StartExtraction -> 3 timed rounds -> optional Careful rounds -> Finish.
-- The server owns the target, the timing window, stability and the reward.
-- Timing rounds are short and forgiving; gear widens the window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Config.Balance)
local Rarities = require(ReplicatedStorage.DataDefinitions.Rarities)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Weather = require(ReplicatedStorage.Shared.Weather)
local Coolant = require(ReplicatedStorage.Shared.Coolant)
local Util = require(ReplicatedStorage.Shared.Util)
local Valuation = require(ReplicatedStorage.Shared.Valuation)
local Relics = require(ReplicatedStorage.DataDefinitions.Relics)
local WorldState = require(script.Parent.Parent.World.WorldState)
local PlayerData = require(script.Parent.PlayerDataService)
local RelicService = require(script.Parent.RelicService)
local ContractService = require(script.Parent.ContractService)
local EventService = require(script.Parent.EventService)
local GoalService = require(script.Parent.GoalService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local TutorialService = require(script.Parent.TutorialService)

local ExtractionService = {}
local sessions = {}
local random = Random.new()

local function newRound(session)
	session.target = 0.18 + random:NextNumber() * 0.64
	session.roundStart = os.clock()
	return {
		ok = true,
		data = {
			round = session.round,
			rounds = session.rounds,
			target = session.target,
			duration = session.duration,
			tolerance = session.tolerance,
			stability = math.floor(session.stability + 0.5),
			roundsDone = session.hits,
		},
	}
end

local function clear(player)
	sessions[player.UserId] = nil
end

local function rootPosition(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position or nil
end

local function tapPosition(value)
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	if value < 0 or value > 1 then
		return nil
	end
	return value
end

local function start(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local siteId = payload.siteId
	if type(siteId) ~= "string" or #siteId > 18 then
		return { ok = false, error = "Invalid site." }
	end
	local site = WorldState.get(siteId)
	if not site or site.region ~= data.region then
		return { ok = false, error = "Site not found in this region." }
	end
	if not site.active then
		return { ok = false, error = "This site is worked out. Another will open soon." }
	end
	if not WorldState.ZoneUnlocked(data, site.zone) then
		return { ok = false, error = "That zone is locked." }
	end
	local earlyStats = Stats.compute(data)
	if not WorldState.canUseSite(earlyStats, site) then
		return { ok = false, error = string.format("This site needs %s.", WorldState.siteRequirementName(site) or "special gear") }
	end
	if data.region == "voltic" then
		local coolant = Coolant.apply(data, data.region, earlyStats.flags.heatGear, os.time())
		if Coolant.isEmpty(coolant) then
			return { ok = false, error = "Coolant empty. Step out of the basin and let it refill." }
		end
	end
	if site.claimedBy ~= player.UserId or site.claimExpiry < os.time() then
		return { ok = false, error = "Scan the site first to lock a signal." }
	end
	local position = rootPosition(player)
	if not position then
		return { ok = false, error = "Character not ready." }
	end
	if (site.position - position).Magnitude > Balance.Sites.interactDistance + 6 then
		return { ok = false, error = "Move closer to the site." }
	end

	local stats = Stats.compute(data)
	local simplified = data.settings and data.settings.simplifiedExtraction == true
	local session = {
		siteId = site.id,
		round = 1,
		rounds = simplified and (Balance.Extraction.baseRounds - 1) or Balance.Extraction.baseRounds,
		tolerance = Util.clamp(
			stats.tolerance + (simplified and 0.06 or 0),
			Balance.Extraction.minimumTolerance,
			Balance.Extraction.maximumTolerance
		),
		duration = Balance.Extraction.roundSeconds * (simplified and 1.35 or 1),
		stability = 100,
		bonus = (stats.qualityBonus or 0) + EventService.QualityBonus(),
		hits = 0,
		careful = false,
		carefulUsed = false,
		siteType = site.type,
	}
	sessions[player.UserId] = session
	return newRound(session)
end

local function hit(player, payload)
	local session = sessions[player.UserId]
	if not session then
		return { ok = false, error = "No extraction in progress." }
	end
	local round = tonumber(payload.round)
	if not round or round ~= session.round then
		return { ok = false, error = "Round out of order." }
	end
	local pos = tapPosition(payload.pos)
	if not pos then
		return { ok = false, error = "Invalid tap." }
	end
	local now = os.clock()
	local elapsed = now - (session.roundStart or now)
	local duration = session.duration
	local timedOut = elapsed > duration + Balance.Extraction.maxSecondsSlack
	local hitOk = false
	local delta = 1
	local gained = 0
	if timedOut then
		session.stability = math.max(0, session.stability - Balance.Extraction.missStabilityLoss)
	else
		-- The tap position must roughly match the server-measured bar position.
		local measured = Util.clamp(elapsed / duration, 0, 1)
		if math.abs(pos - measured) > 0.3 then
			return { ok = false, error = "Tap rejected." }
		end
		delta = math.abs(pos - (session.target or 0))
		hitOk = delta <= session.tolerance
		local perfect = delta <= session.tolerance * 0.35
		if hitOk then
			session.hits = session.hits + 1
			gained = perfect and Balance.Extraction.hitQuality or Balance.Extraction.goodQuality
			session.bonus = session.bonus + gained
			if session.careful then
				session.bonus = session.bonus + Balance.Extraction.carefulQualityBonus
			end
		else
			session.stability = math.max(0, session.stability - Balance.Extraction.missStabilityLoss)
		end
	end

	session.round = session.round + 1
	local done = session.round > session.rounds
	local result = {
		hit = hitOk,
		delta = delta,
		quality = gained,
		stability = math.floor(session.stability + 0.5),
		roundsDone = session.hits,
		rounds = session.rounds,
		done = done,
		canCareful = done and not session.carefulUsed,
		tolerance = session.tolerance,
	}
	if not done then
		local nextRound = newRound(session)
		nextRound.data.previous = result
		return nextRound
	end
	session.target = nil
	return { ok = true, data = result }
end

function SecurityNumber(value)
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	if value < 0 or value > 1 then
		return nil
	end
	return value
end

local function careful(player)
	local session = sessions[player.UserId]
	if not session then
		return { ok = false, error = "No extraction in progress." }
	end
	if session.carefulUsed then
		return { ok = false, error = "Careful recovery was already used." }
	end
	if session.round <= session.rounds then
		return { ok = false, error = "Finish the current rounds first." }
	end
	session.carefulUsed = true
	session.careful = true
	session.rounds = session.rounds + Balance.Extraction.carefulRounds
	session.round = session.rounds - Balance.Extraction.carefulRounds + 1
	return newRound(session)
end

local function abort(player)
	local session = sessions[player.UserId]
	if not session then
		return { ok = false, error = "No extraction in progress." }
	end
	clear(player)
	return { ok = true }
end

local function finish(player)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local session = sessions[player.UserId]
	if not session then
		return { ok = false, error = "No extraction in progress." }
	end
	if session.round <= session.rounds and session.rounds > 0 then
		return { ok = false, error = "Finish the remaining rounds first." }
	end
	local site = WorldState.get(session.siteId)
	if not site or not site.active then
		clear(player)
		return { ok = false, error = "The site is no longer available." }
	end
	local stats = Stats.compute(data)
	if #data.inventory >= stats.carry then
		return { ok = false, error = "Backpack full. Sell, research or display a relic first." }
	end

	-- Server-side luck is applied to the rarity roll. A sandstorm adds a little,
	-- and a running server event adds its own bonus.
	local weather = Weather.forRegion(data.region, os.time())
	local dataForRoll = {
		region = data.region,
		derivedLuck = stats.luck + (weather and weather.luckBonus or 0) + EventService.LuckBonus(),
	}
	local stabilityBonus = (session.stability - 70) * 0.35
	local record, def, siteDef = RelicService.generate(dataForRoll, site, session.bonus, stabilityBonus)

	-- Heavy relics stay in the ground without the Heavy Sling. Nothing is lost:
	-- the site is still yours until the claim runs out.
	if Relics.isHeavy(def.id) and not (stats.flags and stats.flags.heavyCarry) then
		clear(player)
		PlayerData.PushState(player)
		return { ok = false, error = string.format("%s is too heavy to lift. The Heavy Sling brings it back.", def.name) }
	end

	RelicService.addToInventory(data, record)
	RelicService.recordDiscovery(data, def, record)

	data.stats.extractions = data.stats.extractions + 1
	data.regionProgress = data.regionProgress or {}
	local progress = data.regionProgress[data.region]
	if not progress then
		progress = { surveyed = {}, finds = 0 }
		data.regionProgress[data.region] = progress
	end
	progress.finds = (progress.finds or 0) + 1
	if data.region == "voltic" then
		data.coolant = Coolant.spend(data.coolant, Balance.Coolant.extractionCost)
		data.coolantAt = os.time()
	end
	data.stats.bestQuality = math.max(data.stats.bestQuality or 0, record.quality)
	local tier = Rarities.defs[record.rarity] and Rarities.defs[record.rarity].tier or 1
	data.stats.bestTier = math.max(data.stats.bestTier or 0, tier)
	-- Server leaderboard inputs: how deep the find was and the rarest family.
	local regionDef = Regions.get(data.region)
	local depth = (regionDef and regionDef.depth) or 1
	if depth > (data.stats.deepestDepth or 0) then
		data.stats.deepestDepth = depth
		data.stats.deepestRegion = data.region
	end
	if tier > (data.stats.rarestTier or 0) then
		data.stats.rarestTier = tier
		data.stats.rarestFamily = def.family
	end
	PlayerData.MarkDirty(player)

	WorldState.Deplete(site, Balance.Sites.respawnSeconds)

	ContractService.track(player, {
		kind = "relic",
		family = def.family,
		region = record.region,
		quality = record.quality,
		rarityTier = tier,
		siteType = record.siteType,
		amount = 1,
	})
	TutorialService.advance(player, "extract")
	-- Event credit and daily/weekly goal progress, both server-side.
	EventService.Mark(player)
	GoalService.track(player, { kind = "relic", amount = 1, region = record.region })
	ObjectiveService.track(player, { kind = "relic" })
	clear(player)
	PlayerData.PushState(player)

	local breakdown = Valuation.breakdown(record, def, stats.sellMult)
	return {
		ok = true,
		data = {
			relic = record,
			def = {
				id = def.id,
				name = def.name,
				family = def.family,
				rarity = def.rarity,
				desc = def.desc,
				value = def.baseValue,
			},
			value = breakdown.total,
			research = Valuation.researchPoints(record, def, stats.researchMult),
			siteType = siteDef and siteDef.name or site.type,
			stability = math.floor(session.stability + 0.5),
		},
	}
end

function ExtractionService.Handle(player, action, payload)
	if action == "StartExtraction" then
		return start(player, payload)
	elseif action == "Hit" then
		return hit(player, payload)
	elseif action == "Careful" then
		return careful(player)
	elseif action == "Finish" then
		return finish(player)
	elseif action == "Abort" then
		return abort(player)
	end
	return { ok = false, error = "Unknown extraction action." }
end

function ExtractionService.clear(player)
	clear(player)
end

-- Disconnect during extraction: the session is dropped, the site keeps its
-- claim until it expires, and nothing is granted.
function ExtractionService.Start()
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		clear(player)
	end)
end

return ExtractionService
