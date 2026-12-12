--!nocheck
-- PlayerDataService: DataStore persistence, session locking, autosave,
-- BindToClose, migration and the sanitized state that the client receives.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Balance = require(ReplicatedStorage.Config.Balance)
local Regions = require(ReplicatedStorage.Config.Regions)
local Equipment = require(ReplicatedStorage.Config.Equipment)
local Outpost = require(ReplicatedStorage.Config.Outpost)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Weather = require(ReplicatedStorage.Shared.Weather)
local Coolant = require(ReplicatedStorage.Shared.Coolant)
local RegionProgress = require(ReplicatedStorage.Shared.RegionProgress)
local GoalMath = require(ReplicatedStorage.Shared.Goals)
local ObjectiveMath = require(ReplicatedStorage.Shared.Objectives)
local Settings = require(ReplicatedStorage.Shared.Settings)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Net = require(ReplicatedStorage.Shared.Net)
local WorldState = require(script.Parent.Parent.World.WorldState)
local OutpostLayout = require(script.Parent.Parent.World.OutpostLayout)
local PlotService = require(script.Parent.PlotService)

local PlayerData = {}
PlayerData.Ready = Signal.new()

local STORE_NAME = "RelicRush_Profiles_v2"
local AUTOSAVE = Balance.Save.autosaveSeconds
local LOCK_TIMEOUT = Balance.Save.lockTimeout

local JOB_ID = (game.JobId ~= "" and game.JobId) or ("studio_" .. tostring(os.time()))
local sessions = {}
local shuttingDown = false
local leaderboardProvider = nil
local eventProvider = nil
local store = DataStoreService:GetDataStore(STORE_NAME)

-- Main registers the server-scoped ranking builder before any session starts.
function PlayerData.SetLeaderboardProvider(provider)
	leaderboardProvider = provider
end

-- Main registers the event snapshot builder, so this service never has to
-- require EventService back.
function PlayerData.SetEventProvider(provider)
	eventProvider = provider
end

local function now()
	return os.time()
end

local function newProfile()
	local owned = {}
	for id, def in pairs(Equipment.defs) do
		if def.ownedAtStart then
			owned[id] = true
		end
	end
	local stations = {}
	for _, id in ipairs(Outpost.order) do
		stations[id] = 1
	end
	local stamp = now()
	return {
		version = Balance.ProfileVersion,
		cash = Balance.StartingCash,
		researchPoints = Balance.StartingResearch,
		relics = {},
		inventory = {},
		discovered = {},
		equipment = { owned = owned },
		regions = { meadowlands = true },
		zoneUnlocks = { fields = true },
		region = "meadowlands",
		research = { completed = {} },
		outpost = { stations = stations, theme = "charcoal" },
		contracts = { slots = {}, offers = {}, completed = 0, lastAbandon = 0 },
		stats = {
			scans = 0,
			extractions = 0,
			sold = 0,
			researched = 0,
			displayed = 0,
			cashEarned = 0,
			playSeconds = 0,
			bestQuality = 0,
			bestTier = 0,
		},
		tutorial = { step = 1, done = false, skipped = false, rewarded = false },
		settings = { simplifiedExtraction = false, reducedMotion = false, muted = false, textScale = "default", highContrast = false, uiScale = 1 },
		objective = { index = 1 },
		prestige = { count = 0, tokens = 0, lastAt = 0 },
		goals = { day = 0, week = 0, daily = {}, weekly = {} },
		events = { paid = {}, lastPaidCycle = 0, lastEvent = nil },
		battery = Balance.BaseStats.batteryMax,
		batteryAt = stamp,
		coolant = Balance.Coolant.max,
		coolantAt = stamp,
		regionProgress = {},
		shortcuts = {},
		created = stamp,
		lastSeen = stamp,
	}
end

