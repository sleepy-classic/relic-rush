--!nocheck
-- ScannerService: server-owned scanner state. Battery, cooldown, range, weather,
-- coolant and the site claim are all checked here. The client only draws.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Config.Balance)
local Regions = require(ReplicatedStorage.Config.Regions)
local Equipment = require(ReplicatedStorage.Config.Equipment)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)
local Relics = require(ReplicatedStorage.DataDefinitions.Relics)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Weather = require(ReplicatedStorage.Shared.Weather)
local Coolant = require(ReplicatedStorage.Shared.Coolant)
local WorldState = require(script.Parent.Parent.World.WorldState)
local PlayerData = require(script.Parent.PlayerDataService)
local ContractService = require(script.Parent.ContractService)
local GoalService = require(script.Parent.GoalService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local TutorialService = require(script.Parent.TutorialService)

local ScannerService = {}
local lastScan = {}

local function refreshBattery(data, stats)
	local stamp = os.time()
	local last = data.batteryAt or stamp
	local elapsed = math.max(0, stamp - last)
	local battery = math.min(stats.batteryMax, (data.battery or stats.batteryMax) + elapsed * stats.batteryRegen)
	data.battery = battery
	data.batteryAt = stamp
	return battery
end

function ScannerService.battery(player)
	local data = PlayerData.Get(player)
	if not data then
		return 0, 0
	end
	local stats = Stats.compute(data)
	return math.floor(refreshBattery(data, stats) + 0.5), stats.batteryMax
end

local function rootPosition(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		return root.Position
	end
	return nil
end

local function nearestSite(data, position, stats, range)
	local best = nil
	local bestDistance = math.huge
	local locked = nil
	local lockedDistance = math.huge
	for _, site in ipairs(WorldState.listByRegion[data.region or "meadowlands"] or {}) do
		if site.active and WorldState.ZoneUnlocked(data, site.zone) then
			local distance = (site.position - position).Magnitude
			if distance <= range then
				if WorldState.canUseSite(stats, site) then
					if distance < bestDistance then
						best = site
						bestDistance = distance
					end
				elseif distance < lockedDistance then
					locked = site
					lockedDistance = distance
				end
			end
		end
	end
	return best, bestDistance, locked, lockedDistance
end

local function familyPreview(data, siteId)
	local pool = Relics.byRegion[data.region] or {}
	local names = {}
	for _, relic in ipairs(pool) do
		names[relic.family] = true
	end
	local list = {}
	for family in pairs(names) do
		table.insert(list, family)
	end
	if #list == 0 then
		return nil
	end
	table.sort(list)
	return list[(siteId:byte() % #list) + 1]
end

local function scan(player)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local stamp = os.clock()
	local last = lastScan[player.UserId] or 0
	local stats = Stats.compute(data)
	if stamp - last < stats.scanCooldown then
		local wait = stats.scanCooldown - (stamp - last)
		return { ok = false, error = string.format("Scanner recharging (%.1fs).", wait) }
	end
	local position = rootPosition(player)
	if not position then
		return { ok = false, error = "Character not ready." }
	end
	WorldState.refresh(os.time())
	local weather = Weather.forRegion(data.region, os.time())
	local range = stats.scanRange * (weather and weather.rangeMultiplier or 1)
	local batteryCost = stats.batteryCost * (weather and weather.batteryMultiplier or 1)

	-- Coolant runs down in the basin and refills outside it.
	local coolant = Coolant.apply(data, data.region, stats.flags.heatGear, os.time())
	if data.region == "voltic" and Coolant.isEmpty(coolant) then
		return { ok = false, error = "Coolant empty. Step out of the basin and let it refill." }
	end

	local battery = refreshBattery(data, stats)
	if battery < batteryCost then
		return { ok = false, error = "Battery too low. Wait a few seconds." }
	end
	local site, distance, locked, lockedDistance = nearestSite(data, position, stats, range)
	if not site then
		if locked then
			return { ok = false, error = string.format("Deep site needs %s.", WorldState.siteRequirementName(locked) or "special gear") }
		end
		if weather and weather.active then
			return { ok = false, error = "Sandstorm. Signals are weak. Move closer or wait it out." }
		end
		return { ok = false, error = "No signal in range. Move closer to a site marker." }
	end

	lastScan[player.UserId] = stamp
	data.battery = battery - batteryCost
	data.batteryAt = os.time()
	site.claimedBy = player.UserId
	site.claimExpiry = os.time() + Balance.Scan.claimSeconds

	data.stats.scans = data.stats.scans + 1
	PlayerData.MarkDirty(player)

	-- Region progress: sites surveyed and the shortcut rule.
	data.regionProgress = data.regionProgress or {}
	local progress = data.regionProgress[data.region]
	if not progress then
		progress = { surveyed = {}, finds = 0 }
		data.regionProgress[data.region] = progress
	end
	progress.surveyed = progress.surveyed or {}
	progress.surveyed[site.id] = true
	local regionDef = Regions.get(data.region)
	if regionDef and regionDef.shortcut and not (data.shortcuts and data.shortcuts[data.region]) then
		local surveyed = 0
		for _ in pairs(progress.surveyed) do
			surveyed = surveyed + 1
		end
		if surveyed >= (regionDef.shortcut.discoveriesNeeded or 2) then
			data.shortcuts = data.shortcuts or {}
			data.shortcuts[data.region] = true
			WorldState.OpenShortcut(data.region)
			PlayerData.Toast(player, "The Vine Gate is open. A shortcut through the maze.", "success")
		end
	end

	if data.region == "voltic" then
		data.coolant = Coolant.spend(data.coolant, Balance.Coolant.scanCost)
		data.coolantAt = os.time()
	end

	ContractService.track(player, { kind = "survey", amount = 1, region = data.region })
	GoalService.track(player, { kind = "scan", amount = 1 })
	ObjectiveService.track(player, { kind = "scan" })
	TutorialService.advance(player, "scan")

	local preview = nil
	if stats.flags.siteFamilyPreview then
		preview = familyPreview(data, site.id)
	end

	PlayerData.PushState(player)
	local siteDef = SiteTypes.get(site.type)
	local equipmentDef = site.requires and Equipment.get(site.requires)
	return {
		ok = true,
		data = {
			site = {
				id = site.id,
				type = site.type,
				typeName = siteDef and siteDef.name or site.type,
				x = site.position.X,
				z = site.position.Z,
				distance = math.floor(distance),
				familyPreview = preview,
				deep = site.deep == true,
				requires = site.requires,
				requiresName = equipmentDef and equipmentDef.name or nil,
			},
			battery = math.floor(data.battery + 0.5),
			coolant = math.floor((data.coolant or Balance.Coolant.max) + 0.5),
			claimSeconds = Balance.Scan.claimSeconds,
			weather = weather,
		},
	}
end

function ScannerService.Handle(player, action)
	if action == "Scan" then
		return scan(player)
	end
	return { ok = false, error = "Unknown scanner action." }
end

function ScannerService.clear(player)
	lastScan[player.UserId] = nil
end

function ScannerService.Start()
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		ScannerService.clear(player)
	end)
end

return ScannerService
