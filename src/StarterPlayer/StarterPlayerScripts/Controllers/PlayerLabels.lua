--!nocheck
-- PlayerLabels: one short-range name label per other player, built on the
-- client. The same rules as the station labels: visible within 24 studs,
-- depth tested so walls hide it, hidden while a panel is open, and never more
-- than one label per player. No server-side billboards and no free text.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)

local PlayerLabels = {}

local player = Players.LocalPlayer
local playerGui = nil
local appRef = nil
local labels = {} -- [player] = { gui, title, detail }
local elapsed = 0
local RANGE = 24

local function plotFor(userId)
	local state = appRef and appRef.state
	for _, entry in ipairs(state and state.players or {}) do
		if entry.userId == userId then
			return entry.plot
		end
	end
	return nil
end

local function adorneeFor(other)
	local character = other.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
end

local function make(other)
	local gui = Instance.new("BillboardGui")
	gui.Name = "PlayerLabel"
	gui.AlwaysOnTop = false
	gui.MaxDistance = RANGE
	gui.Size = UDim2.fromScale(5.6, 1.15)
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.Enabled = false
	gui.Parent = playerGui

	local panel = UIBuild.new("Frame", {
		Parent = gui,
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Color.Void,
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
	})
	UIBuild.corner(panel, UDim.new(0.3, 0))
	UIBuild.stroke(panel, Theme.Color.TealDim, 1)

	local title = UIBuild.new("TextLabel", {
		Parent = panel,
		Name = "Title",
		Text = other.DisplayName,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Theme.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.06, 0.16),
		Size = UDim2.fromScale(0.66, 0.68),
	})

	local detail = UIBuild.new("TextLabel", {
		Parent = panel,
		Name = "Detail",
		Text = "",
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Theme.Color.Teal,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.74, 0.2),
		Size = UDim2.fromScale(0.22, 0.6),
	})

	labels[other] = { gui = gui, title = title, detail = detail }
	gui.Adornee = adorneeFor(other)
	other.CharacterAdded:Connect(function()
		if labels[other] then
			gui.Adornee = adorneeFor(other)
		end
	end)
end

local function remove(other)
	local label = labels[other]
	if label then
		label.gui:Destroy()
		labels[other] = nil
	end
end

local function refresh()
	for other, label in pairs(labels) do
		if other.Parent ~= Players then
			remove(other)
		else
			label.title.Text = other.DisplayName
			local plot = plotFor(other.UserId)
			label.detail.Text = plot and string.format("PLOT %d", plot) or ""
			label.gui.Adornee = adorneeFor(other)
		end
	end
end

local function update()
	if not playerGui then
		return
	end
	local camera = Workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local panelOpen = appRef ~= nil and appRef.currentPanel ~= nil
	for other, label in pairs(labels) do
		local adornee = label.gui.Adornee
		local show = camera ~= nil and root ~= nil and not panelOpen and adornee ~= nil
		if show then
			show = (root.Position - adornee.Position).Magnitude <= RANGE
		end
		label.gui.Enabled = show
	end
end

function PlayerLabels.init(app)
	appRef = app
	playerGui = player:WaitForChild("PlayerGui")
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			make(other)
		end
	end
	Players.PlayerAdded:Connect(function(other)
		if other ~= player then
			make(other)
		end
	end)
	Players.PlayerRemoving:Connect(remove)
	app.onState(function()
		refresh()
	end)
	RunService.Heartbeat:Connect(function(delta)
		elapsed = elapsed + delta
		if elapsed < 0.15 then
			return
		end
		elapsed = 0
		update()
	end)
end

return PlayerLabels
