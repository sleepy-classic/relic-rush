--!nocheck
-- StationKit: one real structure per outpost station, built from parts with
-- real materials. Each design has a body, a screen or lit panel, a light and a
-- silhouette that reads from 30 studs away. Every model stays under 120 parts.
local BuildKit = require(script.Parent.BuildKit)
local WorldPalette = require(script.Parent.WorldPalette)

local StationKit = {}

local function p(parent, name, size, cframe, key, options)
	return BuildKit.part(parent, name, size, cframe, key, options)
end

local function screen(parent, size, cframe, text, color)
	local panel = p(parent, "Screen", size, cframe, "MetalDark")
	BuildKit.signFace(panel, Enum.NormalId.Front, text, {
		color = color or WorldPalette.Teal,
		font = Enum.Font.Code,
	})
	return panel
end

local function pad(parent, base)
	p(parent, "Pad", Vector3.new(12, 0.6, 12), base * CFrame.new(0, 0.3, 0), "StoneDark")
	p(parent, "PadLip", Vector3.new(12.8, 0.3, 12.8), base * CFrame.new(0, 0.15, 0), "Slate")
end

local function research_lab(parent, base, level, accent)
	pad(parent, base)
	p(parent, "Base", Vector3.new(9.4, 1.4, 9.4), base * CFrame.new(0, 1.3, 0), "WoodDark")
	p(parent, "BaseTrim", Vector3.new(9.8, 0.3, 9.8), base * CFrame.new(0, 2.05, 0), "Copper", { reflectance = 0.2 })
	local dome = BuildKit.ball(parent, "Dome", Vector3.new(9, 7.4, 9), base * CFrame.new(0, 3.6, 0), "Metal", { reflectance = 0.15 })
	dome.CanCollide = true
	p(parent, "Door", Vector3.new(2.6, 3.4, 0.4), base * CFrame.new(0, 2.3, 4.7), "MetalDark", { reflectance = 0.1 })
	p(parent, "DoorLamp", Vector3.new(0.9, 0.3, 0.3), base * CFrame.new(0, 4.25, 4.85), "NeonTeal")
	for side = -1, 1, 2 do
		p(parent, "Window", Vector3.new(0.3, 1.1, 2.6), base * CFrame.new(side * 4.6, 3, 0), "Glass", {
			transparency = 0.45,
			reflectance = 0.1,
		})
	end
	local mast = p(parent, "AntennaMast", Vector3.new(0.4, 8.6, 0.4), base * CFrame.new(2.6, 7.2, -1.4), "Metal", { reflectance = 0.2 })
	mast.CanCollide = false
	local dish = BuildKit.cylinder(parent, "Dish", Vector3.new(0.5, 4.6, 4.6), base * CFrame.new(2.6, 11.4, -1.4) * CFrame.Angles(0, math.rad(90), math.rad(24)), "Metal", {
		reflectance = 0.2,
	})
	dish.CanCollide = false
	-- The client turns this slowly. One small motion per running machine.
	dish:SetAttribute("MachineMotion", "gear")
	p(parent, "DishLamp", Vector3.new(0.5, 0.8, 0.8), base * CFrame.new(2.6, 11.9, -1.4), "NeonTeal")
	local console = p(parent, "Console", Vector3.new(3, 1.8, 1.4), base * CFrame.new(-2.4, 2.2, 3.4), "Metal", { reflectance = 0.1 })
	screen(console, Vector3.new(2.4, 1.1, 0.2), base * CFrame.new(-2.4, 2.4, 4.15), "LAB", WorldPalette.Teal)
	if level >= 2 then
		p(parent, "AuxBench", Vector3.new(2.4, 1.2, 1.4), base * CFrame.new(-3.4, 1.2, -3.6), "WoodPlanks")
		p(parent, "AuxVial", Vector3.new(0.6, 1.2, 0.6), base * CFrame.new(-3.4, 2.4, -3.6), "NeonTeal")
	end
	if level >= 3 then
		local dishB = BuildKit.cylinder(parent, "DishB", Vector3.new(0.4, 3, 3), base * CFrame.new(-2.9, 8.4, -2.4) * CFrame.Angles(0, math.rad(90), math.rad(-30)), "Metal", {
			reflectance = 0.2,
		})
		dishB.CanCollide = false
	end
	if level >= 4 then
		local ring = BuildKit.cylinder(parent, "DomeRing", Vector3.new(0.5, 9.6, 9.6), base * CFrame.new(0, 3.1, 0), "NeonTeal")
		ring.CanCollide = false
	end
	BuildKit.light(dome, WorldPalette.Teal, 0.9, 20)
	BuildKit.labelAnchor(parent, "StationLabel", base * CFrame.new(0, 12.6, 0), "Research Lab", "Level " .. level, "station", 20)
