--!nocheck
-- Scanner: signal strength, bearing, battery, world markers and the scan/dig
-- buttons. The client only draws signal data; the server decides every find.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)
local Util = require(ReplicatedStorage.Shared.Util)
local Balance = require(ReplicatedStorage.Config.Balance)

local Scanner = {}

local appRef = nil
local player = Players.LocalPlayer
local widgets = {}
local markerFolder = nil
local markers = {} -- [siteId] = {part, billboard, label, type}
local signature = ""
local lastTick = 0
local batteryBase = 100
local batteryBaseAt = 0
local nearest = nil
local nearestDistance = math.huge
local ownedSite = nil

local function characterRoot()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root
end

local function batteryNow(state)
	if not state then
		return 0, 100
	end
	local derived = state.derived or {}
	local maxBattery = derived.batteryMax or 100
	local regen = derived.batteryRegen or 4
	local elapsed = math.max(0, os.clock() - batteryBaseAt)
	return math.min(maxBattery, batteryBase + elapsed * regen), maxBattery
end

local function clearMarkers()
	if markerFolder then
		markerFolder:Destroy()
		markerFolder = nil
	end
	markers = {}
	signature = ""
end

local function rebuildMarkers(state)
	if not markerFolder then
		markerFolder = Instance.new("Folder")
		markerFolder.Name = "ClientScannerMarkers"
		markerFolder.Parent = Workspace
	end
	for _, info in pairs(markers) do
		info.part:Destroy()
	end
	markers = {}
	for _, site in ipairs(state.sites or {}) do
		local def = SiteTypes.get(site.type)
		local part = Instance.new("Part")
		part.Name = "Marker_" .. site.id
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.new(0.5, 0.5, 0.5)
		part.CFrame = CFrame.new(site.x, 2.5, site.z)
		part.Parent = markerFolder

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "Tag"
		billboard.Size = UDim2.fromOffset(170, 32)
		billboard.StudsOffset = Vector3.new(0, 0, 0)
		billboard.AlwaysOnTop = false
		billboard.MaxDistance = 190
		billboard.Parent = part

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12
		label.TextColor3 = def and def.color or Theme.Color.Text
		label.TextStrokeTransparency = 0.45
		label.Text = def and def.name or site.type
		if site.locked then
			label.Text = (def and def.name or site.type) .. " · LOCKED"
			label.TextColor3 = Theme.Color.TextDim
		end
		label.Parent = billboard

		markers[site.id] = { part = part, billboard = billboard, label = label, type = site.type }
	end
end

local function scan()
	local ok, data = appRef.request("Scan")
	if not ok or not data then
		return
	end
	widgets.feedback.Text = string.format("SIGNAL LOCKED · %s", string.upper(data.site.typeName or "SITE"))
	widgets.feedback.TextColor3 = Theme.Color.Success
	task.delay(2.5, function()
		if widgets.feedback then
			widgets.feedback.TextColor3 = Theme.Color.TextMuted
		end
	end)
	local extra = ""
	if data.site.familyPreview then
		extra = " Family trace: " .. string.upper(data.site.familyPreview) .. "."
	end
	appRef.toast(string.format("Signal locked at %dm.%s Walk to the marker and dig.", data.site.distance, extra), "success")
end

local function dig()
	if not ownedSite or not appRef.state then
		return
	end
	local site = ownedSite
	local ok, data = appRef.request("StartExtraction", { siteId = site.id })
	if ok and data then
		local Extraction = require(script.Parent.Extraction)
		Extraction.begin(data, site)
	end
end

