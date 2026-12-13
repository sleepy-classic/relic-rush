--!nocheck
-- WorldPalette: one colour per material family. Every world builder takes its
-- colours from here so grass is the same grass everywhere and no part falls
-- back to the grey default.
local WorldPalette = {}

WorldPalette.Grass = Color3.fromRGB(104, 140, 82)
WorldPalette.GrassDark = Color3.fromRGB(84, 118, 70)
WorldPalette.GrassLight = Color3.fromRGB(126, 158, 92)
WorldPalette.Dirt = Color3.fromRGB(120, 98, 70)
WorldPalette.Sand = Color3.fromRGB(198, 176, 132)
WorldPalette.SandDark = Color3.fromRGB(172, 150, 110)
WorldPalette.Stone = Color3.fromRGB(138, 134, 126)
WorldPalette.StoneDark = Color3.fromRGB(102, 100, 96)
WorldPalette.Slate = Color3.fromRGB(72, 80, 88)
WorldPalette.Rock = Color3.fromRGB(118, 114, 108)
WorldPalette.Wood = Color3.fromRGB(124, 92, 62)
WorldPalette.WoodDark = Color3.fromRGB(94, 70, 48)
WorldPalette.WoodLight = Color3.fromRGB(158, 124, 84)
WorldPalette.Metal = Color3.fromRGB(118, 128, 140)
WorldPalette.MetalDark = Color3.fromRGB(74, 82, 92)
WorldPalette.Copper = Color3.fromRGB(176, 118, 78)
WorldPalette.Amber = Color3.fromRGB(242, 168, 74)
WorldPalette.Teal = Color3.fromRGB(72, 208, 196)
WorldPalette.WarmWhite = Color3.fromRGB(255, 236, 208)
WorldPalette.Glass = Color3.fromRGB(186, 214, 216)
WorldPalette.Cloth = Color3.fromRGB(150, 138, 116)
WorldPalette.Timber = Color3.fromRGB(108, 78, 52)
WorldPalette.Snow = Color3.fromRGB(232, 240, 248)
WorldPalette.Ice = Color3.fromRGB(186, 214, 232)
WorldPalette.Basalt = Color3.fromRGB(58, 54, 56)
WorldPalette.Concrete = Color3.fromRGB(150, 148, 142)
WorldPalette.Brick = Color3.fromRGB(150, 86, 68)
WorldPalette.BrickPale = Color3.fromRGB(186, 146, 118)
WorldPalette.BrickDark = Color3.fromRGB(110, 62, 52)
WorldPalette.Cobble = Color3.fromRGB(124, 122, 118)
WorldPalette.CobbleLight = Color3.fromRGB(162, 158, 150)
WorldPalette.Limestone = Color3.fromRGB(198, 190, 168)
WorldPalette.Mortar = Color3.fromRGB(184, 178, 166)
WorldPalette.Iron = Color3.fromRGB(96, 98, 104)

-- The material table. Builders pass one of these keys so a "Metal" part is
-- always the same material and colour.
WorldPalette.Materials = {
	Grass = { Material = Enum.Material.Grass, Color = WorldPalette.Grass },
	GrassDark = { Material = Enum.Material.Grass, Color = WorldPalette.GrassDark },
	GrassLight = { Material = Enum.Material.Grass, Color = WorldPalette.GrassLight },
	Dirt = { Material = Enum.Material.Ground, Color = WorldPalette.Dirt },
	Path = { Material = Enum.Material.Cobblestone, Color = WorldPalette.Sand },
	Gravel = { Material = Enum.Material.Ground, Color = WorldPalette.SandDark },
	Sandstone = { Material = Enum.Material.Sandstone, Color = WorldPalette.Sand },
	Stone = { Material = Enum.Material.Rock, Color = WorldPalette.Stone },
	StoneDark = { Material = Enum.Material.Slate, Color = WorldPalette.StoneDark },
	Slate = { Material = Enum.Material.Slate, Color = WorldPalette.Slate },
	Rock = { Material = Enum.Material.Rock, Color = WorldPalette.Rock },
	Wood = { Material = Enum.Material.Wood, Color = WorldPalette.Wood },
	WoodPlanks = { Material = Enum.Material.WoodPlanks, Color = WorldPalette.WoodLight },
	WoodDark = { Material = Enum.Material.Wood, Color = WorldPalette.WoodDark },
	Timber = { Material = Enum.Material.WoodPlanks, Color = WorldPalette.Timber },
	Metal = { Material = Enum.Material.Metal, Color = WorldPalette.Metal },
	MetalDark = { Material = Enum.Material.Metal, Color = WorldPalette.MetalDark },
	Copper = { Material = Enum.Material.Metal, Color = WorldPalette.Copper },
	Glass = { Material = Enum.Material.Glass, Color = WorldPalette.Glass },
	NeonAmber = { Material = Enum.Material.Neon, Color = WorldPalette.Amber },
	NeonTeal = { Material = Enum.Material.Neon, Color = WorldPalette.Teal },
	Cloth = { Material = Enum.Material.Fabric, Color = WorldPalette.Cloth },
	Crystal = { Material = Enum.Material.Glass, Color = WorldPalette.Teal },
	Sand = { Material = Enum.Material.Sand, Color = WorldPalette.Sand },
	Snow = { Material = Enum.Material.Snow, Color = WorldPalette.Snow },
	Ice = { Material = Enum.Material.Ice, Color = WorldPalette.Ice },
	Basalt = { Material = Enum.Material.Basalt, Color = WorldPalette.Basalt },
	Concrete = { Material = Enum.Material.Concrete, Color = WorldPalette.Concrete },
	Brick = { Material = Enum.Material.Brick, Color = WorldPalette.Brick },
	BrickPale = { Material = Enum.Material.Brick, Color = WorldPalette.BrickPale },
	BrickDark = { Material = Enum.Material.Brick, Color = WorldPalette.BrickDark },
	Cobblestone = { Material = Enum.Material.Cobblestone, Color = WorldPalette.Cobble },
	CobbleLight = { Material = Enum.Material.Cobblestone, Color = WorldPalette.CobbleLight },
	Limestone = { Material = Enum.Material.Limestone, Color = WorldPalette.Limestone },
	Mortar = { Material = Enum.Material.Concrete, Color = WorldPalette.Mortar },
	Iron = { Material = Enum.Material.Metal, Color = WorldPalette.Iron },
	CrystalDark = { Material = Enum.Material.Glass, Color = Color3.fromRGB(92, 150, 158) },
}

function WorldPalette.get(key)
	return WorldPalette.Materials[key] or WorldPalette.Materials.Stone
end

return WorldPalette