end

local function appraisal_desk(parent, base, level, accent)
	pad(parent, base)
	p(parent, "Counter", Vector3.new(9, 3.2, 3.6), base * CFrame.new(0, 2.2, 0), "Wood")
	p(parent, "CounterTop", Vector3.new(9.6, 0.3, 4.2), base * CFrame.new(0, 3.95, 0), "Slate")
	p(parent, "CounterInlay", Vector3.new(8.2, 0.12, 2.8), base * CFrame.new(0, 4.1, 0), "Cloth", { canCollide = false })
	p(parent, "BackShelf", Vector3.new(9, 3.6, 0.6), base * CFrame.new(0, 4.2, -2.6), "WoodDark")
	p(parent, "ShelfTop", Vector3.new(9.4, 0.3, 1.4), base * CFrame.new(0, 6, -2.4), "WoodPlanks")
	for index = -1, 1 do
		p(parent, "Relic", Vector3.new(1, 1, 1), base * CFrame.new(index * 2.4, 6.7, -2.4), index == 0 and "NeonAmber" or "NeonTeal")
	end
	-- Magnifier lamp.
	local lampBase = BuildKit.cylinder(parent, "LampBase", Vector3.new(0.4, 1.2, 1.2), base * CFrame.new(2.8, 4.2, 0.4) * CFrame.Angles(0, 0, math.rad(90)), "Metal", {
		reflectance = 0.2,
	})
	lampBase.CanCollide = false
	p(parent, "LampArm", Vector3.new(0.24, 2.6, 0.24), base * CFrame.new(2.8, 5.4, 0.4) * CFrame.Angles(math.rad(-18), 0, 0), "Metal", { reflectance = 0.2 })
	local lens = BuildKit.cylinder(parent, "Lens", Vector3.new(0.3, 1.5, 1.5), base * CFrame.new(2.8, 6.55, 0.75) * CFrame.Angles(0, math.rad(90), math.rad(70)), "NeonAmber")
	lens.CanCollide = false
	lens:SetAttribute("MachineMotion", "pulse")
	BuildKit.light(lens, WorldPalette.WarmWhite, 1.4, 22)
	p(parent, "Register", Vector3.new(1.9, 1.4, 1.5), base * CFrame.new(-2.8, 4.8, 0), "MetalDark", { reflectance = 0.1 })
	screen(parent, Vector3.new(1.3, 0.7, 0.2), base * CFrame.new(-2.8, 5, 0.85), "$", WorldPalette.Amber)
	for index = -1, 1, 2 do
		BuildKit.cylinder(parent, "StoolSeat", Vector3.new(0.4, 1.4, 1.4), base * CFrame.new(index * 2.8, 2.6, 3.2), "WoodPlanks")
		p(parent, "StoolLeg", Vector3.new(0.3, 2.2, 0.3), base * CFrame.new(index * 2.8, 1.5, 3.2), "MetalDark")
	end
	local board = p(parent, "AppraisalSign", Vector3.new(6, 1.3, 0.3), base * CFrame.new(0, 7.6, -2.4), "WoodDark")
	BuildKit.signFace(board, Enum.NormalId.Front, "APPRAISAL", { color = WorldPalette.Amber })
	p(parent, "SignPostA", Vector3.new(0.3, 2, 0.3), base * CFrame.new(-2.4, 6.6, -2.4), "WoodDark")
	p(parent, "SignPostB", Vector3.new(0.3, 2, 0.3), base * CFrame.new(2.4, 6.6, -2.4), "WoodDark")
	if level >= 3 then
		p(parent, "Ledger", Vector3.new(1.1, 0.15, 0.8), base * CFrame.new(-0.6, 4.2, 1.2), "Cloth", { canCollide = false })
	end
	if level >= 4 then
		BuildKit.neonLamp(parent, "DeskLamp", Vector3.new(0.7, 0.7, 0.7), base * CFrame.new(0, 4.6, 0.2) * CFrame.Angles(math.rad(45), 0, math.rad(45)), WorldPalette.Amber)
	end
	BuildKit.labelAnchor(parent, "StationLabel", base * CFrame.new(0, 9.6, 0), "Appraisal Desk", "Level " .. level, "station", 20)
