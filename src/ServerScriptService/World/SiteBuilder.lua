--!nocheck
-- SiteBuilder: part-only models for the seven site types. Each type has a
-- different silhouette so players can read the ground at a glance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)

local SiteBuilder = {}

local function newPart(parent, name, size, cframe, color, material)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = material or Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = false
	instance.CanQuery = false
	instance.CastShadow = false
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	instance.Parent = parent
	return instance
end

local builders = {}

builders.surface = function(model, base, accent, dark)
	local rot = CFrame.Angles(0, math.rad(18), 0)
	newPart(model, "Slab", Vector3.new(7, 1, 5), base * rot, dark, Enum.Material.Rock)
	newPart(model, "Shard", Vector3.new(2, 2.4, 2), (base * rot) * CFrame.new(1.4, 1.4, 0.4), accent, Enum.Material.SmoothPlastic)
	newPart(model, "Pebble", Vector3.new(1.4, 1.1, 1.6), (base * rot) * CFrame.new(-2, 0.9, 1.1), dark, Enum.Material.Rock)
end

builders.buried = function(model, base, accent, dark)
	local rot = CFrame.Angles(0, math.rad(-24), 0)
	newPart(model, "Mound", Vector3.new(9, 2.2, 7), base * rot, dark, Enum.Material.Ground)
	newPart(model, "StoneA", Vector3.new(2, 1.6, 2), (base * rot) * CFrame.new(2.6, 1.2, 1.8), dark, Enum.Material.Rock)
	newPart(model, "Marker", Vector3.new(0.4, 4.5, 0.4), (base * rot) * CFrame.new(-3.2, 2.3, -1.8), accent, Enum.Material.Neon)
end

builders.structure = function(model, base, accent, dark)
	local rot = CFrame.Angles(0, math.rad(34), 0)
	newPart(model, "Floor", Vector3.new(11, 0.8, 11), base * rot, dark, Enum.Material.Slate)
	newPart(model, "PillarA", Vector3.new(1.6, 7, 1.6), (base * rot) * CFrame.new(-3.6, 3.6, -3.6), accent, Enum.Material.Concrete)
	newPart(model, "PillarB", Vector3.new(1.6, 5, 1.6), (base * rot) * CFrame.new(3.6, 2.6, -3.2), accent, Enum.Material.Concrete)
	newPart(model, "Lintel", Vector3.new(8, 1.2, 1.4), (base * rot) * CFrame.new(0.2, 7.2, -3.4), dark, Enum.Material.Concrete)
	newPart(model, "Chunk", Vector3.new(2.6, 1.4, 2.2), (base * rot) * CFrame.new(2.2, 0.9, 3.4), dark, Enum.Material.Concrete)
end

builders.crystal = function(model, base, accent, dark)
	local rot = CFrame.Angles(0, math.rad(-12), 0)
	newPart(model, "Seam", Vector3.new(8, 0.6, 6), base * rot, dark, Enum.Material.Basalt)
	newPart(model, "SpikeA", Vector3.new(1.4, 6.5, 1.4), (base * rot) * CFrame.Angles(0, 0, math.rad(12)), accent, Enum.Material.Neon)
	newPart(model, "SpikeB", Vector3.new(1.1, 4.6, 1.1), (base * rot) * CFrame.new(2.2, 2.3, 0.8) * CFrame.Angles(math.rad(9), 0, math.rad(-18)), accent, Enum.Material.Neon)
	newPart(model, "SpikeC", Vector3.new(0.9, 3.4, 0.9), (base * rot) * CFrame.new(-2.1, 1.7, -1.2) * CFrame.Angles(0, math.rad(20), math.rad(22)), accent, Enum.Material.Neon)
end

builders.fossil = function(model, base, accent, dark)
	local rot = CFrame.Angles(0, math.rad(6), 0)
	newPart(model, "LayerA", Vector3.new(10, 0.5, 8), base * rot, dark, Enum.Material.Sandstone)
	newPart(model, "LayerB", Vector3.new(9, 0.5, 7), (base * rot) * CFrame.new(0.4, 0.5, -0.4), accent, Enum.Material.Sandstone)
	newPart(model, "Rib", Vector3.new(6, 0.7, 0.8), (base * rot) * CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(28), 0), dark, Enum.Material.Limestone)
	newPart(model, "RibB", Vector3.new(4.4, 0.7, 0.7), (base * rot) * CFrame.new(0.8, 1.1, 1.6) * CFrame.Angles(0, math.rad(-16), 0), dark, Enum.Material.Limestone)
