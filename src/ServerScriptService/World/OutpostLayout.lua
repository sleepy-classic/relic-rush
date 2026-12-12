--!nocheck
-- OutpostLayout: one place for the outpost measurements that the world
-- builder, the plot builder and the spawn code all need. Keeping them here
-- stops the door, the spawn and the path from drifting apart.
local OutpostLayout = {}

-- Shared outpost -----------------------------------------------------------
OutpostLayout.PlatformTop = 2
OutpostLayout.PlatformSize = 66
OutpostLayout.BuildingCenter = Vector3.new(0, 2, -24)
OutpostLayout.DoorPosition = Vector3.new(0, 2, -13)
OutpostLayout.SpawnPosition = Vector3.new(0, 6, 12) -- 25 studs in front of the door
OutpostLayout.SpawnLookAt = Vector3.new(0, 7, -13)

-- Personal plot ring -------------------------------------------------------
OutpostLayout.PlotRadius = 96
OutpostLayout.PlotCount = 12
OutpostLayout.PlotSize = 48
OutpostLayout.PlotTop = 1.4
OutpostLayout.StationSpacing = 15.5

-- Labels -------------------------------------------------------------------
-- One BillboardGui per station, shown only when the player is this close.
OutpostLayout.StationLabelDistance = 20
OutpostLayout.NpcLabelDistance = 30
OutpostLayout.LabelMinStuds = 4 -- never two labels closer than this on screen
OutpostLayout.StationLabelStuds = Vector2.new(6, 1.4)

-- Terrain ----------------------------------------------------------------
OutpostLayout.TileSize = 24
OutpostLayout.WorldExtent = 408
OutpostLayout.FlattenOutpostRadius = 52
OutpostLayout.FlattenPlotRadius = 30
OutpostLayout.FlattenSiteRadius = 13

function OutpostLayout.PlotIndex(userId)
	return (math.abs(userId) % OutpostLayout.PlotCount) + 1
end

function OutpostLayout.PlotCFrameAt(index)
	local angle = math.rad((index - 1) * (360 / OutpostLayout.PlotCount))
	local x = math.cos(angle) * OutpostLayout.PlotRadius
	local z = math.sin(angle) * OutpostLayout.PlotRadius
	return CFrame.new(x, 0, z) * CFrame.Angles(0, -angle, 0)
end

function OutpostLayout.PlotCFrame(userId)
	return OutpostLayout.PlotCFrameAt(OutpostLayout.PlotIndex(userId))
end

-- The eight plot centres, used to keep the ground flat under every plot.
function OutpostLayout.PlotCenters()
	local out = {}
	for index = 1, OutpostLayout.PlotCount do
		local angle = math.rad((index - 1) * (360 / OutpostLayout.PlotCount))
		table.insert(out, Vector3.new(math.cos(angle) * OutpostLayout.PlotRadius, 0, math.sin(angle) * OutpostLayout.PlotRadius))
	end
	return out
end

return OutpostLayout
