--!nocheck
-- RelicService: server-only relic generation. Rarity, relic identity, quality
-- and condition are all decided here. The client only ever sees the result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Relics = require(ReplicatedStorage.DataDefinitions.Relics)
local Rarities = require(ReplicatedStorage.DataDefinitions.Rarities)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)
local Regions = require(ReplicatedStorage.Config.Regions)
local Balance = require(ReplicatedStorage.Config.Balance)
local Util = require(ReplicatedStorage.Shared.Util)
local RelicRoll = require(ReplicatedStorage.Shared.RelicRoll)

local RelicService = {}
local random = Random.new()

function RelicService.generate(data, site, bonusQuality, stabilityBonus)
	local region = Regions.get(data.region or "meadowlands")
	local weights = (region and region.rarityWeights) or { standard = 10000 }
	local luck = data.derivedLuck or 0
	local rarityId = RelicRoll.rollRarity(random, weights, luck)
	local def, usedRarity = RelicRoll.pickDefinition(random, data.region or "meadowlands", site.type, rarityId)
	local siteDef = SiteTypes.get(site.type)
	local quality = RelicRoll.rollQuality(random, site.type, bonusQuality)
	local condition = RelicRoll.rollCondition(random, stabilityBonus)

	local record = {
		uid = Util.uid("r"),
		id = def.id,
		rarity = usedRarity,
		quality = quality,
		condition = condition,
		siteType = site.type,
		region = data.region or "meadowlands",
		foundAt = os.time(),
		locked = false,
	}
	return record, def, siteDef
end

function RelicService.addToInventory(data, record)
	data.relics[record.uid] = record
	table.insert(data.inventory, record.uid)
	return record.uid
end

function RelicService.removeFromInventory(data, uid)
	for index, candidate in ipairs(data.inventory) do
		if candidate == uid then
			table.remove(data.inventory, index)
			return true
		end
	end
	return false
end

function RelicService.inventoryCount(data)
	return #data.inventory
end

-- Discovery records power the catalogue: totals, best quality, favourites.
function RelicService.recordDiscovery(data, def, record)
	local entry = data.discovered[def.id]
	if not entry then
		entry = {
			count = 0,
			bestQuality = 0,
			bestCondition = 0,
			firstAt = record.foundAt,
			lastAt = record.foundAt,
			favourite = false,
		}
		data.discovered[def.id] = entry
	end
	entry.count = entry.count + 1
	entry.bestQuality = math.max(entry.bestQuality, record.quality)
	entry.bestCondition = math.max(entry.bestCondition, record.condition)
	entry.lastAt = record.foundAt
	return entry
end

function RelicService.marketValue(record)
	return 0
end

return RelicService