end

local function tool_workshop(parent, base, level, accent)
	pad(parent, base)
	p(parent, "Floor", Vector3.new(11, 0.3, 11), base * CFrame.new(0, 0.7, 0), "WoodPlanks")
	for _, leg in ipairs({ { -4, -1 }, { 4, -1 }, { -4, 1 }, { 4, 1 } }) do
		p(parent, "BenchLeg", Vector3.new(0.4, 2.4, 0.4), base * CFrame.new(leg[1], 2, leg[2] * 1.1), "MetalDark")
	end
	p(parent, "BenchTop", Vector3.new(9, 0.5, 3), base * CFrame.new(0, 3.35, 0), "Wood")
	p(parent, "Pegboard", Vector3.new(9, 4, 0.3), base * CFrame.new(0, 5.6, -1.5), "Timber")
	for index = -1, 1, 2 do
		p(parent, "Tool", Vector3.new(0.35, 1.8, 0.25), base * CFrame.new(index * 2.4, 5.6, -1.72), "Metal", { reflectance = 0.2 })
		p(parent, "ToolHead", Vector3.new(0.7, 0.5, 0.35), base * CFrame.new(index * 2.4, 6.55, -1.72), "MetalDark")
	end
	p(parent, "Vise", Vector3.new(1.2, 0.7, 1), base * CFrame.new(-3.2, 3.95, 0.2), "Metal", { reflectance = 0.2 })
	-- Grinder.
	p(parent, "GrinderBody", Vector3.new(2.2, 1.4, 1.6), base * CFrame.new(3.3, 4.3, 0), "MetalDark", { reflectance = 0.15 })
	local wheel = BuildKit.cylinder(parent, "GrindWheel", Vector3.new(0.6, 1.6, 1.6), base * CFrame.new(3.3, 5.3, 0.1) * CFrame.Angles(0, 0, math.rad(90)), "Stone", { canCollide = false })
	wheel.CanQuery = false
	local guard = p(parent, "GrinderGuard", Vector3.new(1.2, 0.3, 1.7), base * CFrame.new(3.3, 6.1, 0.1), "Metal")
	guard:SetAttribute("MachineMotion", "hammer")
	local roof = p(parent, "Awning", Vector3.new(10, 0.35, 7), base * CFrame.new(0, 7.6, -0.6) * CFrame.Angles(math.rad(-7), 0, 0), "WoodDark")
	roof.CanCollide = false
	for side = -1, 1, 2 do
		p(parent, "AwningPost", Vector3.new(0.4, 7.2, 0.4), base * CFrame.new(side * 4.6, 4.2, 2.4), "WoodDark")
	end
	p(parent, "Barrel", Vector3.new(1.8, 2.2, 1.8), base * CFrame.new(-4.6, 1.9, 3.6), "Wood", { shape = Enum.PartType.Cylinder })
	p(parent, "Crate", Vector3.new(1.8, 1.8, 1.8), base * CFrame.new(4.6, 1.7, 3.8), "WoodPlanks")
	if level >= 2 then
		p(parent, "ToolChest", Vector3.new(2.4, 1.4, 1.4), base * CFrame.new(0, 1.6, 4.2), "MetalDark", { reflectance = 0.1 })
	end
	if level >= 3 then
		p(parent, "Lamp", Vector3.new(0.6, 0.6, 0.6), base * CFrame.new(0, 7.2, 1.6), "NeonAmber")
		BuildKit.light(parent:FindFirstChild("Lamp"), WorldPalette.WarmWhite, 1, 16)
	else
		BuildKit.neonLamp(parent, "BenchLamp", Vector3.new(0.6, 0.6, 0.6), base * CFrame.new(0, 6.9, 0.4), WorldPalette.WarmWhite)
	end
	if level >= 4 then
		p(parent, "Anvil", Vector3.new(1.6, 1.2, 0.9), base * CFrame.new(-2, 1.4, -3.4), "MetalDark", { reflectance = 0.2 })
	end
	BuildKit.labelAnchor(parent, "StationLabel", base * CFrame.new(0, 8.8, 0), "Tool Workshop", "Level " .. level, "station", 20)
