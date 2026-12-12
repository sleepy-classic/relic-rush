--!nocheck
-- BuildKit: small part factory shared by every world builder. One place for
-- anchoring, surfaces and shadows so no builder adds a floating default part.
local WorldPalette = require(script.Parent.WorldPalette)

local BuildKit = {}

function BuildKit.part(parent, name, size, cframe, paletteKey, options)
	local palette = WorldPalette.get(paletteKey)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = palette.Color
	instance.Material = palette.Material
	instance.Anchored = true
	instance.CanCollide = true
	instance.CastShadow = true
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	options = options or {}
	if options.shape then
		instance.Shape = options.shape
	end
	if options.reflectance then
		instance.Reflectance = options.reflectance
	end
	if options.transparency then
		instance.Transparency = options.transparency
	end
	if options.canCollide ~= nil then
		instance.CanCollide = options.canCollide
	end
	if options.canQuery ~= nil then
		instance.CanQuery = options.canQuery
	end
	if options.castShadow ~= nil then
		instance.CastShadow = options.castShadow
	end
	instance.Parent = parent
	return instance
end

function BuildKit.cylinder(parent, name, size, cframe, paletteKey, options)
	local part = BuildKit.part(parent, name, size, cframe, paletteKey, options)
	part.Shape = Enum.PartType.Cylinder
	return part
end

function BuildKit.ball(parent, name, size, cframe, paletteKey, options)
	local part = BuildKit.part(parent, name, size, cframe, paletteKey, options)
	part.Shape = Enum.PartType.Ball
	return part
end

function BuildKit.wedge(parent, name, size, cframe, paletteKey, options)
	local part = BuildKit.part(parent, name, size, cframe, paletteKey, options)
	part.Shape = Enum.PartType.Wedge
	return part
end

-- A lamp that actually lights its footprint. Kept to warm, small range lights
-- so the total stays well under the PointLight budget.
function BuildKit.light(part, color, brightness, range, shadows)
	local light = Instance.new("PointLight")
	light.Color = color or Color3.fromRGB(255, 214, 160)
	light.Brightness = brightness or 1.2
	light.Range = range or 18
	light.Shadows = shadows == true
	light.Parent = part
	return light
end

function BuildKit.neonLamp(parent, name, size, cframe, color, options)
	options = options or {}
	local lamp = BuildKit.part(parent, name, size, cframe, options.palette or "NeonAmber", {
		canCollide = false,
		shape = options.shape,
	})
	lamp.Color = color or lamp.Color
	lamp.Material = options.material or Enum.Material.Neon
	BuildKit.light(lamp, color, options.brightness or 1.1, options.range or 16, false)
	return lamp
end

-- Text on a board that stands in the world. This replaces the flat labels that
-- used to float in the air.
function BuildKit.signFace(part, face, text, options)
	options = options or {}
	local surface = Instance.new("SurfaceGui")
	surface.Name = "SignFace"
	surface.Face = face or Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 40
	surface.LightInfluence = 0.35
	surface.AlwaysOnTop = false
	surface.Parent = part

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = options.font or Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = options.color or Color3.fromRGB(242, 168, 74)
	label.TextStrokeTransparency = 0.6
	label.Text = text
	label.Parent = surface

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = label
	return label
end

-- An invisible anchor that the client turns into one BillboardGui.
function BuildKit.labelAnchor(parent, name, cframe, title, detail, kind, distance)
	local anchor = BuildKit.part(parent, name, Vector3.new(0.4, 0.4, 0.4), cframe, "Metal", {
		canCollide = false,
		canQuery = false,
		castShadow = false,
		transparency = 1,
	})
	anchor:SetAttribute("WorldLabel", true)
	anchor:SetAttribute("LabelTitle", title)
	anchor:SetAttribute("LabelDetail", detail or "")
	anchor:SetAttribute("LabelKind", kind or "station")
	anchor:SetAttribute("LabelDistance", distance or 20)
	return anchor
end

return BuildKit
