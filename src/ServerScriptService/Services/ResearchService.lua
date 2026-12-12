--!nocheck
-- ResearchService: spends research points on permanent knowledge.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Research = require(ReplicatedStorage.Config.Research)
local Stats = require(ReplicatedStorage.Shared.Stats)
local PlayerData = require(script.Parent.PlayerDataService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local TutorialService = require(script.Parent.TutorialService)

local ResearchService = {}

local function purchase(player, payload)
	local data = PlayerData.Get(player)
	if not data then
		return { ok = false, error = "Profile not ready." }
	end
	local node = Research.get(payload.id)
	if not node then
		return { ok = false, error = "Unknown research project." }
	end
	if data.research.completed[node.id] then
		return { ok = false, error = "Already completed." }
	end
	if not Research.requirementsMet(node, data.research.completed) then
		local names = {}
		for _, id in ipairs(node.requires or {}) do
			local required = Research.get(id)
			if required and not data.research.completed[id] then
				table.insert(names, required.name)
			end
		end
		return { ok = false, error = "Requires: " .. table.concat(names, ", ") }
	end
	if data.researchPoints < node.cost then
		return { ok = false, error = string.format("Not enough research (%d needed).", node.cost) }
	end
	data.researchPoints = data.researchPoints - node.cost
	data.research.completed[node.id] = true
	PlayerData.MarkDirty(player)
	ObjectiveService.track(player, { kind = "research" })
	TutorialService.advance(player, "research")
	local stats = Stats.compute(data)
	PlayerData.PushState(player)
	PlayerData.Toast(player, node.name .. " researched.", "success")
	return { ok = true, data = { stats = stats, researchPoints = data.researchPoints } }
end

function ResearchService.Handle(player, action, payload)
	if action == "Research" then
		return purchase(player, payload)
	end
	return { ok = false, error = "Unknown research action." }
end

return ResearchService