-- Fill missing keys without ever overwriting a present value.
local function migrate(data)
	local template = newProfile()
	data.version = tonumber(data.version) or 1
	if data.version < 2 then
		data.zoneUnlocks = data.zoneUnlocks or { fields = true }
		data.settings = data.settings or template.settings
		data.contracts = data.contracts or template.contracts
		data.prestige = data.prestige or template.prestige
		data.battery = data.battery or template.battery
		data.version = 2
	end
	if data.version < 4 then
		data.goals = data.goals or template.goals
		data.events = data.events or template.events
		data.prestige = data.prestige or template.prestige
		data.version = 4
	end
	if data.version < 5 then
		data.objective = data.objective or template.objective
		data.settings = Settings.normalize(data.settings)
		data.version = 5
	end
	for key, value in pairs(template) do
		if data[key] == nil then
			data[key] = value
		end
	end
	if type(data.relics) ~= "table" then
		data.relics = {}
	end
	if type(data.inventory) ~= "table" then
		data.inventory = {}
	end
	if type(data.discovered) ~= "table" then
		data.discovered = {}
	end
	if type(data.equipment) ~= "table" then
		data.equipment = template.equipment
	end
	if type(data.equipment.owned) ~= "table" then
		data.equipment.owned = template.equipment.owned
	end
	if type(data.research) ~= "table" then
		data.research = template.research
	end
	if type(data.research.completed) ~= "table" then
		data.research.completed = {}
	end
	if type(data.outpost) ~= "table" then
		data.outpost = template.outpost
	end
	if type(data.outpost.stations) ~= "table" then
		data.outpost.stations = template.outpost.stations
	end
	for _, id in ipairs(Outpost.order) do
		data.outpost.stations[id] = math.clamp(tonumber(data.outpost.stations[id]) or 1, 1, Outpost.maxLevel)
	end
	if type(data.contracts) ~= "table" then
		data.contracts = template.contracts
	end
	if type(data.contracts.slots) ~= "table" then
		data.contracts.slots = {}
	end
	if type(data.contracts.offers) ~= "table" then
		data.contracts.offers = {}
	end
	if type(data.goals) ~= "table" then
		data.goals = template.goals
	end
	if type(data.goals.daily) ~= "table" then
		data.goals.daily = {}
	end
	if type(data.goals.weekly) ~= "table" then
		data.goals.weekly = {}
	end
	if type(data.events) ~= "table" then
		data.events = template.events
	end
	if type(data.events.paid) ~= "table" then
		data.events.paid = {}
	end
	if type(data.prestige) ~= "table" then
		data.prestige = template.prestige
	end
	data.prestige.count = math.max(0, math.floor(tonumber(data.prestige.count) or 0))
	data.prestige.tokens = math.max(0, math.floor(tonumber(data.prestige.tokens) or 0))
	if type(data.tutorial) ~= "table" then
		data.tutorial = template.tutorial
	end
	if type(data.settings) ~= "table" then
		data.settings = template.settings
	end
	Settings.normalize(data.settings)
	if type(data.objective) ~= "table" then
		data.objective = template.objective
	end
	data.objective.index = math.max(1, math.floor(tonumber(data.objective.index) or 1))
	if type(data.stats) ~= "table" then
		data.stats = template.stats
	end
	for key, value in pairs(template.stats) do
		if type(data.stats[key]) ~= "number" then
			data.stats[key] = value
		end
	end
	if type(data.regionProgress) ~= "table" then
		data.regionProgress = {}
	end
	if type(data.shortcuts) ~= "table" then
		data.shortcuts = {}
	end
	data.coolant = math.clamp(tonumber(data.coolant) or Balance.Coolant.max, 0, Balance.Coolant.max)
	data.coolantAt = tonumber(data.coolantAt) or now()
	if type(data.regions) ~= "table" then
		data.regions = { meadowlands = true }
	end
	data.regions.meadowlands = true
	for regionId in pairs(data.regions) do
		local def = Regions.get(regionId)
		if not def or not def.available then
			data.regions[regionId] = nil
		end
	end
	local activeDef = Regions.get(data.region)
	if not activeDef or not activeDef.available or data.regions[data.region] ~= true then
		data.region = "meadowlands"
	end
	data.cash = math.max(0, math.floor(tonumber(data.cash) or 0))
	data.researchPoints = math.max(0, math.floor(tonumber(data.researchPoints) or 0))
	return data
end

local function loadWithLock(player)
	local key = "player_" .. player.UserId
	local conflict = false
	local attempts = 0
	local lastError = nil
	while attempts < Balance.Save.retries do
		attempts = attempts + 1
		local ok, result = pcall(function()
			return store:UpdateAsync(key, function(old)
				local stamp = now()
				if old ~= nil then
					if type(old) ~= "table" then
						-- Corrupt value: refuse to overwrite it silently.
						error("profile is not a table")
					end
					local lock = old.lock
					if lock and lock.jobId and lock.jobId ~= JOB_ID and (stamp - (tonumber(lock.time) or 0)) < LOCK_TIMEOUT then
						conflict = true
						return nil
					end
					old.lock = { jobId = JOB_ID, time = stamp }
					return old
				end
				local fresh = newProfile()
				fresh.lock = { jobId = JOB_ID, time = stamp }
				return fresh
			end)
		end)
		if ok and result ~= nil then
			return migrate(result)
		elseif ok and result == nil and conflict then
			return nil, "locked"
		end
		lastError = ok and "empty result" or result
		if attempts < Balance.Save.retries then
			task.wait(Balance.Save.retryBaseDelay * attempts)
		end
	end
	return nil, tostring(lastError)
