--!nocheck
-- ContractService: three active field contracts, offer rotation, progress and
-- one-time reward claims.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Config.Contracts)
local Balance = require(ReplicatedStorage.Config.Balance)
local PlayerData = require(script.Parent.PlayerDataService)

local ContractService = {}
local random = Random.new()

local function templateById(id)
	return Contracts.get(id)
end

local function fillOffers(data, force)
	local offers = data.contracts.offers
	local active = {}
	for _, slot in ipairs(data.contracts.slots) do
		if slot.templateId then
			active[slot.templateId] = true
		end
	end
	if force then
		offers = {}
	end
	local used = {}
	for _, id in ipairs(offers) do
		used[id] = true
	end
	if not force then
		for _, id in ipairs(offers) do
			active[id] = true
		end
	end
	-- Regional contracts come first so the board matches the region visited.
	local pool = {}
	local localPool = {}
	for _, template in ipairs(Contracts.templates) do
		if not active[template.id] then
			if template.region == data.region then
				table.insert(localPool, template.id)
			else
				table.insert(pool, template.id)
			end
		end
	end
	for index = #localPool, 2, -1 do
		local other = random:NextInteger(1, index)
		localPool[index], localPool[other] = localPool[other], localPool[index]
	end
	for _, id in ipairs(localPool) do
		table.insert(pool, 1, id)
	end
	while #offers < Balance.Contracts.offers and #pool > 0 do
		local index = random:NextInteger(1, #pool)
		table.insert(offers, pool[index])
		table.remove(pool, index)
	end
	data.contracts.offers = offers
end

function ContractService.ensureOffers(data)
	if type(data.contracts.offers) ~= "table" then
		data.contracts.offers = {}
	end
	if #data.contracts.offers == 0 then
		fillOffers(data, false)
	end
end

function ContractService.accept(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	ContractService.ensureOffers(data)
	local templateId = payload.templateId
	if type(templateId) ~= "string" then
		return { ok = false, error = "Invalid contract." }
	end
	local template = templateById(templateId)
	if not template then
		return { ok = false, error = "Unknown contract." }
	end
	if #data.contracts.slots >= Contracts.maxActive then
		return { ok = false, error = "All three contract slots are full." }
	end
	local offerIndex = nil
	for index, id in ipairs(data.contracts.offers) do
		if id == templateId then
			offerIndex = index
			break
		end
	end
	if not offerIndex then
		return { ok = false, error = "That contract is no longer on offer." }
	end
	for _, slot in ipairs(data.contracts.slots) do
		if slot.templateId == templateId then
			return { ok = false, error = "You already have that contract." }
		end
	end
	table.remove(data.contracts.offers, offerIndex)
	table.insert(data.contracts.slots, {
		templateId = templateId,
		progress = 0,
		claimed = false,
	})
	fillOffers(data, false)
	PlayerData.Toast(player, "Contract accepted: " .. template.title, "info")
	PlayerData.Touch(player)
	return { ok = true }
end

function ContractService.abandon(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local index = tonumber(payload.index)
	if not index or index < 1 or index > #data.contracts.slots then
		return { ok = false, error = "Invalid slot." }
	end
	local stamp = os.time()
	if stamp - (data.contracts.lastAbandon or 0) < 20 then
		return { ok = false, error = "Wait a moment before abandoning another contract." }
	end
	data.contracts.lastAbandon = stamp
	table.remove(data.contracts.slots, index)
	fillOffers(data, false)
	PlayerData.Toast(player, "Contract abandoned.", "warn")
	PlayerData.Touch(player)
	return { ok = true }
end

function ContractService.claim(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local index = tonumber(payload.index)
	if not index or index < 1 or index > #data.contracts.slots then
		return { ok = false, error = "Invalid slot." }
	end
	local slot = data.contracts.slots[index]
	local template = templateById(slot.templateId)
	if not template then
		return { ok = false, error = "Contract data missing." }
	end
	if slot.claimed then
		return { ok = false, error = "This contract was already claimed." }
	end
	if slot.progress < template.target then
		return { ok = false, error = "Contract is not complete yet." }
	end
	slot.claimed = true
	local bonus = 1 + (data.derivedContractBonus or 0)
	local cash = math.floor(template.reward.cash * bonus + 0.5)
	data.contracts.completed = (data.contracts.completed or 0) + 1
	table.remove(data.contracts.slots, index)
	fillOffers(data, false)
	PlayerData.GrantCash(player, cash)
	PlayerData.GrantResearch(player, template.reward.research)
	PlayerData.Toast(player, string.format("%s complete: +$%d, +%d research.", template.title, cash, template.reward.research), "success")
	PlayerData.Touch(player)
	return { ok = true, data = { cash = cash, research = template.reward.research } }
end

local function matches(template, event, data)
	if template.region and event.region and event.region ~= template.region then
		return false
	end
	if template.kind == "survey" then
		return event.kind == "survey"
	elseif template.kind == "sell" then
		return event.kind == "sell"
	elseif template.kind == "family" then
		return event.kind == "relic" and event.family == template.filter.family
	elseif template.kind == "region" then
		return event.kind == "relic" and event.region == template.filter.region
	elseif template.kind == "quality" then
		return event.kind == "relic" and (event.quality or 0) >= (template.filter.quality or 0)
	elseif template.kind == "rarity" then
		return event.kind == "relic" and (event.rarityTier or 0) >= (template.filter.rarityTier or 1)
	elseif template.kind == "site" then
		return event.kind == "relic" and event.siteType == template.filter.siteType
	end
	return false
end

function ContractService.track(player, event)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local changed = false
	for _, slot in ipairs(data.contracts.slots) do
		local template = templateById(slot.templateId)
		if template and not slot.claimed and slot.progress < template.target then
			if matches(template, event, data) then
				local amount = event.amount or 1
				slot.progress = math.min(template.target, slot.progress + amount)
				changed = true
				if slot.progress >= template.target then
					PlayerData.Toast(player, "Contract ready to claim: " .. template.title, "success")
				end
			end
		end
	end
	if changed then
		PlayerData.MarkDirty(player)
	end
end

function ContractService.Start()
	PlayerData.Ready:Connect(function(player)
		local data = PlayerData.Get(player)
		if data then
			ContractService.ensureOffers(data)
			PlayerData.MarkDirty(player)
		end
	end)
end

function ContractService.Handle(player, action, payload)
	if action == "AcceptContract" then
		return ContractService.accept(player, payload)
	elseif action == "AbandonContract" then
		return ContractService.abandon(player, payload)
	elseif action == "ClaimContract" then
		return ContractService.claim(player, payload)
	end
	return { ok = false, error = "Unknown contract action." }
end

return ContractService