end

local function power_station(parent, base, level, accent)
	pad(parent, base)
	p(parent, "Foundation", Vector3.new(10, 0.8, 8), base * CFrame.new(0, 1, 0), "StoneDark")
	p(parent, "Generator", Vector3.new(8, 4, 5), base * CFrame.new(0, 3.4, -0.6), "Metal", { reflectance = 0.15 })
	for index = -1, 1 do
		p(parent, "Rib", Vector3.new(0.4, 4, 5.2), base * CFrame.new(index * 2.6, 3.4, -0.6), "MetalDark", { reflectance = 0.1 })
	end
	BuildKit.cylinder(parent, "Exhaust", Vector3.new(4.6, 1, 1), base * CFrame.new(-2.8, 7, -2.4) * CFrame.Angles(0, 0, math.rad(8)), "MetalDark")
	p(parent, "WarningStripe", Vector3.new(7.6, 0.4, 0.2), base * CFrame.new(0, 5.1, 1.92), "NeonAmber", { canCollide = false })
	-- Fan housing on the front face.
	local housing = BuildKit.cylinder(parent, "FanHousing", Vector3.new(1.2, 4.6, 4.6), base * CFrame.new(1.6, 3.4, 1.9) * CFrame.Angles(0, math.rad(90), 0), "MetalDark", { reflectance = 0.15 })
	housing.CanCollide = false
	local hub = BuildKit.cylinder(parent, "FanHub", Vector3.new(1.6, 0.8, 0.8), base * CFrame.new(1.6, 3.4, 2.4) * CFrame.Angles(0, math.rad(90), 0), "Metal")
	hub.CanCollide = false
	local blades = p(parent, "FanBlades", Vector3.new(0.2, 3.6, 0.7), base * CFrame.new(1.6, 3.4, 2.45), "MetalDark", {
		canCollide = false,
		canQuery = false,
	})
	blades:SetAttribute("MachineMotion", "gear")
	-- Cables to the platform edge.
	for index = 1, 3 do
		local cable = p(parent, "Cable", Vector3.new(0.3, 0.3, 5.4), base * CFrame.new(-3.4, 1.4 + index * 0.35, 3.2) * CFrame.Angles(math.rad(-12), math.rad(index * 12), 0), "MetalDark", {
			canCollide = false,
		})
		cable.CanQuery = false
	end
	local panel = p(parent, "ControlPanel", Vector3.new(2, 2.6, 0.7), base * CFrame.new(4.6, 2.6, 1.4), "MetalDark", { reflectance = 0.1 })
	screen(panel, Vector3.new(1.4, 0.9, 0.2), base * CFrame.new(4.6, 3.2, 1.8), "MW", WorldPalette.Amber)
	for index = 1, 3 do
		p(parent, "Cell", Vector3.new(0.7, 0.5, 0.5), base * CFrame.new(4.2 + (index - 1) * 0.6, 2.1, 1.8), index == 3 and "NeonAmber" or "NeonTeal")
	end
	if level >= 3 then
		p(parent, "Transformer", Vector3.new(2, 3.4, 2), base * CFrame.new(-4.8, 3, 1.8), "Metal", { reflectance = 0.15 })
		BuildKit.cylinder(parent, "Coil", Vector3.new(3, 1.6, 1.6), base * CFrame.new(-4.8, 5.2, 1.8), "Copper")
	end
	if level >= 4 then
		BuildKit.cylinder(parent, "CoilRing", Vector3.new(0.3, 8.8, 8.8), base * CFrame.new(0, 3.4, -0.6), "NeonAmber", { canCollide = false })
	end
	BuildKit.light(blades, Color3.fromRGB(255, 200, 130), 1.2, 20)
	BuildKit.labelAnchor(parent, "StationLabel", base * CFrame.new(0, 9, 0), "Power Station", "Level " .. level, "station", 20)
