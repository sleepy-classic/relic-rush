--!nocheck
-- OutpostBuilder: builds the player's personal plot as a real place. A stone
-- platform with a jointed cobble floor, a low brick wall with a cap course and
-- pillars, a gate arch over the entry, and the relic machine area at the back:
-- a stone dais under an iron gantry with a big warm glowing machine that reads
-- against the sky. Crates, barrels, rope, banners and rubble fill the edges.
-- Labels are invisible anchors; the client draws one BillboardGui per station.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outpost = require(ReplicatedStorage.Config.Outpost)
local PlayerData = require(script.Parent.Parent.Services.PlayerDataService)
local PlotService = require(script.Parent.Parent.Services.PlotService)
local Layout = require(script.Parent.OutpostLayout)
local BuildKit = require(script.Parent.BuildKit)
local WorldPalette = require(script.Parent.WorldPalette)
local DetailKit = require(script.Parent.DetailKit)
local StationKit = require(script.Parent.StationKit)

local OutpostBuilder = {}
local plots = {} -- [userId] = Model

local TOP = Layout.PlotTop
local SPACING = Layout.StationSpacing
local HALF = Layout.PlotSize * 0.5 - 1.6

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

-- A low brick wall with a real cap course, run along the plot edge.
local function plotWall(model, plotCFrame, name, x, z, length, yaw)
	local cframe = plotCFrame * CFrame.new(x, TOP, z)
	if yaw then
		cframe = cframe * CFrame.Angles(0, yaw, 0)
	end
	DetailKit.wall(model, name, cframe, length, 1.2, 0.9, {
		key = "Brick",
		color = WorldPalette.BrickPale,
		bays = math.max(2, math.floor(length / 7)),
	})
end

local function buildPerimeter(model, plotCFrame, displayName)
	plotWall(model, plotCFrame, "PlotWallBack", 0, -HALF, HALF * 2, nil)
	plotWall(model, plotCFrame, "PlotWallLeft", -HALF, 0, HALF * 2 - 1, math.rad(90))
	plotWall(model, plotCFrame, "PlotWallRight", HALF, 0, HALF * 2 - 1, math.rad(90))
	plotWall(model, plotCFrame, "PlotWallFrontLeft", -14.2, HALF, 16.4, nil)
	plotWall(model, plotCFrame, "PlotWallFrontRight", 14.2, HALF, 16.4, nil)

	-- Pillars on the corners, the wall middles and the gate jambs.
	local pillars = {
		{ -HALF, -HALF }, { HALF, -HALF }, { -HALF, HALF }, { HALF, HALF },
		{ -HALF, 0 }, { HALF, 0 }, { 0, -HALF },
		{ -6, HALF }, { 6, HALF },
	}
	for index, spot in ipairs(pillars) do
		DetailKit.pillar(model, "PlotPillar" .. index, plotCFrame, spot[1], spot[2], 2.2, {
			width = 1.2,
			key = "Brick",
			color = WorldPalette.Brick,
			lift = TOP,
			finial = index > 4,
			finialColor = WorldPalette.Amber,
		})
		-- A small iron lantern on the four corner pillars.
		if index <= 4 then
			local capY = TOP + 3.82
			p(model, "PlotLanternBody", Vector3.new(0.9, 1.1, 0.9), plotCFrame * CFrame.new(spot[1], capY, spot[2]), "Iron")
			p(model, "PlotLanternGlass", Vector3.new(0.7, 0.8, 0.7), plotCFrame * CFrame.new(spot[1], capY + 0.05, spot[2]), "NeonAmber", {
				canCollide = false,
				castShadow = false,
			})
		end
	end

	-- Gate arch over the front entry, with the plot name hanging under it.
	DetailKit.arch(model, "PlotGate", plotCFrame * CFrame.new(0, TOP, 0), 0, HALF, 9, 8.2, {
		depth = 2,
		key = "Brick",
		color = WorldPalette.Brick,
		thickness = 1,
		segments = 7,
		lantern = false,
	})
	local sign = p(model, "PlotSign", Vector3.new(6.4, 1.7, 0.35), plotCFrame * CFrame.new(0, TOP + 5.5, HALF - 0.2) * CFrame.Angles(0, math.rad(180), 0), "WoodDark")
	BuildKit.signFace(sign, Enum.NormalId.Front, (displayName or "Your") .. "'s Outpost", {
		color = WorldPalette.Amber,
		font = Enum.Font.GothamBold,
	})
	p(model, "PlotSignFrame", Vector3.new(7, 2.1, 0.25), plotCFrame * CFrame.new(0, TOP + 5.5, HALF - 0.42), "Timber", {
		canCollide = false,
	})
	for side = -1, 1, 2 do
		p(model, "PlotSignHanger", Vector3.new(0.18, 1.6, 0.18), plotCFrame * CFrame.new(side * 2.4, TOP + 7, HALF - 0.2), "Iron", {
			canCollide = false,
		})
	end
end

