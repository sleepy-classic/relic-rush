--!nocheck
-- PlotService: who owns which personal plot on this server. Claims are made
-- when a player joins and released when they leave; nothing on the client can
-- change them. A player never edits another player's plot.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Config.Balance)
local Layout = require(script.Parent.Parent.World.OutpostLayout)
local PlotOwnership = require(ReplicatedStorage.Shared.PlotOwnership)

local PlotService = {}
local state = PlotOwnership.new(Layout.PlotCount)

function PlotService.IndexFor(userId)
	return PlotOwnership.indexOf(state, userId)
end

function PlotService.OwnerOf(index)
	return PlotOwnership.owner(state, index)
end

function PlotService.IsOwner(player, index)
	if not player or not player.Parent then
		return false
	end
	return PlotOwnership.canEdit(state, player.UserId, index)
end

function PlotService.Used()
	return PlotOwnership.used(state)
end

function PlotService.Max()
	return Balance.Players.max
end

local function claim(player)
	local index = PlotOwnership.claim(state, player.UserId)
	if not index then
		player:Kick("The outpost plots are full. Rejoin in a moment.")
	end
end

function PlotService.Start()
	Players.PlayerAdded:Connect(claim)
	for _, player in ipairs(Players:GetPlayers()) do
		claim(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		PlotOwnership.release(state, player.UserId)
	end)
end

return PlotService