end

local function storage_vault(parent, base, level, accent)
	pad(parent, base)
	p(parent, "VaultBody", Vector3.new(10, 7, 9), base * CFrame.new(0, 4.1, -0.4), "Metal", { reflectance = 0.12 })
	p(parent, "VaultRoof", Vector3.new(10.8, 0.6, 9.8), base * CFrame.new(0, 7.9, -0.4), "Slate")
	p(parent, "DoorFrame", Vector3.new(6, 6.4, 0.8), base * CFrame.new(0, 4, 4.2), "StoneDark")
	for side = -1, 1, 2 do
		p(parent, "VaultDoor", Vector3.new(2.5, 5.8, 0.4), base * CFrame.new(side * 1.35, 3.9, 4.4), "MetalDark", { reflectance = 0.18 })
		p(parent, "Handle", Vector3.new(0.25, 1.4, 0.25), base * CFrame.new(side * 0.35, 3.9, 4.75), "Copper")
	end
	p(parent, "DoorStripe", Vector3.new(5.2, 0.35, 0.2), base * CFrame.new(0, 6.4, 4.65), "NeonAmber", { canCollide = false })
	local doorLamp = p(parent, "DoorLamp", Vector3.new(1.2, 0.4, 0.4), base * CFrame.new(0, 7.2, 4.4), "NeonAmber")
	doorLamp:SetAttribute("MachineMotion", "pulse")
	BuildKit.light(doorLamp, WorldPalette.WarmWhite, 1, 16)
	for index = 1, 2 do
		p(parent, "Crate", Vector3.new(2.2, 2.2, 2.2), base * CFrame.new(-4.2 + (index - 1) * 2.3, 1.6, 3.6), "WoodPlanks")
	end
	p(parent, "CrateTop", Vector3.new(2.2, 2.2, 2.2), base * CFrame.new(-4.2, 3.8, 3.6), "WoodPlanks")
	p(parent, "CrateSide", Vector3.new(2.2, 2.2, 2.2), base * CFrame.new(1.6, 1.6, 3.6), "WoodPlanks")
	p(parent, "BarrelA", Vector3.new(1.9, 2.4, 1.9), base * CFrame.new(4.8, 1.9, 3.4), "Wood", { shape = Enum.PartType.Cylinder })
	p(parent, "BarrelB", Vector3.new(1.9, 2.4, 1.9), base * CFrame.new(4.8, 1.9, 5.2), "Wood", { shape = Enum.PartType.Cylinder })
	if level >= 2 then
		p(parent, "LockBox", Vector3.new(1.4, 1, 1), base * CFrame.new(0, 8.9, -0.4), "MetalDark", { reflectance = 0.2 })
	end
	if level >= 3 then
		p(parent, "Vent", Vector3.new(3, 0.4, 3), base * CFrame.new(0, 8.2, -0.4), "MetalDark")
	end
	if level >= 4 then
		p(parent, "VaultSign", Vector3.new(5, 1.2, 0.3), base * CFrame.new(0, 8.6, 4.2), "WoodDark")
		BuildKit.signFace(parent:FindFirstChild("VaultSign"), Enum.NormalId.Front, "SECURE", { color = WorldPalette.Amber })
	end
	BuildKit.labelAnchor(parent, "StationLabel", base * CFrame.new(0, 10.2, 0), "Storage Vault", "Level " .. level, "station", 20)
end

