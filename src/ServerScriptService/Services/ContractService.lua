--!nocheck
-- ContractService: three active field contracts, offer rotation, progress and
-- one-time reward claims.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Config.Contracts)
local Balance = require(ReplicatedStorage.Config.Balance)
local ContractBoard = require(ReplicatedStorage.Shared.ContractBoard)
local ContractProgress = require(ReplicatedStorage.Shared.ContractProgress)
local PlayerData = require(script.Parent.PlayerDataService)
local GoalService = require(script.Parent.GoalService)

local ContractService = {}

local TEMPLATE_IDS = {}
for _, template in ipairs(Contracts.templates) do
	table.insert(TEMPLATE_IDS, template.id)
end

local function templateById(id)
	return Contracts.get(id)
end

local function todayBoard()
	return ContractBoard.forDay(ContractBoard.day(os.time()), TEMPLATE_IDS, Balance.Contracts.offers)
end

-- The board is the same for everyone in the server. Your offers are today's
-- board minus the contracts you already hold, so two players can accept the
-- same contract and track it separately.
local function refreshOffers(data)
	local active = {}
	for _, slot in ipairs(data.contracts.slots) do
		if slot.templateId then
			active[slot.templateId] = true
		end
	end
	local board = todayBoard()
	local offers = {}
	for _, id in ipairs(board) do
		if not active[id] then
			table.insert(offers, id)
		end
	end
	data.contracts.boardDay = ContractBoard.day(os.time())
	data.contracts.board = board
	data.contracts.offers = offers
end

function ContractService.ensureOffers(data)
	if type(data.contracts.offers) ~= "table" then
		data.contracts.offers = {}
	end
	if type(data.contracts.slots) ~= "table" then
		data.contracts.slots = {}
	end
	refreshOffers(data)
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
	table.insert(data.contracts.slots, {
		templateId = templateId,
		progress = 0,
		claimed = false,
	})
	refreshOffers(data)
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
	refreshOffers(data)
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
	refreshOffers(data)
	PlayerData.GrantCash(player, cash)
	PlayerData.GrantResearch(player, template.reward.research)
	GoalService.track(player, { kind = "contract", amount = 1 })
	PlayerData.Toast(player, string.format("%s complete: +$%d, +%d research.", template.title, cash, template.reward.research), "success")
	PlayerData.Touch(player)
	return { ok = true, data = { cash = cash, research = template.reward.research } }
end

function ContractService.track(player, event)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local changed, completed = ContractProgress.apply(data.contracts.slots, templateById, event)
	for _, template in ipairs(completed) do
		PlayerData.Toast(player, "Contract ready to claim: " .. template.title, "success")
	end
	if changed > 0 then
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
