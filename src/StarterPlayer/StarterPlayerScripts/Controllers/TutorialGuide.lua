--!nocheck
-- TutorialGuide: one gold arrow that points at the control or the person the
-- current tutorial step talks about. The text lives in the HUD tracker, so the
-- guide never covers the HUD and never blocks a tap.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)

local TutorialGuide = {}

local appRef = nil
local frame = nil
local glyph = nil
local caption = nil
local elapsed = 0

local function ardenPoint()
	local npc = Workspace:FindFirstChild("RangerArden", true)
	if not npc then
		return nil
	end
	local part = npc:FindFirstChild("Head")
	if not part and npc:IsA("BasePart") then
		part = npc
	elseif not part and npc:IsA("Model") then
		part = npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart")
	end
	if not part then
		return nil
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local point, onScreen = camera:WorldToViewportPoint(part.Position + Vector3.new(0, 2.2, 0))
	if not onScreen then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	return Vector2.new(point.X - inset.X, point.Y - inset.Y)
end

local function controlPoint(kind)
	local target = appRef.tutorialTargets and appRef.tutorialTargets[kind]
	if not target or target.AbsoluteSize.X <= 0 then
		return nil
	end
	-- A control inside a closed panel or a hidden card is not on screen.
	local node = target
	while node and node ~= appRef.playerGui do
		if node:IsA("GuiObject") and node.Visible == false then
			return nil
		end
		node = node.Parent
	end
	return target.AbsolutePosition + target.AbsoluteSize * 0.5
end

local function place(point, label, below)
	local camera = Workspace.CurrentCamera
	local viewport = (camera and camera.ViewportSize) or Vector2.new(392, 844)
	-- A narrow or not-yet-sized viewport must not make a negative range, and a
	-- frame wider than the screen must not push the maximum below the minimum.
	local width = math.max(0, math.min(180, viewport.X - 12))
	if width <= 0 then
		frame.Visible = false
		return
	end
	local margin = width / 2 + 6
	local lo = math.min(margin, viewport.X - margin)
	local hi = math.max(margin, viewport.X - margin)
	local x = math.clamp(point.X, lo, hi)
	local maxY = math.max(0, viewport.Y - 84)
	if below then
		frame.AnchorPoint = Vector2.new(0.5, 0)
		frame.Position = UDim2.fromOffset(x, point.Y + 18)
		glyph.Text = "▲"
		glyph.Position = UDim2.fromOffset(0, 22)
		caption.Position = UDim2.fromOffset(0, 0)
	else
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.Position = UDim2.fromOffset(x, math.clamp(point.Y - 16, math.min(96, maxY), math.max(96, maxY)))
		glyph.Text = "▼"
		glyph.Position = UDim2.fromOffset(0, 0)
		caption.Position = UDim2.fromOffset(0, 30)
	end
	caption.Text = string.upper(label)
	frame.Visible = true
end

local function update()
	local state = appRef.state
	if not state or not state.tutorial or state.tutorial.done then
		frame.Visible = false
		return
	end
	local step = Tutorial.steps[state.tutorial.step]
	if not step or not step.target then
		frame.Visible = false
		return
	end
	local point = nil
	if step.target == "arden" then
		point = ardenPoint()
	else
		point = controlPoint(step.target)
	end
	if not point then
		frame.Visible = false
		return
	end
	local below = point.Y < 140
	local label = step.target == "arden" and "Ranger Arden" or step.title
	place(point, label, below)
end

function TutorialGuide.init(app)
	appRef = app
	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = app.playerGui

	frame = UIBuild.new("Frame", {
		Parent = gui,
		Name = "Arrow",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(180, 48),
		Visible = false,
	})
	glyph = UIBuild.text({
		Parent = frame,
		Text = "▼",
		Font = Theme.Font.Display,
		TextSize = 26,
		TextColor3 = Theme.Color.Amber,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 30),
	})
	caption = UIBuild.text({
		Parent = frame,
		Text = "",
		TextSize = 10,
		TextColor3 = Theme.Color.Amber,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 14),
	})

	-- One bad frame must never repeat at frame rate: report each distinct
	-- message once, then keep quiet.
	local reported = {}
	RunService.Heartbeat:Connect(function(delta)
		elapsed = elapsed + delta
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		local ok, err = pcall(update)
		if not ok then
			local message = tostring(err)
			if not reported[message] then
				reported[message] = true
				warn("[RelicRush] TutorialGuide.update failed: " .. message)
			end
			if frame then
				frame.Visible = false
			end
		end
	end)
end

return TutorialGuide