local function museum_gallery(parent, base, level, accent)
	pad(parent, base)
	p(parent, "GalleryFloor", Vector3.new(12, 0.4, 12), base * CFrame.new(0, 0.8, 0), "Stone")
	for _, corner in ipairs({ { -5, -5 }, { 5, -5 }, { -5, 5 }, { 5, 5 } }) do
		p(parent, "Column", Vector3.new(1, 6.6, 1), base * CFrame.new(corner[1], 3.9, corner[2]), "Stone")
	end
	p(parent, "GalleryRoof", Vector3.new(12.6, 0.5, 12.6), base * CFrame.new(0, 7.4, 0), "Slate")
	p(parent, "BackWall", Vector3.new(11, 4.4, 0.5), base * CFrame.new(0, 3, -5.4), "WoodDark")
	local sign = p(parent, "MuseumSign", Vector3.new(6.4, 1.2, 0.3), base * CFrame.new(0, 5, -6.1), "WoodDark")
	BuildKit.signFace(sign, Enum.NormalId.Front, "MUSEUM", { color = WorldPalette.Amber })
	local relics = { "NeonTeal", "NeonAmber", "NeonTeal" }
	local colors = { WorldPalette.Teal, WorldPalette.Amber, Color3.fromRGB(226, 132, 168) }
	for index = -1, 1 do
		local x = index * 3.6
		p(parent, "Plinth", Vector3.new(2, 1.6, 2), base * CFrame.new(x, 1.8, 0.6), "StoneDark")
		p(parent, "PlinthTop", Vector3.new(2.3, 0.25, 2.3), base * CFrame.new(x, 2.7, 0.6), "Stone")
		p(parent, "Case", Vector3.new(1.7, 2.2, 1.7), base * CFrame.new(x, 3.95, 0.6), "Glass", {
			transparency = 0.5,
			reflectance = 0.1,
		})
		local relic = p(parent, "Relic", Vector3.new(0.75, 1.05, 0.75), base * CFrame.new(x, 3.5, 0.6) * CFrame.Angles(math.rad(18), math.rad(index * 30), 0), relics[index + 2])
		relic.Color = colors[index + 2]
		relic.CanCollide = false
	end
	local galleryLight = p(parent, "GalleryLamp", Vector3.new(2.4, 0.3, 0.6), base * CFrame.new(0, 7, 1.4), "NeonAmber")
	galleryLight:SetAttribute("MachineMotion", "pulse")
	BuildKit.light(galleryLight, WorldPalette.WarmWhite, 1.1, 20)
	if level >= 2 then
		p(parent, "Bench", Vector3.new(4, 0.4, 1.2), base * CFrame.new(0, 1.4, 4.2), "WoodPlanks")
		p(parent, "BenchLegA", Vector3.new(0.3, 1, 0.3), base * CFrame.new(-1.4, 0.9, 4.2), "MetalDark")
		p(parent, "BenchLegB", Vector3.new(0.3, 1, 0.3), base * CFrame.new(1.4, 0.9, 4.2), "MetalDark")
	end
	if level >= 3 then
		p(parent, "PlinthD", Vector3.new(1.6, 1.4, 1.6), base * CFrame.new(-5, 1.7, -3.4), "StoneDark")
		p(parent, "CaseD", Vector3.new(1.4, 1.8, 1.4), base * CFrame.new(-5, 3.2, -3.4), "Glass", { transparency = 0.5 })
	end
	if level >= 4 then
		p(parent, "Banner", Vector3.new(0.3, 4.4, 2.4), base * CFrame.new(5.6, 4, -0.4), "Cloth")
	end
	BuildKit.labelAnchor(parent, "StationLabel", base * CFrame.new(0, 9.4, 0), "Museum Gallery", "Level " .. level, "station", 20)
end