end

local function releaseLock(player)
	local session = sessions[player.UserId]
	if not session or not session.canSave then
		return
	end
	local key = "player_" .. player.UserId
	local ok, err = pcall(function()
		store:UpdateAsync(key, function(old)
			if old and type(old) == "table" and old.lock and old.lock.jobId == JOB_ID then
				old.lock = nil
				return old
			end
			return nil
		end)
	end)
	if not ok then
		warn("[RelicRush] lock release failed for " .. player.Name .. ": " .. tostring(err))
	end
end

local function saveSession(player, release)
	local session = sessions[player.UserId]
	if not session or not session.loaded or not session.canSave then
		return false
	end
	local data = session.data
	data.lastSeen = now()
	local key = "player_" .. player.UserId
	local attempts = 0
	while attempts < Balance.Save.retries do
		attempts = attempts + 1
		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				local stamp = now()
				if old and type(old) == "table" and old.lock and old.lock.jobId and old.lock.jobId ~= JOB_ID
					and (stamp - (tonumber(old.lock.time) or 0)) < LOCK_TIMEOUT then
					error("save owned by another session")
				end
				local payload = data
				payload.lock = release and nil or { jobId = JOB_ID, time = stamp }
				return payload
			end)
		end)
		if ok then
			session.dirty = false
			session.lastSave = os.clock()
			return true
		end
		warn(string.format("[RelicRush] save attempt %d failed for %s: %s", attempts, player.Name, tostring(err)))
		if attempts < Balance.Save.retries then
			task.wait(Balance.Save.retryBaseDelay * attempts)
		end
	end
	-- Tell the player once, and keep them playing. Nothing is wiped here: the
	-- session stays in memory and the next autosave tries again.
	if not session.saveWarned then
		session.saveWarned = true
		PlayerData.Toast(player, "Save failed. Keep playing: your progress is still in this server while we retry.", "error")
	end
	return false
end

function PlayerData.Get(player)
	local session = sessions[player.UserId]
	return session and session.data or nil
end

function PlayerData.GetSession(player)
	return sessions[player.UserId]
end

function PlayerData.MarkDirty(player)
	local session = sessions[player.UserId]
	if session then
		session.dirty = true
	end
end

function PlayerData.Toast(player, text, kind)
	if player and player.Parent then
		Net.Push:FireClient(player, "toast", { text = tostring(text), kind = kind or "info" })
	end
end

