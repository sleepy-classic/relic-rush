--!nocheck
-- ScannerService: server-owned scanner state. Battery, cooldown, range and the
-- site claim are all checked here. The client only draws the result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Config.Balance)
local Regions = require(ReplicatedStorage.Config.Regions)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)
local Stats = require(ReplicatedStorage.Shared.Stats)
local WorldState = require(script.Parent.Parent.World.WorldState)
local PlayerData = require(script.Parent.PlayerDataService)
local ContractService = require(script.Parent.ContractService)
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

local function nearestSite(data, position, stats)
	local best = nil
	local bestDistance = math.huge
	for _, site in ipairs(WorldState.listByRegion[data.region or "meadowlands"] or {}) do
		if site.active and WorldState.ZoneUnlocked(data, site.zone) then
			local distance = (site.position - position).Magnitude
			if distance <= stats.scanRange and distance < bestDistance then
				best = site
				bestDistance = distance
			end
		end
	end
	return best, bestDistance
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
	local battery = refreshBattery(data, stats)
	if battery < stats.batteryCost then
		return { ok = false, error = "Battery too low. Wait a few seconds." }
	end
	local site, distance = nearestSite(data, position, stats)
	if not site then
		return { ok = false, error = "No signal in range. Move closer to a site marker." }
	end

	lastScan[player.UserId] = stamp
	data.battery = battery - stats.batteryCost
	data.batteryAt = os.time()
	site.claimedBy = player.UserId
	site.claimExpiry = os.time() + Balance.Scan.claimSeconds

	data.stats.scans = data.stats.scans + 1
	PlayerData.MarkDirty(player)

	local siteDef = SiteTypes.get(site.type)
	ContractService.track(player, { kind = "survey", amount = 1 })
	TutorialService.advance(player, "scan")

	local familyPreview = nil
	if stats.flags.siteFamilyPreview then
		local Relics = require(ReplicatedStorage.DataDefinitions.Relics)
		local regionDef = Regions.get(data.region)
		local pool = Relics.byRegion[data.region] or {}
		local familyCounts = {}
		for _, relic in ipairs(pool) do
			familyCounts[relic.family] = (familyCounts[relic.family] or 0) + 1
		end
		local names = {}
		for family in pairs(familyCounts) do
			table.insert(names, family)
		end
		if #names > 0 then
			table.sort(names)
			familyPreview = names[(site.id:byte() % #names) + 1]
		end
	end

	PlayerData.PushState(player)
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
				familyPreview = familyPreview,
			},
			battery = math.floor(data.battery + 0.5),
			claimSeconds = Balance.Scan.claimSeconds,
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
