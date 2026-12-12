--!nocheck
-- TravelHub: five labelled transport pads at the outpost. Each pad shows the
-- region name, the cash cost and the equipment and research it needs before a
-- player travels. The prompt calls the server; nothing travels on the client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Regions = require(ReplicatedStorage.Config.Regions)
local Equipment = require(ReplicatedStorage.Config.Equipment)
local Research = require(ReplicatedStorage.Config.Research)

local TravelHub = {}
local handler = nil

local function part(parent, name, size, cframe, color, material, collide)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = material or Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = collide ~= false
	instance.CanQuery = collide ~= false
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = parent
	return instance
end

local function label(host, text, color, distance)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(280, 58)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = distance or 260
	gui.Parent = host
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.Arcade
	textLabel.TextSize = 13
	textLabel.TextColor3 = color
	textLabel.TextStrokeTransparency = 0.45
	textLabel.Text = text
	textLabel.Parent = gui
	return textLabel
end

function TravelHub.SetHandler(fn)
	handler = fn
end

local function requirementText(def)
	if not def.unlock then
		return "OPEN"
	end
	local parts = {}
	if def.unlock.cash and def.unlock.cash > 0 then
		table.insert(parts, "$" .. string.format("%d", def.unlock.cash))
	end
	if def.unlock.equipment then
		local gear = Equipment.get(def.unlock.equipment)
		table.insert(parts, "Needs " .. (gear and gear.name or def.unlock.equipment))
	end
	if def.unlock.research then
		local node = Research.get(def.unlock.research)
		table.insert(parts, "Research: " .. (node and node.name or def.unlock.research))
	end
	return table.concat(parts, " · ")
end

function TravelHub.Build()
	local folder = Workspace:FindFirstChild("TravelHub")
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "TravelHub"
	folder.Parent = Workspace

	local padIds = {}
	for _, regionId in ipairs(Regions.order) do
		if regionId ~= "meadowlands" then
			table.insert(padIds, regionId)
		end
	end

	local count = #padIds
	for index, regionId in ipairs(padIds) do
		local def = Regions.get(regionId)
		local x = (index - (count + 1) / 2) * 20
		local base = CFrame.new(x, 0, 56)
		part(folder, "Pad_" .. regionId, Vector3.new(13, 1, 13), base * CFrame.new(0, 0.5, 0), def.palette.base, Enum.Material.Metal)
		part(folder, "PadTrim_" .. regionId, Vector3.new(14, 0.3, 14), base * CFrame.new(0, 1.1, 0), def.palette.accent, Enum.Material.Neon, false)
		part(folder, "PostA_" .. regionId, Vector3.new(1.2, 11, 1.2), base * CFrame.new(-5.6, 5.5, 0), def.palette.dark, Enum.Material.Metal)
		part(folder, "PostB_" .. regionId, Vector3.new(1.2, 11, 1.2), base * CFrame.new(5.6, 5.5, 0), def.palette.dark, Enum.Material.Metal)
		local beam = part(folder, "Beam_" .. regionId, Vector3.new(12, 1.2, 1.2), base * CFrame.new(0, 11, 0), def.palette.accent, Enum.Material.Neon, false)
		label(beam, string.upper(def.name) .. "\n" .. requirementText(def), def.palette.glow, 300)

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Travel"
		prompt.ObjectText = def.name
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = beam
		prompt.Triggered:Connect(function(player)
			if handler then
				handler(player, regionId)
			end
		end)
	end

	local sign = part(folder, "HubSign", Vector3.new(22, 7, 1), CFrame.new(0, 6, 68), Color3.fromRGB(28, 34, 41), Enum.Material.Metal, false)
	label(sign, "TRANSPORT PADS\nPICK A REGION", Color3.fromRGB(242, 166, 59), 320)
	return folder
end

return TravelHub
