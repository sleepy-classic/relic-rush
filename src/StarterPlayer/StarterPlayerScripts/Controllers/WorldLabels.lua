--!nocheck
-- WorldLabels: the only world text in the game. One BillboardGui per station
-- (and one for Ranger Arden), shown only when the player is within 20 studs,
-- hidden while a panel is open, and never allowed to sit on top of another
-- label. No flat text in the air and no server-side billboards.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)

local WorldLabels = {}

local player = Players.LocalPlayer
local playerGui = nil
local appRef = nil
local entries = {}
local elapsed = 0
local MIN_STUDS = 4

local function makeGui(instance)
	local title = instance:GetAttribute("LabelTitle") or instance.Name
	local detail = instance:GetAttribute("LabelDetail") or ""
	local kind = instance:GetAttribute("LabelKind") or "station"
	local distance = tonumber(instance:GetAttribute("LabelDistance")) or 20
	local accent = (kind == "npc") and Theme.Color.Teal or Theme.Color.Amber

	local gui = Instance.new("BillboardGui")
	gui.Name = "WorldLabel"
	gui.Adornee = instance
	gui.AlwaysOnTop = false
	gui.MaxDistance = distance
	gui.Size = UDim2.fromScale(6, 1.4)
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.Enabled = false
	gui.Parent = playerGui

	local panel = UIBuild.new("Frame", {
		Parent = gui,
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Color.Void,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
	})
	UIBuild.corner(panel, UDim.new(0.28, 0))
	UIBuild.stroke(panel, accent, 1)

	local bar = UIBuild.new("Frame", {
		Parent = panel,
		Name = "Accent",
		Size = UDim2.fromScale(0.025, 0.62),
		Position = UDim2.fromScale(0.035, 0.19),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
	})
	UIBuild.corner(bar, UDim.new(1, 0))

	UIBuild.new("TextLabel", {
		Parent = panel,
		Name = "Title",
		Text = title,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextWrapped = false,
		TextColor3 = Theme.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.09, 0.12),
		Size = UDim2.fromScale(0.62, 0.76),
	})

	UIBuild.new("TextLabel", {
		Parent = panel,
		Name = "Detail",
		Text = detail,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.72, 0.18),
		Size = UDim2.fromScale(0.24, 0.64),
	})

	local entry = {
		gui = gui,
		adornee = instance,
		distance = distance,
	}
	entries[instance] = entry
	instance.AncestryChanged:Connect(function()
		if not instance:IsDescendantOf(Workspace) then
			if entries[instance] == entry then
				entries[instance] = nil
			end
			gui:Destroy()
		end
	end)
	return entry
end

local function screenOf(entry, camera)
	local position = entry.adornee.Position
	local point, onScreen = camera:WorldToViewportPoint(position)
	if not onScreen or point.Z <= 0 then
		return nil
	end
	local distance = (camera.CFrame.Position - position).Magnitude
	if distance <= 0.1 then
		return nil
	end
	local viewport = camera.ViewportSize
	local pixelsPerStud = viewport.Y / (2 * distance * math.tan(math.rad(camera.FieldOfView) / 2))
	return Vector2.new(point.X, point.Y), pixelsPerStud
end

local function update()
	if not playerGui then
		return
	end
	local camera = Workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not camera or not root then
		for _, entry in pairs(entries) do
			entry.gui.Enabled = false
		end
		return
	end

	-- A panel covers the screen, so no world label may show through it.
	local panelOpen = appRef ~= nil and appRef.currentPanel ~= nil
	local visible = {}
	for instance, entry in pairs(entries) do
		if instance:IsDescendantOf(Workspace) then
			local distance = (root.Position - instance.Position).Magnitude
			if panelOpen or distance > entry.distance then
				entry.gui.Enabled = false
			else
				local screen, pixelsPerStud = screenOf(entry, camera)
				if screen then
					entry.gui.Enabled = true
					table.insert(visible, { entry = entry, screen = screen, pps = pixelsPerStud, distance = distance })
				else
					entry.gui.Enabled = false
				end
			end
		end
	end

	-- Never two labels within 4 studs of each other on screen. The farther
	-- label yields, so the nearest station name always wins.
	for i = 1, #visible do
		local a = visible[i]
		for j = i + 1, #visible do
			local b = visible[j]
			if a.entry.gui.Enabled and b.entry.gui.Enabled then
				local separation = (a.screen - b.screen).Magnitude / math.max(0.001, math.min(a.pps, b.pps))
				if separation < MIN_STUDS then
					if a.distance <= b.distance then
						b.entry.gui.Enabled = false
					else
						a.entry.gui.Enabled = false
					end
				end
			end
		end
	end
end

local function scan(parent)
	for _, descendant in ipairs(parent:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant:GetAttribute("WorldLabel") then
			makeGui(descendant)
		end
	end
end

function WorldLabels.init(app)
	appRef = app
	playerGui = player:WaitForChild("PlayerGui")
	scan(Workspace)
	Workspace.DescendantAdded:Connect(function(instance)
		if instance:IsA("BasePart") and instance:GetAttribute("WorldLabel") then
			makeGui(instance)
		end
	end)
	RunService.Heartbeat:Connect(function(delta)
		elapsed = elapsed + delta
		if elapsed < 0.12 then
			return
		end
		elapsed = 0
		update()
	end)
end

return WorldLabels