-- The hero shot of every plot: the relic machine under its gantry.
local function buildRelicMachine(model, plotCFrame)
	local base = plotCFrame * CFrame.new(0, TOP, -18)
	-- Stone dais, two tiers, with a contact shadow.
	p(model, "MachineDaisLow", Vector3.new(15, 0.6, 11), base * CFrame.new(0, 0.3, 0), "StoneDark")
	p(model, "MachineDais", Vector3.new(12.6, 0.6, 8.6), base * CFrame.new(0, 0.9, 0), "Stone")
	p(model, "MachineDaisCap", Vector3.new(13, 0.16, 9), base * CFrame.new(0, 1.26, 0), "CobbleLight", {
		canCollide = false,
	})
	DetailKit.shadow(model, "MachineShadow", base * CFrame.new(0, 1.24, 0), Vector3.new(14, 1, 10))

	-- Iron gantry arch over the machine.
	DetailKit.arch(model, "MachineGantry", base * CFrame.new(0, 1.3, 0), 0, 0, 10.4, 8.4, {
		depth = 1.5,
		key = "Iron",
		thickness = 1,
		segments = 7,
		lantern = false,
	})
	for side = -1, 1, 2 do
		p(model, "GantryFoot", Vector3.new(2.8, 0.5, 2.8), base * CFrame.new(side * 5.2, 1.55, 0), "Slate")
	end

	-- Cast-iron machine: drum, body, ribs, dome, gears, pipes and stacks.
	p(model, "MachineDrum", Vector3.new(1.2, 7.4, 7.4), base * CFrame.new(0, 2.0, 0) * CFrame.Angles(0, 0, math.rad(90)), "MetalDark", {
		reflectance = 0.18,
	})
	BuildKit.cylinder(model, "MachineBody", Vector3.new(6, 5.8, 5.8), base * CFrame.new(0, 5.4, 0) * CFrame.Angles(0, 0, math.rad(90)), "Metal", {
		reflectance = 0.15,
	})
	BuildKit.ball(model, "MachineDome", Vector3.new(5.6, 3, 5.6), base * CFrame.new(0, 8.4, 0), "MetalDark", {
		reflectance = 0.18,
	})
	for index = 1, 4 do
		local angle = index * math.pi * 0.5 + 0.6
		p(model, "MachineRib", Vector3.new(0.45, 5.4, 0.45), base * CFrame.new(math.cos(angle) * 2.9, 5.4, math.sin(angle) * 2.9), "Iron", {
			canCollide = false,
			reflectance = 0.15,
		})
	end
	-- The glowing core, in a glass sleeve.
	local core = BuildKit.ball(model, "MachineCore", Vector3.new(2.6, 3.2, 2.6), base * CFrame.new(0, 5.6, 0), "NeonAmber", {
		canCollide = false,
	})
	core.Color = Color3.fromRGB(255, 190, 104)
	BuildKit.light(core, WorldPalette.WarmWhite, 2.4, 30, false)
	BuildKit.ball(model, "MachineSleeve", Vector3.new(3.8, 4.4, 3.8), base * CFrame.new(0, 5.6, 0), "Glass", {
		transparency = 0.7,
		canCollide = false,
	})
	-- Two gear wheels on the flanks and one flywheel at the back.
	for side = -1, 1, 2 do
		BuildKit.cylinder(model, "MachineGear", Vector3.new(0.7, 3.4, 3.4), base * CFrame.new(side * 3.3, 4.6, 0) * CFrame.Angles(0, math.rad(90), 0), "Iron", {
			canCollide = false,
			reflectance = 0.2,
		})
		BuildKit.cylinder(model, "MachineGearHub", Vector3.new(0.9, 0.9, 0.9), base * CFrame.new(side * 3.6, 4.6, 0) * CFrame.Angles(0, math.rad(90), 0), "Copper", {
			canCollide = false,
		})
	end
	BuildKit.cylinder(model, "Flywheel", Vector3.new(0.6, 5.6, 5.6), base * CFrame.new(0, 5.2, -3.4) * CFrame.Angles(0, 0, math.rad(90)), "MetalDark", {
		canCollide = false,
		reflectance = 0.15,
	})
	-- Pipes down the back and two exhaust stacks.
	for index = 1, 3 do
		BuildKit.cylinder(model, "MachinePipe", Vector3.new(5.4, 0.5, 0.5), base * CFrame.new(-2 + index * 1, 3, -2.6) * CFrame.Angles(0, 0, math.rad(90)), "Copper", {
			reflectance = 0.2,
		})
	end
	for side = -1, 1, 2 do
		BuildKit.cylinder(model, "MachineStack", Vector3.new(4.4, 1, 1), base * CFrame.new(side * 1.8, 9.6, -1.4) * CFrame.Angles(0, 0, math.rad(90)), "MetalDark", {
			reflectance = 0.15,
		})
		BuildKit.cylinder(model, "MachineStackTip", Vector3.new(0.5, 1.3, 1.3), base * CFrame.new(side * 1.8, 11.9, -1.4) * CFrame.Angles(0, 0, math.rad(90)), "NeonAmber", {
			canCollide = false,
			castShadow = false,
		})
	end
	p(model, "MachinePlaque", Vector3.new(3.6, 0.9, 0.25), base * CFrame.new(0, 2.9, 3.75), "WoodDark")
	BuildKit.signFace(model:FindFirstChild("MachinePlaque"), Enum.NormalId.Front, "RELIC PRESS", { color = WorldPalette.Amber })
	-- Cool rim light so the warm machine separates from the sky.
	local rim = p(model, "MachineRimLight", Vector3.new(0.3, 0.3, 0.3), base * CFrame.new(0, 9.4, -4), "NeonTeal", {
		canCollide = false,
		castShadow = false,
	})
	rim.Transparency = 1
	BuildKit.light(rim, Color3.fromRGB(128, 170, 255), 1.5, 28, false)