end

builders.cache = function(model, base, accent, dark)
	local rot = CFrame.Angles(0, math.rad(-8), 0)
	newPart(model, "Crate", Vector3.new(4.6, 3.4, 4.6), (base * rot) * CFrame.new(0, 1.7, 0), accent, Enum.Material.Metal)
	newPart(model, "Lid", Vector3.new(5, 0.5, 5), (base * rot) * CFrame.new(0.3, 3.6, 0.2) * CFrame.Angles(0, 0, math.rad(9)), dark, Enum.Material.Metal)
	newPart(model, "Panel", Vector3.new(3, 0.3, 2), (base * rot) * CFrame.new(-3.6, 0.4, 3.2) * CFrame.Angles(0, math.rad(24), 0), dark, Enum.Material.Metal)
end

builders.anomaly = function(model, base, accent, dark)
	local rot = CFrame.Angles(0, math.rad(0), 0)
	newPart(model, "Ring", Vector3.new(7, 0.4, 7), base * rot, dark, Enum.Material.Slate)
	newPart(model, "Core", Vector3.new(1.6, 1.6, 1.6), (base * rot) * CFrame.new(0, 4.2, 0) * CFrame.Angles(math.rad(20), math.rad(30), 0), accent, Enum.Material.Neon)
	newPart(model, "ShardA", Vector3.new(0.8, 2.6, 0.8), (base * rot) * CFrame.new(-2.4, 1.4, 1.2) * CFrame.Angles(0, 0, math.rad(16)), accent, Enum.Material.Neon)
	newPart(model, "ShardB", Vector3.new(0.8, 2.1, 0.8), (base * rot) * CFrame.new(2.2, 1.2, -1.4) * CFrame.Angles(0, 0, math.rad(-14)), accent, Enum.Material.Neon)
end

function SiteBuilder.Build(site, parent)
	local def = SiteTypes.get(site.type)
	local model = Instance.new("Model")
	model.Name = site.id
	model.Parent = parent

	local baseCFrame = CFrame.new(site.position)
	local accent = def and def.color or Color3.fromRGB(240, 180, 90)
	local dark = Color3.fromRGB(78, 82, 88)
	builders[site.type](model, baseCFrame, accent, dark)

	-- Low stone base ring so the model does not float over uneven ground.
	local ring = Instance.new("Part")
	ring.Name = "Base"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.6, 9, 9)
	ring.CFrame = baseCFrame * CFrame.Angles(0, 0, math.rad(90)) * CFrame.new(0, -0.4, 0)
	ring.Color = Color3.fromRGB(96, 100, 104)
	ring.Material = Enum.Material.Slate
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = model

	local beacon = Instance.new("Part")
	beacon.Name = "Beacon"
	beacon.Size = Vector3.new(0.6, 0.6, 0.6)
	beacon.CFrame = baseCFrame * CFrame.new(0, 9, 0)
	beacon.Color = accent
	beacon.Material = Enum.Material.Neon
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.Parent = model

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Tag"
	billboard.Size = UDim2.fromOffset(180, 40)
	billboard.StudsOffset = Vector3.new(0, 11, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 140
	billboard.Parent = beacon

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Arcade
	label.TextSize = 15
	label.TextColor3 = accent
	label.TextStrokeTransparency = 0.4
	label.Text = def and def.name or site.type
	label.Parent = billboard

	model.PrimaryPart = beacon
	return model
end

function SiteBuilder.Refresh(site)
	local model = site.model
	if not model then
		return
	end
	local beacon = model:FindFirstChild("Beacon")
	if beacon then
		beacon.Transparency = site.active and 0 or 1
	end
	local tag = beacon and beacon:FindFirstChild("Tag")
	local label = tag and tag:FindFirstChildWhichIsA("TextLabel")
	if label then
		if site.active then
			local def = SiteTypes.get(site.type)
			label.Text = def and def.name or site.type
			label.TextColor3 = def and def.color or Color3.fromRGB(240, 180, 90)
		else
			label.Text = "Worked out"
			label.TextColor3 = Color3.fromRGB(150, 150, 150)
		end
	end
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") and child.Name ~= "Base" then
			child.Transparency = site.active and 0 or 0.65
		end
	end
end

return SiteBuilder
