--!nocheck
-- OutpostBuilder: builds the player's personal plot and station models from
-- parts only. Eight plots sit in a ring around the shared outpost.
-- Plot index is derived from UserId so a returning player keeps the same plot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outpost = require(ReplicatedStorage.Config.Outpost)
local PlayerData = require(script.Parent.Parent.Services.PlayerDataService)

local OutpostBuilder = {}
local plots = {} -- [userId] = Model

local PLOT_RADIUS = 92
local PLOT_COUNT = 8

local function part(parent, name, size, cframe, color, material, shape)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = material or Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = true
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		instance.Shape = shape
	end
	instance.Parent = parent
	return instance
end

function OutpostBuilder.PlotIndex(userId)
	return (math.abs(userId) % PLOT_COUNT) + 1
end

function OutpostBuilder.PlotCFrame(userId)
	local index = OutpostBuilder.PlotIndex(userId)
	local angle = math.rad((index - 1) * (360 / PLOT_COUNT))
	local x = math.cos(angle) * PLOT_RADIUS
	local z = math.sin(angle) * PLOT_RADIUS
	return CFrame.new(x, 0, z) * CFrame.Angles(0, -angle, 0)
end

local function label(part, text, color)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(220, 44)
	billboard.StudsOffset = Vector3.new(0, 7, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 120
	billboard.Parent = part

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.Arcade
	textLabel.TextSize = 14
	textLabel.TextColor3 = color
	textLabel.TextStrokeTransparency = 0.45
	textLabel.Text = text
	textLabel.Parent = billboard
	return textLabel
end

local function buildStation(plot, def, level, offset)
	local station = Instance.new("Model")
	station.Name = "Station_" .. def.id
	station.Parent = plot

	local base = CFrame.new(offset) * CFrame.Angles(0, math.rad(offset.X * 1.6), 0)
	part(station, "Pad", Vector3.new(9, 0.6, 9), base * CFrame.new(0, 0.3, 0), Color3.fromRGB(46, 53, 62), Enum.Material.Slate)
	local height = 2.2 + level * 1.5
	local tower = part(station, "Tower", Vector3.new(4.4, height, 4.4), base * CFrame.new(0, height / 2 + 0.6, 0), def.color, Enum.Material.SmoothPlastic)
	local accent = part(station, "Lamp", Vector3.new(2.2, 0.5, 2.2), base * CFrame.new(0, height + 0.9, 0), def.color, Enum.Material.Neon)
	accent.CanCollide = false
	part(station, "Trim", Vector3.new(5.2, 0.35, 5.2), base * CFrame.new(0, 1.4, 0), Color3.fromRGB(30, 35, 42), Enum.Material.Metal)
	local tag = label(accent, string.format("%s  Lv%d", def.name, level), def.color)
	station.PrimaryPart = tower
	return station, tag
end

function OutpostBuilder.Build(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	OutpostBuilder.Clear(player)
	local model = Instance.new("Model")
	model.Name = "Plot_" .. player.UserId
	model.Parent = game:GetService("Workspace").OutpostTemplates
	plots[player.UserId] = model

	local plotCFrame = OutpostBuilder.PlotCFrame(player.UserId)
	part(model, "Floor", Vector3.new(30, 1, 30), plotCFrame * CFrame.new(0, 0.5, 0), Color3.fromRGB(58, 66, 76), Enum.Material.Slate)
	part(model, "Frame", Vector3.new(31, 0.4, 31), plotCFrame * CFrame.new(0, 1.1, 0), Color3.fromRGB(38, 45, 54), Enum.Material.Metal)
	local signPost = part(model, "SignPost", Vector3.new(12, 0.8, 0.8), plotCFrame * CFrame.new(0, 3, -14), Color3.fromRGB(32, 38, 46), Enum.Material.Metal)
	signPost.CanCollide = false
	label(signPost, player.DisplayName .. "'s Outpost", Color3.fromRGB(242, 166, 59))

	local index = 0
	for _, id in ipairs(Outpost.order) do
		local def = Outpost.get(id)
		local level = data.outpost.stations[id] or 1
		local column = index % 3
		local row = math.floor(index / 3)
		local offset = Vector3.new((column - 1) * 9.5, 0, (row - 1) * 9.5)
		buildStation(model, def, level, offset)
		index = index + 1
	end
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
	-- Find the station's slot so the rebuilt model lands in the same place.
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
	local column = (slot - 1) % 3
	local row = math.floor((slot - 1) / 3)
	local level = data.outpost.stations[stationId] or 1
	buildStation(model, def, level, Vector3.new((column - 1) * 9.5, 0, (row - 1) * 9.5))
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