function Scanner.init(app)
	appRef = app
	local gui = app.playerGui:WaitForChild("ScannerUI")
	gui.Enabled = true
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	local root = UIBuild.new("Frame", {
		Parent = gui,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	})

	local panel = UIBuild.new("Frame", {
		Parent = root,
		Name = "ScannerPanel",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -8, 1, -74),
		Size = UDim2.fromOffset(304, 148),
		BackgroundColor3 = Theme.Color.Panel,
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
	})
	UIBuild.corner(panel, Theme.Radius.Card)
	UIBuild.stroke(panel, Theme.Color.Line, 1)

	UIBuild.text({
		Parent = panel,
		Text = "FIELD SCANNER",
		Font = Theme.Font.Display,
		TextSize = 13,
		TextColor3 = Theme.Color.Teal,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 16),
	})
	widgets.batteryText = UIBuild.text({
		Parent = panel,
		Text = "BAT 100%",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(12, 9),
		Size = UDim2.new(1, -24, 0, 14),
	})
	widgets.strength = UIBuild.bar(panel, {
		size = UDim2.new(1, -24, 0, 10),
		position = UDim2.fromOffset(12, 28),
		color = Theme.Color.Teal,
		colorFn = function(value)
			return Theme.Color.Amber:Lerp(Theme.Color.Teal, value)
		end,
	})
	widgets.strength.track.Position = UDim2.fromOffset(12, 28)
	widgets.strength.track.Size = UDim2.new(1, -24, 0, 10)

	widgets.signalText = UIBuild.text({
		Parent = panel,
		Text = "SIGNAL --",
		Font = Theme.Font.Display,
		TextSize = 14,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(12, 42),
		Size = UDim2.new(0.5, -12, 0, 20),
	})
	widgets.distanceText = UIBuild.text({
		Parent = panel,
		Text = "-- m",
		TextSize = 11,
		TextColor3 = Theme.Color.TextMuted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(150, 44),
		Size = UDim2.new(0.5, -14, 0, 18),
	})
	widgets.pattern = UIBuild.text({
		Parent = panel,
		Text = "PATTERN: SEARCHING",
		TextSize = 9,
		TextColor3 = Theme.Color.TextDim,
		Position = UDim2.fromOffset(12, 62),
		Size = UDim2.new(1, -24, 0, 14),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	widgets.feedback = UIBuild.text({
		Parent = panel,
		Text = "",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(12, 78),
		Size = UDim2.new(1, -24, 0, 14),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local meter = UIBuild.new("Frame", {
		Parent = panel,
		BackgroundColor3 = Theme.Color.PanelAlt,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 94),
		Size = UDim2.new(1, -24, 0, 14),
	})
	UIBuild.corner(meter, Theme.Radius.Pill)
	widgets.meterFill = UIBuild.new("Frame", {
		Parent = meter,
		BackgroundColor3 = Theme.Color.Teal,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
	})
	UIBuild.corner(widgets.meterFill, Theme.Radius.Pill)
	widgets.needle = UIBuild.text({
		Parent = meter,
		Text = "▲",
		Font = Theme.Font.Body,
		TextSize = 12,
		TextColor3 = Theme.Color.Ink,
		Size = UDim2.fromOffset(16, 14),
		Position = UDim2.fromOffset(0, 0),
	})

	widgets.scan = UIBuild.button(panel, "SCAN", {
		style = "primary",
		size = UDim2.new(0.56, -16, 0, 38),
		position = UDim2.fromOffset(12, 106),
		height = 38,
	})
	widgets.dig = UIBuild.button(panel, "DIG", {
		style = "teal",
		size = UDim2.new(0.44, -12, 0, 38),
		position = UDim2.new(0.56, -4, 0, 106),
		height = 38,
	})
	widgets.dig.Visible = false

	widgets.scan.Activated:Connect(scan)
	widgets.dig.Activated:Connect(dig)

	-- Give a controller something selected as soon as the UI loads.
	if UserInputService.GamepadEnabled then
		pcall(function()
			GuiService.SelectedObject = widgets.scan
		end)
	end

	app.onState(function(state)
		local ids = {}
		for _, site in ipairs(state.sites or {}) do
			table.insert(ids, site.id)
		end
		local nextSignature = table.concat(ids, ",")
		if nextSignature ~= signature then
			clearMarkers()
			rebuildMarkers(state)
			signature = nextSignature
		end
		batteryBase = state.battery or 100
		batteryBaseAt = os.clock()
	end)

	RunService.Heartbeat:Connect(function()
		local stamp = os.clock()
		if stamp - lastTick < 0.15 then
			return
		end
		lastTick = stamp
		local state = appRef.state
		local root = characterRoot()
		if not state or not root then
			return
		end
		local derived = state.derived or {}
		local weather = state.weather
		local scanRange = (derived.scanRange or 95) * (weather and weather.rangeMultiplier or 1)
		local position = root.Position
		local battery, batteryMax = batteryNow(state)
		local statusBits = { string.format("BAT %d%%", math.floor(battery / batteryMax * 100 + 0.5)) }
		if state.coolant and state.coolantMax then
			table.insert(statusBits, string.format("COOL %d%%", math.floor(state.coolant / state.coolantMax * 100 + 0.5)))
		end
		if weather and weather.active then
			table.insert(statusBits, "SANDSTORM")
		end
		widgets.batteryText.Text = table.concat(statusBits, "  ")

		local best = nil
		local bestDistance = math.huge
		for _, site in ipairs(state.sites or {}) do
			if site.active then
				local distance = math.sqrt((site.x - position.X) ^ 2 + (site.z - position.Z) ^ 2)
				if distance < bestDistance then
					best = site
					bestDistance = distance
				end
			end
		end
		nearest = best
		nearestDistance = bestDistance

		local strength = 0
		if best then
			strength = math.clamp(1 - bestDistance / scanRange, 0, 1)
		end
		widgets.strength.set(strength)
		widgets.signalText.Text = string.format("SIGNAL %d%%", math.floor(strength * 100 + 0.5))
		if best then
			widgets.distanceText.Text = string.format("%dm · %s", math.floor(bestDistance), string.upper(best.zone or "SITE"))
			local def = SiteTypes.get(best.type)
			if best.locked then
				widgets.pattern.Text = "LOCKED · NEEDS " .. string.upper(best.requiresName or "GEAR")
			elseif best.deep then
				widgets.pattern.Text = "DEEP SIGNAL · " .. string.upper(def and def.signalText or "SEARCHING")
			else
				widgets.pattern.Text = "PATTERN: " .. string.upper(def and def.signalText or "SEARCHING")
			end
		else
			widgets.distanceText.Text = "-- m"
			widgets.pattern.Text = "PATTERN: NO SITES IN ZONE"
		end

		-- Bearing arrow relative to the camera.
		local camera = Workspace.CurrentCamera
		if best and camera then
			local dx = best.x - position.X
			local dz = best.z - position.Z
			local look = camera.CFrame.LookVector
			local angle = math.deg(math.atan2(dx, dz) - math.atan2(look.X, look.Z))
			widgets.needle.Rotation = angle
		end

		if best then
			local fraction = strength
			widgets.needle.Position = UDim2.new(fraction, -8, 0, 0)
			widgets.meterFill.Size = UDim2.fromScale(fraction, 1)
		else
			widgets.meterFill.Size = UDim2.fromScale(0, 1)
		end

		-- DIG is offered only for a site the server says you own.
		ownedSite = nil
		for _, site in ipairs(state.sites or {}) do
			if site.active and site.claimedBy == player.UserId and (site.claimExpiry or 0) > os.time() then
				local distance = math.sqrt((site.x - position.X) ^ 2 + (site.z - position.Z) ^ 2)
				if distance <= Balance.Sites.interactDistance + 6 then
					ownedSite = site
					break
				end
			end
		end
		widgets.dig.Visible = ownedSite ~= nil
		if ownedSite then
			widgets.dig.Text = "DIG HERE"
		end
	end)
end

return Scanner