local function planning_room(parent, base, level, accent)
	pad(parent, base)
	p(parent, "RoomFloor", Vector3.new(11, 0.35, 10), base * CFrame.new(0, 0.75, 0), "WoodPlanks")
	p(parent, "BackWall", Vector3.new(11, 6, 0.4), base * CFrame.new(0, 3.8, -4.6), "Wood")
	for side = -1, 1, 2 do
		p(parent, "SideWall", Vector3.new(0.4, 6, 9), base * CFrame.new(side * 5.2, 3.8, 0), "Wood")
		p(parent, "RoofBeam", Vector3.new(0.5, 0.5, 10), base * CFrame.new(side * 4.2, 6.8, 0), "WoodDark")
	end
	p(parent, "Roof", Vector3.new(11.4, 0.35, 10.4), base * CFrame.new(0, 7, 0), "WoodDark")
	local board = p(parent, "MapBoard", Vector3.new(8, 4, 0.35), base * CFrame.new(0, 4.2, -4.3), "WoodDark")
	local map = p(parent, "Map", Vector3.new(7.2, 3.3, 0.12), base * CFrame.new(0, 4.2, -4.05), "Sandstone")
	map.CanCollide = false
	for index = -3, 3, 2 do
		p(parent, "Pin", Vector3.new(0.25, 0.25, 0.25), base * CFrame.new(index, 4.2 + (index % 4) * 0.35, -3.95), "NeonAmber")
	end
	local header = p(parent, "MapHeader", Vector3.new(5, 0.9, 0.25), base * CFrame.new(0, 6.4, -4.2), "WoodDark")
	BuildKit.signFace(header, Enum.NormalId.Front, "EXPEDITION", { color = WorldPalette.Teal })
	p(parent, "Table", Vector3.new(7, 0.4, 3.4), base * CFrame.new(0, 2.6, 0.6), "Wood")
	for _, leg in ipairs({ { -3, -1 }, { 3, -1 }, { -3, 1 }, { 3, 1 } }) do
		p(parent, "TableLeg", Vector3.new(0.4, 1.8, 0.4), base * CFrame.new(leg[1], 1.5, leg[2] + 0.6), "WoodDark")
	end
	p(parent, "Chart", Vector3.new(2.6, 0.1, 2), base * CFrame.new(0, 2.85, 0.6), "Cloth", { canCollide = false })
	local lantern = p(parent, "Lantern", Vector3.new(0.7, 1, 0.7), base * CFrame.new(2.4, 3.3, 0.6), "NeonAmber")
	lantern:SetAttribute("MachineMotion", "pulse")
	BuildKit.light(lantern, WorldPalette.WarmWhite, 1.3, 18)
	for side = -1, 1, 2 do
		p(parent, "ChairSeat", Vector3.new(1.5, 0.3, 1.5), base * CFrame.new(side * 2.2, 1.7, 3.2), "WoodPlanks")
		p(parent, "ChairBack", Vector3.new(1.5, 1.8, 0.25), base * CFrame.new(side * 2.2, 2.6, 3.95), "WoodPlanks")
		for _, offset in ipairs({ { -0.5, -0.5 }, { 0.5, -0.5 }, { -0.5, 0.5 }, { 0.5, 0.5 } }) do
			p(parent, "ChairLeg", Vector3.new(0.2, 1, 0.2), base * CFrame.new(side * 2.2 + offset[1], 1, 3.2 + offset[2]), "WoodDark")
		end
	end
	if level >= 3 then
		p(parent, "Shelf", Vector3.new(4, 0.3, 1), base * CFrame.new(-3.4, 4, -4), "WoodDark")
		p(parent, "Scroll", Vector3.new(0.9, 0.9, 0.9), base * CFrame.new(-3.9, 4.7, -4), "Sandstone")
	end
	if level >= 4 then
		p(parent, "GlobeStand", Vector3.new(0.3, 1.6, 0.3), base * CFrame.new(4.2, 2.4, -3.4), "MetalDark")
		BuildKit.ball(parent, "Globe", Vector3.new(1.6, 1.6, 1.6), base * CFrame.new(4.2, 3.6, -3.4), "Copper", { reflectance = 0.1 })
	end
	BuildKit.labelAnchor(parent, "StationLabel", base * CFrame.new(0, 8.6, 0), "Expedition Room", "Level " .. level, "station", 20)
end

