--!nocheck
-- OutpostBuilder: builds the player's personal plot. The plot is a raised
-- stone platform with a stepped edge, a lamp at each corner and eight real
-- station structures from StationKit. Labels are invisible anchors; the
-- client draws one BillboardGui per station, only when the player is close.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Outpost = require(ReplicatedStorage.Config.Outpost)
local PlayerData = require(script.Parent.Parent.Services.PlayerDataService)
local PlotService = require(script.Parent.Parent.Services.PlotService)
local Layout = require(script.Parent.OutpostLayout)
local BuildKit = require(script.Parent.BuildKit)
local StationKit = require(script.Parent.StationKit)

local OutpostBuilder = {}
local plots = {} -- [userId] = Model
local spinning = false

local TOP = Layout.PlotTop
local SPACING = Layout.StationSpacing

local function p(parent, name, size, cframe, key, options)
	return BuildKit.part(parent, name, size, cframe, key, options)
end

function OutpostBuilder.PlotIndex(userId)
	return PlotService.IndexFor(userId)
end

function OutpostBuilder.PlotCFrame(userId)
	local index = PlotService.IndexFor(userId)
	return index and Layout.PlotCFrameAt(index) or nil
end

local function slotOffset(index)
	local column = (index - 1) % 3 - 1
	local row = math.floor((index - 1) / 3) - 1
	return Vector3.new(column * SPACING, 0, row * SPACING)
end

local function buildPlatform(model, plotCFrame, displayName)
	-- A deep skirt buries the platform into the terrain, so it never floats.
	p(model, "PlotSkirt", Vector3.new(52, 5, 52), plotCFrame * CFrame.new(0, -1.4, 0), "StoneDark", { canQuery = false })
	p(model, "PlotTier", Vector3.new(50, 0.8, 50), plotCFrame * CFrame.new(0, 0.6, 0), "Stone")
	p(model, "PlotFloor", Vector3.new(46, 0.6, 46), plotCFrame * CFrame.new(0, TOP - 0.3, 0), "Gravel")
	for _, side in ipairs({ { 0, 23.4, 47 }, { 0, -23.4, 47 } }) do
		p(model, "PlotLip", Vector3.new(side[3], 0.7, 1.2), plotCFrame * CFrame.new(side[1], TOP + 0.1, side[2]), "StoneDark")
	end
	for _, side in ipairs({ { 23.4, 0 }, { -23.4, 0 } }) do
		p(model, "PlotLipSide", Vector3.new(1.2, 0.7, 47), plotCFrame * CFrame.new(side[1], TOP + 0.1, side[2]), "StoneDark")
	end

	-- Gravel patches and the walkway from the plot edge to the middle.
	for index, spot in ipairs({ { -18, 16 }, { 18, 16 }, { -18, -16 } }) do
		p(model, "PlotGravel", Vector3.new(8, 0.08, 6), plotCFrame * CFrame.new(spot[1], TOP + 0.05, spot[2]) * CFrame.Angles(0, math.rad(index * 23), 0), "Dirt", {
			canCollide = false,
			canQuery = false,
		})
	end
	for index = 1, 5 do
		p(model, "PlotPath", Vector3.new(4, 0.12, 1.9), plotCFrame * CFrame.new(0, TOP + 0.07, 20 - index * 3.2), "Path", { canQuery = false })
	end

	-- Lamps and planters give the plot depth at arm's length.
	for index, spot in ipairs({ { -20, 20 }, { 20, 20 }, { -20, -20 }, { 20, -20 } }) do
		p(model, "PlotLampBase", Vector3.new(2, 0.6, 2), plotCFrame * CFrame.new(spot[1], TOP + 0.3, spot[2]), "StoneDark")
		p(model, "PlotLampPost", Vector3.new(0.4, 6.4, 0.4), plotCFrame * CFrame.new(spot[1], TOP + 3.8, spot[2]), "Metal", { reflectance = 0.15 })
		local head = p(model, "PlotLampHead", Vector3.new(0.9, 1.2, 0.9), plotCFrame * CFrame.new(spot[1], TOP + 7.2, spot[2]), "NeonAmber")
		head.CanCollide = false
	end
	for _, spot in ipairs({ { -20, 4 }, { 20, 4 }, { -20, -6 }, { 20, -6 } }) do
		p(model, "PlotPlanter", Vector3.new(3.4, 1.1, 3.4), plotCFrame * CFrame.new(spot[1], TOP + 0.55, spot[2]), "Stone")
		p(model, "PlotSoil", Vector3.new(2.8, 0.2, 2.8), plotCFrame * CFrame.new(spot[1], TOP + 1.15, spot[2]), "Dirt", { canCollide = false })
		BuildKit.ball(model, "PlotShrub", Vector3.new(2.6, 1.9, 2.6), plotCFrame * CFrame.new(spot[1], TOP + 1.9, spot[2]), "GrassDark", { canCollide = false })
	end

	-- Banner in the middle of the plot.
	p(model, "BannerPost", Vector3.new(0.7, 8, 0.7), plotCFrame * CFrame.new(0, TOP + 4, 0), "Timber")
	local board = p(model, "PlotSign", Vector3.new(8, 2, 0.35), plotCFrame * CFrame.new(0, TOP + 8, 0), "WoodDark")
	BuildKit.signFace(board, Enum.NormalId.Front, (displayName or "Your") .. "'s Outpost", {
		color = Color3.fromRGB(242, 168, 74),
		font = Enum.Font.GothamBold,
	})
	p(model, "BannerCap", Vector3.new(8.6, 0.4, 0.9), plotCFrame * CFrame.new(0, TOP + 9.2, 0) * CFrame.Angles(math.rad(-8), 0, 0), "Slate")