end

local function buildDressing(model, plotCFrame)
	local base = plotCFrame * CFrame.new(0, TOP, 0)
	DetailKit.crateStack(model, base, 18.6, 15.4, 2, 31)
	DetailKit.crate(model, base * CFrame.new(-18.4, 0, 16.2) * CFrame.Angles(0, 0.4, 0), 1.9)
	DetailKit.barrel(model, base * CFrame.new(-19.6, 0, 12.6), 1.8)
	DetailKit.barrel(model, base * CFrame.new(-17.4, 0, 10.8), 1.6, { color = Color3.fromRGB(120, 92, 64) })
	DetailKit.rope(model, base * CFrame.new(16.6, 0, 9.6), 1.3)
	DetailKit.rubble(model, "PlotRubble", base, 20.2, 6.2, 37, { count = 4, radius = 4, key = "Rock", color = WorldPalette.StoneDark })
	DetailKit.rubble(model, "PlotRubble", base, -20.4, -8.6, 39, { count = 4, radius = 4, key = "Rock", color = WorldPalette.StoneDark })

	-- Banners on the back wall, either side of the machine.
	DetailKit.banner(model, "PlotBannerL", base, -9.4, -21.2, TOP + 0.4, 2.6, {
		height = 6.4,
		color = WorldPalette.Amber,
	})
	DetailKit.banner(model, "PlotBannerR", base, 9.4, -21.2, TOP + 0.4, 2.6, {
		height = 6.4,
		color = WorldPalette.BrickDark,
	})
end

local function buildPlatform(model, plotCFrame)
	-- A deep skirt buries the platform into the terrain, so it never floats.
	p(model, "PlotSkirt", Vector3.new(52, 5, 52), plotCFrame * CFrame.new(0, -1.4, 0), "StoneDark", { canQuery = false })
	p(model, "PlotTier", Vector3.new(50, 0.8, 50), plotCFrame * CFrame.new(0, 0.6, 0), "Stone")
	p(model, "PlotTierCap", Vector3.new(50.6, 0.16, 50.6), plotCFrame * CFrame.new(0, 1.08, 0), "CobbleLight", {
		canCollide = false,
	})
	p(model, "PlotFloor", Vector3.new(46, 0.6, 46), plotCFrame * CFrame.new(0, TOP - 0.3, 0), "Cobblestone")

	-- Jointed cobble paving over the middle of the plot.
	DetailKit.paving(model, plotCFrame, {
		x = 0,
		z = 2,
		width = 40,
		depth = 32,
		y = TOP + 0.16,
		slabX = 4,
		slabZ = 3.2,
		joint = 0.26,
		seed = 61,
		colors = { WorldPalette.Cobble, WorldPalette.CobbleLight, WorldPalette.Stone },
	})
	-- Kerbed walkway from the gate to the paving.
	for index = 1, 4 do
		p(model, "PlotPath", Vector3.new(4.2, 0.14, 1.8), plotCFrame * CFrame.new(0, TOP + 0.17, 18.4 + index * 1.9), "Cobblestone", {
			canQuery = false,
		})
	end
	for side = -1, 1, 2 do
		DetailKit.kerb(model, "PathKerb", plotCFrame, side * 2.6, 22.4, 4.4, TOP + 0.16, { height = 0.34, width = 0.5 })
	end
end

local function buildStation(model, def, level, index, plotCFrame)
	local offset = slotOffset(index)
	local station = StationKit.Build(model, def, level, plotCFrame * CFrame.new(offset.X, TOP, offset.Z))
	return station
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
	buildPlatform(model, plotCFrame)
	buildPerimeter(model, plotCFrame, player.DisplayName)
	buildRelicMachine(model, plotCFrame)
	buildDressing(model, plotCFrame)

	local slot = 0
	for _, id in ipairs(Outpost.order) do
		local def = Outpost.get(id)
		local level = data.outpost.stations[id] or 1
		slot = slot + 1
		if def then
			buildStation(model, def, level, slot, plotCFrame)
		end
	end

	-- Machine motion is drawn on the client (Controllers/Effects) on one shared
	-- tick, so the server sends no per-frame part updates.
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