function PlayerData.BuildState(player)
	local session = sessions[player.UserId]
	if not session then
		return nil
	end
	local data = session.data
	local stats = Stats.compute(data)
	local inventory = {}
	for _, uid in ipairs(data.inventory) do
		local relic = data.relics[uid]
		if relic then
			table.insert(inventory, relic)
		end
	end
	local museum = {}
	for _, relic in pairs(data.relics) do
		if relic.displaySlot then
			table.insert(museum, relic)
		end
	end
	table.sort(museum, function(a, b)
		return (a.displaySlot or 0) < (b.displaySlot or 0)
	end)
	local playSeconds = data.stats.playSeconds or 0
	if session.joinClock then
		playSeconds = playSeconds + math.max(0, math.floor(os.clock() - session.joinClock))
	end

	-- Daily and weekly goals roll over on the same UTC clock for everyone.
	local goals = GoalMath.snapshot(data, now())
	local event = eventProvider and eventProvider() or nil
	local objective = ObjectiveMath.snapshot(data)

	-- Presence: who is in this server and which plot is theirs. The client
	-- only ever reads this; plot claims stay on the server.
	local roster = {}
	local entries = {}
	for _, other in ipairs(Players:GetPlayers()) do
		local otherSession = sessions[other.UserId]
		local otherData = otherSession and otherSession.data
		local plot = PlotService.IndexFor(other.UserId) or 0
		local relics = otherData and otherData.stats.extractions or 0
		table.insert(roster, {
			userId = other.UserId,
			name = other.DisplayName,
			plot = plot,
			relics = relics,
			isYou = other == player,
		})
		if otherData then
			table.insert(entries, {
				userId = other.UserId,
				name = other.DisplayName,
				plot = plot,
				relics = relics,
				deepest = otherData.stats.deepestDepth or 0,
				deepestRegion = otherData.stats.deepestRegion,
				rarestTier = otherData.stats.rarestTier or 0,
				rarestFamily = otherData.stats.rarestFamily,
			})
		end
	end
	table.sort(roster, function(a, b)
		if a.plot ~= b.plot then
			return a.plot < b.plot
		end
		return a.name < b.name
	end)

	return {
		userId = player.UserId,
		displayName = player.DisplayName,
		cash = math.floor(data.cash),
		researchPoints = math.floor(data.researchPoints),
		region = data.region,
		inventory = inventory,
		museum = museum,
		discovered = data.discovered,
		equipment = { owned = data.equipment.owned, count = #Equipment.order },
		regions = data.regions,
		zones = data.zoneUnlocks,
		research = { completed = data.research.completed },
		outpost = data.outpost,
		contracts = data.contracts,
		stats = {
			scans = data.stats.scans,
			extractions = data.stats.extractions,
			sold = data.stats.sold,
			researched = data.stats.researched,
			displayed = data.stats.displayed,
			cashEarned = data.stats.cashEarned,
			playSeconds = playSeconds,
			bestQuality = data.stats.bestQuality,
			bestTier = data.stats.bestTier,
		},
		tutorial = data.tutorial,
		settings = data.settings,
		prestige = data.prestige,
		derived = stats,
		battery = math.floor(math.min(stats.batteryMax, data.battery or stats.batteryMax) + 0.5),
		coolant = math.floor(Coolant.apply(data, data.region, stats.flags.heatGear, now()) + 0.5),
		coolantMax = Balance.Coolant.max,
		weather = Weather.forRegion(data.region, now()),
		regionProgress = RegionProgress.forRegion(data, data.region, WorldState.countSites(data.region), #(WorldState.listByRegion[data.region] or {})),
		shortcuts = data.shortcuts or {},
		regionMeta = {
			deepRequires = (Regions.get(data.region) and Regions.get(data.region).deep and Regions.get(data.region).deep.equipment) or nil,
			shortcutNeeds = (Regions.get(data.region) and Regions.get(data.region).shortcut and Regions.get(data.region).shortcut.discoveriesNeeded) or nil,
		},
		sites = WorldState.ClientSites(data, stats),
		goals = goals,
		event = event,
		objective = objective,
		players = roster,
		server = { count = #roster, max = Balance.Players.max },
		leaderboard = leaderboardProvider and leaderboardProvider(entries) or { deepest = {}, most = {}, rarest = {} },
		serverTime = now(),
	}
end

function PlayerData.PushState(player)
	local state = PlayerData.BuildState(player)
	if state then
		Net.Push:FireClient(player, "state", state)
	end
	return state
end

-- A join or leave changes the roster for everyone, so refresh every session.
function PlayerData.Broadcast()
	for _, other in ipairs(Players:GetPlayers()) do
		if sessions[other.UserId] then
			PlayerData.PushState(other)
		end
	end
end

function PlayerData.Touch(player)
	PlayerData.MarkDirty(player)
	PlayerData.PushState(player)
end

function PlayerData.GrantCash(player, amount)
	local data = PlayerData.Get(player)
	if not data then
		return 0
	end
	amount = math.max(0, math.floor(tonumber(amount) or 0))
	data.cash = data.cash + amount
	data.stats.cashEarned = data.stats.cashEarned + amount
	PlayerData.MarkDirty(player)
	return amount
end

function PlayerData.GrantResearch(player, amount)
	local data = PlayerData.Get(player)
	if not data then
		return 0
	end
	amount = math.max(0, math.floor(tonumber(amount) or 0))
	data.researchPoints = data.researchPoints + amount
	PlayerData.MarkDirty(player)
	return amount
end

function PlayerData.SpendCash(player, amount)
	local data = PlayerData.Get(player)
	if not data or data.cash < amount then
		return false
	end
	data.cash = data.cash - amount
	PlayerData.MarkDirty(player)
	return true
end

function PlayerData.SpawnPosition(data)
	local def = Regions.get((data and data.region) or "meadowlands") or Regions.get("meadowlands")
	if def and def.id == "meadowlands" then
		-- The Meadowlands spawn stands 25 studs in front of the outpost door.
		return OutpostLayout.SpawnPosition
	end
	return Regions.spawnWorld(def)
end

function PlayerData.SpawnCFrame(data)
	local def = Regions.get((data and data.region) or "meadowlands") or Regions.get("meadowlands")
	if def and def.id == "meadowlands" then
		return CFrame.lookAt(OutpostLayout.SpawnPosition, OutpostLayout.SpawnLookAt)
	end
	return CFrame.new(PlayerData.SpawnPosition(data))
end

function PlayerData.Teleport(player, position)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = CFrame.new(position + Vector3.new(0, 4, 0))
		return true
	end
	return false
end

local function startSession(player)
	if sessions[player.UserId] then
		return
	end
	-- The server is capped at twelve explorers; the thirteenth waits for a slot.
	if #Players:GetPlayers() > Balance.Players.max then
		player:Kick("This outpost is full (12 explorers). Rejoin in a moment.")
		return
	end
	if not player.Parent then
		return
	end
	local session = {
		player = player,
		data = newProfile(),
		loaded = false,
		canSave = true,
		dirty = false,
		lastSave = 0,
		joinClock = os.clock(),
	}
	sessions[player.UserId] = session

	local loaded, err = loadWithLock(player)
	if loaded then
		session.data = loaded
		session.loaded = true
	elseif err == "locked" then
		sessions[player.UserId] = nil
		player:Kick("Your save is open in another server. Rejoin in a minute.")
		return
	else
		-- Never overwrite a failed load with defaults.
		session.canSave = false
		session.loaded = true
		PlayerData.Toast(player, "Cloud save is unavailable right now. This session will not save.", "error")
		warn("[RelicRush] load failed for " .. player.Name .. ": " .. tostring(err))
	end

	PlayerData.Ready:Fire(player)
	PlayerData.Broadcast()

	task.defer(function()
		if player.Parent then
			player:LoadCharacter()
		end
	end)
end

local function onCharacter(player)
	task.spawn(function()
		local character = player.Character or player.CharacterAdded:Wait()
		local root = character:WaitForChild("HumanoidRootPart", 8)
		if root then
			-- Face the outpost door so the first frame shows the building and sign.
			root.CFrame = PlayerData.SpawnCFrame(PlayerData.Get(player))
		end
		local humanoid = character:WaitForChild("Humanoid", 8)
		if humanoid then
			humanoid.Died:Connect(function()
				task.delay(4, function()
					if player.Parent and sessions[player.UserId] then
						player:LoadCharacter()
					end
				end)
			end)
		end
	end)
end

function PlayerData.Start()
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			onCharacter(player)
		end)
		startSession(player)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		if not sessions[player.UserId] then
			task.spawn(startSession, player)
		end
	end

	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player.UserId]
		if session then
			if session.joinClock then
				session.data.stats.playSeconds = session.data.stats.playSeconds + math.max(0, math.floor(os.clock() - session.joinClock))
			end
			if session.loaded and session.canSave then
				saveSession(player, true)
			end
			sessions[player.UserId] = nil
			PlayerData.Broadcast()
		end
	end)

	task.spawn(function()
		while not shuttingDown do
			task.wait(5)
			local stamp = os.clock()
			for _, player in ipairs(Players:GetPlayers()) do
				local session = sessions[player.UserId]
				if session and session.loaded and session.canSave and session.dirty and (stamp - session.lastSave) >= AUTOSAVE then
					saveSession(player, false)
				end
			end
		end
	end)

	game:BindToClose(function()
		shuttingDown = true
		local deadline = os.clock() + Balance.Save.shutdownBudget
		for _, player in ipairs(Players:GetPlayers()) do
			if os.clock() < deadline then
				local session = sessions[player.UserId]
				if session and session.joinClock then
					session.data.stats.playSeconds = session.data.stats.playSeconds + math.max(0, math.floor(os.clock() - session.joinClock))
					session.joinClock = os.clock()
				end
				if session and session.loaded and session.canSave then
					saveSession(player, true)
				end
			end
		end
	end)
end

function PlayerData.SaveAll(release)
	for _, player in ipairs(Players:GetPlayers()) do
		local session = sessions[player.UserId]
		if session and session.loaded and session.canSave then
			saveSession(player, release)
		end
	end
end

return PlayerData