end

local function buildStation(model, def, level, index, plotCFrame)
	local offset = slotOffset(index)
	local station = StationKit.Build(model, def, level, plotCFrame * CFrame.new(offset.X, TOP, offset.Z))
	return station
end

local function cleanupFans()
	for index = #StationKit.Fans, 1, -1 do
		local fan = StationKit.Fans[index]
		if not fan.part or not fan.part.Parent then
			table.remove(StationKit.Fans, index)
		end
	end
end

local function startFans()
	if spinning then
		return
	end
	spinning = true
	RunService.Heartbeat:Connect(function(delta)
		cleanupFans()
		for _, fan in ipairs(StationKit.Fans) do
			local part = fan.part
			if part and part.Parent then
				part.CFrame = part.CFrame * CFrame.Angles(0, 0, delta * fan.speed)
			end
		end
	end)
end

function OutpostBuilder.Build(player)
	local data = PlayerData.Get(player)
	local index = PlotService.IndexFor(player.UserId)
	if not data or not index then
		return
	end
	OutpostBuilder.Clear(player)

	local model = Instance.new("Model")
	model.Name = "Plot_" .. player.UserId
	model.Parent = game:GetService("Workspace").OutpostTemplates
	plots[player.UserId] = model

	local plotCFrame = Layout.PlotCFrameAt(index)
	buildPlatform(model, plotCFrame, player.DisplayName)

	local index = 0
	for _, id in ipairs(Outpost.order) do
		local def = Outpost.get(id)
		local level = data.outpost.stations[id] or 1
		index = index + 1
		if def then
			buildStation(model, def, level, index, plotCFrame)
		end
	end

	-- Supply crates beside the workshop slot.
	for crate = 1, 3 do
		p(model, "Crate", Vector3.new(2.2, 2.2, 2.2), plotCFrame * CFrame.new(-3.2 + crate * 1.1, TOP + 1.1, 21.4), "WoodPlanks")
	end
	p(model, "Barrel", Vector3.new(2, 2, 2), plotCFrame * CFrame.new(6.6, TOP + 1, 21.4) * CFrame.Angles(0, 0, math.rad(90)), "Wood")

	startFans()
end

function OutpostBuilder.Refresh(player, stationId)
	local data = PlayerData.Get(player)
	local model = plots[player.UserId]
	if not data or not model then
		return
	end
	local existing = model:FindFirstChild("Station_" .. stationId)
	local def = Outpost.get(stationId)
	if not def then
		return
	end
	if not PlotService.IsOwner(player, PlotService.IndexFor(player.UserId)) then
		return
	end
	local slot = 1
	for index, id in ipairs(Outpost.order) do
		if id == stationId then
			slot = index
			break
		end
	end
	if existing then
		existing:Destroy()
	end
	local level = data.outpost.stations[stationId] or 1
	buildStation(model, def, level, slot, Layout.PlotCFrameAt(PlotService.IndexFor(player.UserId)))
end

function OutpostBuilder.Clear(player)
	local model = plots[player.UserId]
	if model then
		model:Destroy()
		plots[player.UserId] = nil
	end
end

function OutpostBuilder.Start()
	PlayerData.Ready:Connect(function(player)
		task.defer(function()
			if player.Parent then
				OutpostBuilder.Build(player)
			end
		end)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		OutpostBuilder.Clear(player)
	end)
end

return OutpostBuilder
