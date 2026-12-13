--!nocheck
-- HUD: top status bar, tutorial tracker, bottom navigation and toasts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)
local Util = require(ReplicatedStorage.Shared.Util)
local Regions = require(ReplicatedStorage.Config.Regions)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Juice = require(ReplicatedStorage.Shared.Juice)
local EffectPool = require(ReplicatedStorage.Shared.EffectPool)

local HUD = {}

local appRef = nil
local widgets = {}
local toasts = {}
local toastHost = nil
-- Coin pop: six frames built once, flown to the cash counter on a sale.
local coinHost = nil
local coinPool = nil
-- Declared before HUD.init uses it: a local function declared below would be a
-- nil global at the call site.
local renderStatus = nil

-- Six tabs, so every tap target stays at least 56 px wide on a 392 px
-- phone. Profile and Settings open from the outpost panel and from P and S.
local NAV = {
	{ id = "MapUI", label = "MAP" },
	{ id = "CatalogueUI", label = "RELICS" },
	{ id = "EquipmentUI", label = "GEAR" },
	{ id = "ResearchUI", label = "LAB" },
	{ id = "OutpostUI", label = "BASE" },
	{ id = "ContractUI", label = "JOBS" },
}

local function pill(parent, caption, accent, width, order)
	local frame = UIBuild.new("Frame", {
		Parent = parent,
		BackgroundColor3 = Theme.Color.PanelAlt,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(width, 40),
		LayoutOrder = order or 0,
		ClipsDescendants = true,
	})
	UIBuild.corner(frame, Theme.Radius.Small)
	local frameStroke = UIBuild.stroke(frame, Theme.Color.LineSoft, 1)
	UIBuild.new("Frame", {
		Parent = frame,
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 3, 1, -12),
		Position = UDim2.fromOffset(0, 6),
	})
	local captionLabel = UIBuild.text({
		Parent = frame,
		Text = caption,
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(10, 3),
		Size = UDim2.new(1, -12, 0, 12),
	})
	local valueLabel = UIBuild.text({
		Parent = frame,
		Text = "--",
		Font = Theme.Font.Display,
		TextSize = 17,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(10, 16),
		Size = UDim2.new(1, -12, 0, 22),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	return { frame = frame, value = valueLabel, caption = captionLabel, stroke = frameStroke }
end

-- One coin flies from the bottom of the screen to the cash counter. The coin
-- is taken from the pool, so a burst of sales never builds a new frame.
local function flyCoin(item, delay)
	if not item or not coinHost then
		return
	end
	item.token = (item.token or 0) + 1
	local token = item.token
	item.frame.Visible = false
	task.delay(delay, function()
		if item.token ~= token or not item.frame.Parent then
			return
		end
		local pill = widgets.cash and widgets.cash.frame
		if not pill then
			coinPool:release(item)
			return
		end
		local hostAt = coinHost.AbsolutePosition
		local hostSize = coinHost.AbsoluteSize
		local target = pill.AbsolutePosition - hostAt
		local targetSize = pill.AbsoluteSize
		local fromX = hostSize.X * 0.5 - 10 + math.random(-26, 26)
		local fromY = hostSize.Y - 110
		local toX = target.X + targetSize.X * 0.7 - 10
		local toY = target.Y + targetSize.Y * 0.5 - 10
		item.frame.Position = UDim2.fromOffset(fromX, fromY)
		item.frame.BackgroundTransparency = 0
		item.frame.Visible = true
		local info = TweenInfo.new(Juice.durations.coin, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(item.frame, info, {
			Position = UDim2.fromOffset(toX, toY),
			BackgroundTransparency = 0.15,
		}):Play()
		task.delay(Juice.durations.coin, function()
			if item.token ~= token then
				return
			end
			item.frame.Visible = false
			coinPool:release(item)
		end)
	end)
end

-- A sale pays: gold flash on the counter and three coins. The flash is the
-- same gold as the sale card, and it fades back to the normal counter.
function HUD.flashCash(amount)
	if not widgets.cash then
		return
	end
	local frame = widgets.cash.frame
	local stroke = widgets.cash.stroke
	frame.BackgroundColor3 = Theme.Color.Amber
	if stroke then
		stroke.Color = Theme.Color.Amber
		TweenService:Create(stroke, TweenInfo.new(Juice.durations.flash), { Color = Theme.Color.LineSoft }):Play()
	end
	TweenService:Create(frame, TweenInfo.new(Juice.durations.flash), { BackgroundColor3 = Theme.Color.PanelAlt }):Play()
	if appRef and appRef.sound then
		appRef.sound(Juice.cues.coin)
	end
	local reduced = appRef and appRef.state and appRef.state.settings and appRef.state.settings.reducedMotion
	if reduced or not coinPool then
		return
	end
	for index = 1, 3 do
		flyCoin(coinPool:acquire(), (index - 1) * 0.07)
	end
end

function HUD.toast(text, kind)
	if not toastHost then
		return
	end
	local accent = Theme.Color.Teal
	if kind == "warn" then
		accent = Theme.Color.Amber
	elseif kind == "error" then
		accent = Theme.Color.Danger
	elseif kind == "success" then
		accent = Theme.Color.Success
	end
	local frame = UIBuild.new("Frame", {
		Parent = toastHost,
		BackgroundColor3 = Theme.Color.Panel,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 42),
		ClipsDescendants = true,
	})
	UIBuild.corner(frame, Theme.Radius.Small)
	UIBuild.stroke(frame, accent, 1)
	UIBuild.new("Frame", {
		Parent = frame,
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 3, 1, -10),
		Position = UDim2.fromOffset(0, 5),
	})
	local label = UIBuild.text({
		Parent = frame,
		Text = tostring(text),
		TextSize = 13,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -20, 1, 0),
		TextWrapped = true,
	})
	table.insert(toasts, frame)
	while #toasts > 3 do
		local oldest = table.remove(toasts, 1)
		if oldest then
			oldest:Destroy()
		end
	end
	task.delay(4, function()
		if frame.Parent then
			for index, candidate in ipairs(toasts) do
				if candidate == frame then
					table.remove(toasts, index)
					break
				end
			end
			TweenService:Create(frame, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
			task.wait(0.4)
			frame:Destroy()
		end
	end)
end

function HUD.init(app)
	appRef = app
	app.ui.toast = HUD.toast

	local gui = app.ensureGui("MainHUD", 5, "HUD")
	gui.Enabled = true
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)

	local root = UIBuild.new("Frame", {
		Parent = gui,
		Name = "Root",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	})

	-- Top bar ---------------------------------------------------------------
	local topBar = UIBuild.new("Frame", {
		Parent = root,
		Name = "TopBar",
		BackgroundColor3 = Theme.Color.Base,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 54),
	})
	UIBuild.corner(topBar, Theme.Radius.Card)
	UIBuild.stroke(topBar, Theme.Color.LineSoft, 1)

	widgets.region = UIBuild.text({
		Parent = topBar,
		Text = "MEADOWLANDS",
		Font = Theme.Font.Display,
		TextSize = 18,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(0.4, -14, 0, 26),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	widgets.regionSub = UIBuild.text({
		Parent = topBar,
		Text = "REGION · SIGNAL OPEN",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(14, 32),
		Size = UDim2.new(0.4, -14, 0, 14),
	})

	local right = UIBuild.new("Frame", {
		Parent = topBar,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 7),
		Size = UDim2.new(0, 318, 0, 40),
		BackgroundTransparency = 1,
	})
	local rightLayout = UIBuild.list(right, 6, true, Enum.HorizontalAlignment.Right)
	rightLayout.VerticalAlignment = Enum.VerticalAlignment.Center

	widgets.cash = pill(right, "CASH", Theme.Color.Amber, 104, 1)
	widgets.research = pill(right, "RESEARCH", Theme.Color.Teal, 100, 2)
	widgets.bag = pill(right, "BAG", Theme.Color.TextMuted, 94, 3)

	-- Profile and settings live in the bottom navigation, which stays reachable
	-- on small screens and on a controller.

	-- Tutorial tracker ------------------------------------------------------
	local tracker = UIBuild.new("Frame", {
		Parent = root,
		Name = "Tracker",
		BackgroundColor3 = Theme.Color.Panel,
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(8, 70),
		Size = UDim2.new(0, 336, 0, 78),
	})
	UIBuild.corner(tracker, Theme.Radius.Card)
	UIBuild.stroke(tracker, Theme.Color.AmberDim, 1)
	UIBuild.new("Frame", {
		Parent = tracker,
		BackgroundColor3 = Theme.Color.Amber,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 3, 1, 0),
	})
	widgets.tracker = tracker
	widgets.stepCounter = UIBuild.text({
		Parent = tracker,
		Text = "STEP 1 OF 7",
		TextSize = 9,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -90, 0, 12),
	})
	widgets.stepTitle = UIBuild.text({
		Parent = tracker,
		Text = "Report In",
		Font = Theme.Font.Display,
		TextSize = 15,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(12, 18),
		Size = UDim2.new(1, -24, 0, 20),
	})
	widgets.stepText = UIBuild.text({
		Parent = tracker,
		Text = "",
		TextSize = 11,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(12, 40),
		Size = UDim2.new(1, -104, 0, 30),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	widgets.skip = UIBuild.button(tracker, "SKIP", {
		style = "ghost",
		size = UDim2.fromOffset(78, 56),
		position = UDim2.new(1, -90, 0, 8),
		textSize = 10,
	})
	widgets.skip.Activated:Connect(function()
		app.request("Tutorial", { command = "skip" })
	end)

	-- Bottom navigation -----------------------------------------------------
	local nav = UIBuild.new("Frame", {
		Parent = root,
		Name = "Nav",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -16, 0, 64),
		BackgroundColor3 = Theme.Color.Base,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
	})
	UIBuild.corner(nav, Theme.Radius.Card)
	UIBuild.stroke(nav, Theme.Color.LineSoft, 1)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(1 / #NAV, -6, 1, -8)
	grid.CellPadding = UDim2.fromOffset(6, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = nav

	app.tutorialTargets = app.tutorialTargets or {}
	for index, item in ipairs(NAV) do
		local button = UIBuild.button(nav, item.label, {
			style = "ghost",
			size = UDim2.new(1, 0, 1, 0),
			textSize = 12,
			layoutOrder = index,
		})
		button.Activated:Connect(function()
			app.openPanel(item.id)
		end)
		app.tutorialTargets[item.id] = button
	end
	app.tutorialTargets.lab = app.tutorialTargets.ResearchUI

	-- Toast host ------------------------------------------------------------
	toastHost = UIBuild.new("Frame", {
		Parent = root,
		Name = "Toasts",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -76),
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.new(0, 336, 0, 150),
		BackgroundTransparency = 1,
	})
	local toastLayout = UIBuild.list(toastHost, 6)
	toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- Coin host and coin pool, built once at boot.
	coinHost = UIBuild.new("Frame", {
		Parent = root,
		Name = "Coins",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	})
	coinPool = EffectPool.new("coin", Juice.limits.coin, function(index)
		local coin = UIBuild.new("Frame", {
			Parent = coinHost,
			Name = "Coin" .. tostring(index),
			BackgroundColor3 = Theme.Color.Amber,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(20, 20),
			Visible = false,
		})
		UIBuild.corner(coin, UDim.new(1, 0))
		UIBuild.stroke(coin, Theme.Color.AmberDim, 1)
		return { frame = coin, token = 0 }
	end)
	app.ui.cashPill = widgets.cash.frame
	app.ui.cashGain = HUD.flashCash

	app.onState(HUD.update)

	-- One string rebuild a second keeps the event countdown honest without any
	-- extra network traffic and without moving the HUD layout.
	local reported = false
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(renderStatus)
			if not ok and not reported then
				reported = true
				warn("[RelicRush] HUD.renderStatus failed: " .. tostring(err))
			end
		end
	end)
end

-- The status line keeps its own copy of the last state so the event
-- countdown can tick between server pushes.
local statusState = nil
local statusAt = 0

function renderStatus()
	local state = statusState
	if not state then
		return
	end
	local region = Regions.get(state.region)
	widgets.region.Text = string.upper(region and region.name or "UNKNOWN")
	local elapsed = math.max(0, os.clock() - statusAt)
	local server = state.server or {}
	local bits = {
		string.upper(region and region.name or ""),
		string.format("%d SITES", #(state.sites or {})),
		string.format("%d/%d PLAYERS", server.count or 1, server.max or 12),
	}
	-- The server event keeps its countdown in the existing status line, so the
	-- HUD layout stays as it is.
	local event = state.event
	if event then
		local left = math.max(0, math.floor((event.secondsLeft or 0) - elapsed + 0.5))
		if event.active then
			table.insert(bits, string.format("%s %ds", string.upper(event.short or event.name), left))
		else
			table.insert(bits, string.format("%s IN %ds", string.upper(event.short or event.name), left))
		end
	end
	local weather = state.weather
	if weather then
		if weather.active then
			table.insert(bits, string.format("SANDSTORM %ds", weather.secondsLeft or 0))
		else
			table.insert(bits, string.format("STORM IN %ds", weather.nextStart or 0))
		end
	end
	if state.coolant and state.coolantMax then
		table.insert(bits, string.format("COOLANT %d%%", math.floor(state.coolant / state.coolantMax * 100 + 0.5)))
	end
	widgets.regionSub.Text = table.concat(bits, " · ")
	if region and region.id == "voltic" and state.coolant and state.coolantMax and state.coolant / state.coolantMax < 0.25 then
		widgets.regionSub.TextColor3 = Theme.Color.Danger
	else
		widgets.regionSub.TextColor3 = Theme.Color.TextMuted
	end
end

function HUD.update(state)
	if not state then
		return
	end
	statusState = state
	statusAt = os.clock()
	renderStatus()
	widgets.cash.value.Text = "$" .. Util.formatNumber(state.cash)
	widgets.research.value.Text = Util.formatNumber(state.researchPoints)
	local carry = state.derived and state.derived.carry or 8
	widgets.bag.value.Text = string.format("%d/%d", #(state.inventory or {}), carry)

	-- One card in one place: the tutorial while it runs, then the always-on
	-- objective chain. One line of text each, so the HUD stays readable.
	local tutorial = state.tutorial or {}
	local objective = state.objective
	if not tutorial.done then
		widgets.tracker.Visible = true
		widgets.skip.Visible = true
		local step = Tutorial.steps[tutorial.step]
		if step then
			widgets.stepCounter.Text = string.format("STEP %d OF %d", step.id, #Tutorial.steps)
			widgets.stepTitle.Text = step.title
			widgets.stepText.Text = step.line or step.text
		end
	elseif objective and not objective.done then
		widgets.tracker.Visible = true
		widgets.skip.Visible = false
		widgets.stepCounter.Text = string.format("OBJECTIVE %d OF %d · +$%s", objective.index, objective.total, Util.formatNumber((objective.reward and objective.reward.cash) or 0))
		widgets.stepTitle.Text = objective.title
		widgets.stepText.Text = objective.text
	else
		widgets.tracker.Visible = false
	end
end

return HUD