local function transport_garage(parent, base, level, accent)
	pad(parent, base)
	p(parent, "GarageFloor", Vector3.new(12, 0.4, 12), base * CFrame.new(0, 0.8, 0), "Stone")
	for side = -1, 1, 2 do
		p(parent, "BayWall", Vector3.new(0.6, 6.4, 11), base * CFrame.new(side * 5.4, 4, 0), "Metal", { reflectance = 0.1 })
	end
	p(parent, "BackWall", Vector3.new(11.4, 6.4, 0.6), base * CFrame.new(0, 4, -5.4), "MetalDark", { reflectance = 0.12 })
	p(parent, "GarageRoof", Vector3.new(12.4, 0.5, 12.4), base * CFrame.new(0, 7.4, 0), "Slate")
	for index = -1, 1 do
		p(parent, "BayStripe", Vector3.new(3, 0.08, 0.5), base * CFrame.new(0, 1.05, index * 2.4), "NeonAmber", { canCollide = false })
	end
	p(parent, "LiftBase", Vector3.new(10, 0.5, 7), base * CFrame.new(0, 1.2, 0.4), "MetalDark")
	for _, spot in ipairs({ { -3.4, -2.4 }, { 3.4, -2.4 }, { -3.4, 3.2 }, { 3.4, 3.2 } }) do
		BuildKit.cylinder(parent, "LiftPiston", Vector3.new(1.6, 0.9, 0.9), base * CFrame.new(spot[1], 2.1, spot[2]), "Copper")
	end
	local lift = p(parent, "LiftPlatform", Vector3.new(9, 0.4, 6), base * CFrame.new(0, 3, 0.4), "Metal", { reflectance = 0.15 })
	lift:SetAttribute("MachineMotion", "hammer")
	p(parent, "Vehicle", Vector3.new(6, 2.2, 3.4), base * CFrame.new(0, 4.4, 0.4), "WoodDark", { reflectance = 0.05 })
	p(parent, "VehicleCab", Vector3.new(2.4, 1.4, 3.4), base * CFrame.new(-1.4, 5.6, 0.4), "Cloth")
	for _, wheel in ipairs({ { -2, -1.8 }, { 2, -1.8 }, { -2, 2.6 }, { 2, 2.6 } }) do
		BuildKit.cylinder(parent, "Wheel", Vector3.new(0.5, 1.6, 1.6), base * CFrame.new(wheel[1], 3.9, wheel[2]) * CFrame.Angles(0, 0, math.rad(90)), "MetalDark")
	end
	local sign = p(parent, "GarageSign", Vector3.new(6, 1.2, 0.3), base * CFrame.new(0, 6.6, 5.4), "WoodDark")
	BuildKit.signFace(sign, Enum.NormalId.Front, "GARAGE", { color = WorldPalette.Amber })
	p(parent, "ToolChest", Vector3.new(2, 1.4, 1.2), base * CFrame.new(3.8, 1.9, -3.6), "MetalDark", { reflectance = 0.1 })
	p(parent, "Barrel", Vector3.new(1.6, 2, 1.6), base * CFrame.new(-4, 1.7, -3.6), "Wood", { shape = Enum.PartType.Cylinder })
	if level >= 2 then
		p(parent, "BayLamp", Vector3.new(1.6, 0.4, 0.4), base * CFrame.new(0, 7, 2.6), "NeonAmber")
		BuildKit.light(parent:FindFirstChild("BayLamp"), WorldPalette.WarmWhite, 1, 18)
	end
	if level >= 3 then
		p(parent, "TyreRack", Vector3.new(0.6, 3, 2.6), base * CFrame.new(-5, 3, -2.4), "MetalDark")
	end
	if level >= 4 then
		p(parent, "Winch", Vector3.new(1.2, 1.2, 1.2), base * CFrame.new(0, 7.9, -3.4), "Metal", { reflectance = 0.2 })
	end
	BuildKit.labelAnchor(parent, "StationLabel", base * CFrame.new(0, 9.2, 0), "Transport Garage", "Level " .. level, "station", 20)
end

local builders = {
	research_lab = research_lab,
	appraisal_desk = appraisal_desk,
	tool_workshop = tool_workshop,
	power_station = power_station,
	storage_vault = storage_vault,
	museum_gallery = museum_gallery,
	planning_room = planning_room,
	transport_garage = transport_garage,
}

function StationKit.Build(parent, def, level, baseCFrame)
	local model = Instance.new("Model")
	model.Name = "Station_" .. def.id
	model.Parent = parent
	local build = builders[def.id]
	if build then
		build(model, baseCFrame, level or 1, def.color)
	else
		pad(model, baseCFrame)
	end
	model.PrimaryPart = model:FindFirstChild("Pad")
	return model
end

return StationKit
