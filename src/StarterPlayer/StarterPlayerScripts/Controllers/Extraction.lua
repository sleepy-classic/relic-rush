--!nocheck
-- Extraction: the timing minigame, careful choice and the reveal/decision card.
-- The server owns targets, rounds and rewards. This file only draws and taps.
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)
local Util = require(ReplicatedStorage.Shared.Util)
local Rarities = require(ReplicatedStorage.DataDefinitions.Rarities)
local Relics = require(ReplicatedStorage.DataDefinitions.Relics)
local Families = require(ReplicatedStorage.DataDefinitions.Families)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)
local Valuation = require(ReplicatedStorage.Shared.Valuation)
local Balance = require(ReplicatedStorage.Config.Balance)
local Juice = require(ReplicatedStorage.Shared.Juice)
local Effects = require(script.Parent.Effects)

local Extraction = {}

local appRef = nil
local gui = nil
local card = nil
local lootSerial = 0
local widgets = {}
local phase = "idle"
local roundData = nil
local roundStart = 0
local armed = false
local markerTween = nil
local activeSite = nil
local revealRelic = nil
local revealDef = nil
local revealValue = 0
local confirmArmed = false
local confirmToken = 0

local function setPhase(next)
	phase = next
	widgets.playFrame.Visible = next == "play" or next == "choose"
	widgets.revealFrame.Visible = next == "reveal"
	widgets.choiceRow.Visible = next == "choose"
	widgets.tap.Visible = next == "play"
	widgets.hint.Visible = next == "play"
	-- During the loot moment the card hides, so the relic is seen in the world.
	if card then
		card.Visible = next ~= "loot"
	end
	if widgets.skipLoot then
		widgets.skipLoot.Visible = next == "loot"
	end
end

local function updatePips()
	for index, pip in ipairs(widgets.pips) do
		local current = roundData and roundData.round or 1
		pip.Visible = true
		if index < current then
			pip.BackgroundColor3 = Theme.Color.Teal
		elseif index == current then
			pip.BackgroundColor3 = Theme.Color.Amber
		else
			pip.BackgroundColor3 = Theme.Color.LineSoft
		end
	end
end

local function resetMeter()
	if markerTween then
		markerTween:Cancel()
		markerTween = nil
	end
	widgets.marker.Position = UDim2.fromOffset(0, 0)
end

local function startRound(data)
	roundData = data
	roundStart = os.clock()
	armed = true
	setPhase("play")
	widgets.roundLabel.Text = string.format("ROUND %d OF %d", data.round, data.rounds)
	widgets.feedback.Text = "TAP IN THE AMBER WINDOW"
	widgets.feedback.TextColor3 = Theme.Color.TextMuted
	local target = math.clamp(data.target, 0, 1)
	local tolerance = math.clamp(data.tolerance, 0.02, 0.5)
	widgets.zone.Position = UDim2.new(math.clamp(target - tolerance, 0, 1), 0, 0, 0)
	widgets.zone.Size = UDim2.new(math.min(tolerance * 2, 1), 0, 1, 0)
	widgets.stability.set((data.stability or 100) / 100)
	widgets.stabilityLabel.Text = string.format("STABILITY %d%%", data.stability or 100)
	resetMeter()
	updatePips()
	local duration = math.max(0.5, data.duration or 1.5)
	markerTween = TweenService:Create(widgets.marker, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Position = UDim2.new(1, -4, 0, 0),
	})
	markerTween:Play()
end

local function feedbackFor(result)
	if not result then
		return
	end
	local tolerance = (roundData and roundData.tolerance) or 0.17
	if result.hit then
		if (result.delta or 1) <= tolerance * 0.35 then
			widgets.feedback.Text = "PERFECT CUT"
			widgets.feedback.TextColor3 = Theme.Color.Success
		else
			widgets.feedback.Text = "CLEAN HIT"
			widgets.feedback.TextColor3 = Theme.Color.Teal
		end
		if appRef.sound then
			appRef.sound("hit")
		end
		Effects.digHit(activeSite, result.roundsDone, result.rounds)
	else
		widgets.feedback.Text = "MISSED THE WINDOW"
		widgets.feedback.TextColor3 = Theme.Color.Danger
		if appRef.sound then
			appRef.sound("miss")
		end
	end
end

local function tap()
	if phase ~= "play" or not roundData or not armed then
		return
	end
	armed = false
	if markerTween then
		markerTween:Cancel()
		markerTween = nil
	end
	local elapsed = os.clock() - roundStart
	local pos = math.clamp(elapsed / math.max(0.5, roundData.duration or 1.5), 0, 1)
	widgets.marker.Position = UDim2.new(pos, -2, 0, 0)
	widgets.tap.Text = "TAP"
	local ok, data = appRef.request("Hit", { round = roundData.round, pos = pos })
	if not ok then
		local message = tostring(data and data.error or "")
		if string.find(message, "out of order") or string.find(message, "No extraction") then
			appRef.toast("Extraction ended. Scan the site again.", "warn")
			close()
			return
		end
		-- A transient failure: re-arm and let the next tap resolve.
		armed = true
		widgets.feedback.Text = "TAP NOT REGISTERED"
		widgets.feedback.TextColor3 = Theme.Color.Warning
		return
	end
	feedbackFor(data.previous or data)
	if data.done then
		showChoice(data)
	else
		task.delay(0.25, function()
			if phase == "play" then
				startRound(data)
			end
		end)
	end
end

function showChoice(data)
	setPhase("choose")
	roundData = nil
	armed = false
	widgets.stability.set((data.stability or 100) / 100)
	widgets.stabilityLabel.Text = string.format("STABILITY %d%%", data.stability or 100)
	widgets.roundLabel.Text = string.format("%d OF %d ROUNDS", data.rounds or 3, data.rounds or 3)
	widgets.careful.Visible = data.canCareful ~= false
	widgets.feedback.Text = "FINISH NOW, OR SPEND MORE TIME"
	widgets.feedback.TextColor3 = Theme.Color.TextMuted
end

-- Declared before finish uses it: the loot moment is defined below.
local startLoot = nil

local function finish()
	local ok, data = appRef.request("Finish")
	if ok and data then
		startLoot(data)
	end
end

local function careful()
	local ok, data = appRef.request("Careful")
	if ok and data then
		startRound(data)
	elseif data and data.error then
		widgets.careful.Visible = false
	end
end

-- The loot moment: the relic rises out of the ground, spins in the rarity
-- colour, then flies to the player. A tap skips straight to the card.
startLoot = function(data)
	lootSerial = lootSerial + 1
	local serial = lootSerial
	setPhase("loot")
	local site = activeSite
	local rarity = data.relic and data.relic.rarity
	Effects.digEnd(site)
	if appRef.sound then
		appRef.sound(Juice.cues.digDone)
	end
	local reduced = appRef.state and appRef.state.settings and appRef.state.settings.reducedMotion
	if reduced then
		if appRef.sound then
			appRef.sound(Juice.cueForRarity(rarity))
		end
		if serial == lootSerial and phase == "loot" then
			reveal(data)
		end
		return
	end
	Effects.loot(site, rarity, function()
		if serial == lootSerial and phase == "loot" then
			reveal(data)
		end
	end)
end

local function rarityColor(rarityId)
	local def = Rarities.get(rarityId)
	return def and def.color or Theme.Color.Text
end

local function showRevealBars()
	local relic = revealRelic
	if not relic then
		return
	end
	widgets.quality.set((relic.quality or 0) / 100)
	widgets.qualityLabel.Text = string.format("QUALITY %d", relic.quality or 0)
	widgets.condition.set((relic.condition or 0) / 100)
	widgets.conditionLabel.Text = string.format("CONDITION %d", relic.condition or 0)
end

function reveal(data)
	setPhase("reveal")
	roundData = nil
	armed = false
	revealRelic = data.relic
	local def = Relics.get(data.relic.id) or data.def
	revealDef = def
	local color = rarityColor(data.relic.rarity)
	widgets.revealAccent.BackgroundColor3 = color
	widgets.revealName.Text = string.upper(def and def.name or "RELIC")
	widgets.revealName.TextColor3 = color
	local rarityDef = Rarities.get(data.relic.rarity)
	widgets.revealRarity.Text = string.upper((rarityDef and rarityDef.name or data.relic.rarity) .. " · " .. (Families.get(def and def.family) and Families.get(def.family).name or ""))
	widgets.revealRarity.TextColor3 = color
	widgets.revealDesc.Text = def and def.desc or ""
	widgets.revealGrade.Text = "GRADE " .. Valuation.grade(data.relic.quality, data.relic.condition)
	local stats = appRef.state and appRef.state.derived or {}
	local sellMult = stats.sellMult or 1
	local researchMult = stats.researchMult or 1
	local breakdown = Valuation.breakdown(data.relic, def, sellMult)
	revealValue = breakdown.total
	local research = Valuation.researchPoints(data.relic, def, researchMult)
	widgets.revealValue.Text = "$" .. Util.formatCash(breakdown.total)
	widgets.revealBreakdown.Text = string.format(
		"BASE $%s · Q x%.2f · C x%.2f · UPGRADES x%.2f",
		Util.formatCash(breakdown.base),
		breakdown.qualityMultiplier,
		breakdown.conditionMultiplier,
		breakdown.sellMultiplier
	)
	widgets.revealResearch.Text = "+" .. Util.formatNumber(research) .. " RESEARCH IF STUDIED"
	widgets.lock.Text = data.relic.locked and "UNLOCK" or "LOCK"
	widgets.sell.Text = "SELL"
	confirmArmed = false
	showRevealBars()
	-- Reveal flash. Reduced motion skips it completely.
	local reduced = appRef.state and appRef.state.settings and appRef.state.settings.reducedMotion
	if widgets.flash and not reduced then
		widgets.flash.BackgroundTransparency = 0.62
		TweenService:Create(widgets.flash, TweenInfo.new(0.30), { BackgroundTransparency = 1 }):Play()
	end
end

local function close()
	gui.Enabled = false
	appRef.modalBlocked = false
	-- Drop any loot still in flight, so its callback cannot reopen the card.
	lootSerial = lootSerial + 1
	Effects.skipLoot()
	Effects.digEnd(activeSite)
	phase = "idle"
	activeSite = nil
	revealRelic = nil
	if card then
		card.Visible = true
	end
	if widgets.skipLoot then
		widgets.skipLoot.Visible = false
	end
	if markerTween then
		markerTween:Cancel()
		markerTween = nil
	end
end

local function decide(choice)
	if not revealRelic then
		return
	end
	local uid = revealRelic.uid
	if choice == "sell" then
		if revealValue >= Balance.Economy.sellConfirmThreshold and not confirmArmed then
			confirmArmed = true
			confirmToken = confirmToken + 1
			local token = confirmToken
			widgets.sell.Text = "CONFIRM SELL"
			task.delay(4, function()
				if token == confirmToken and phase == "reveal" then
					confirmArmed = false
					widgets.sell.Text = "SELL"
				end
			end)
			return
		end
		confirmArmed = false
	end
	local ok, data = appRef.request("Decide", { uid = uid, choice = choice })
	if not ok then
		return
	end
	if choice == "sell" then
		appRef.toast("Sold for $" .. Util.formatCash(data.cash) .. ".", "success")
		if appRef.sound then
			appRef.sound("sell")
		end
		if appRef.ui.cashGain then
			appRef.ui.cashGain(data.cash)
		end
	elseif choice == "research" then
		appRef.toast("Studied for +" .. Util.formatNumber(data.research) .. " research.", "success")
		if appRef.sound then
			appRef.sound("study")
		end
	elseif choice == "display" then
		appRef.toast("Displayed in slot " .. tostring(data.slot) .. ".", "success")
		if appRef.sound then
			appRef.sound("claim")
		end
	end
	close()
end

function Extraction.begin(data, site)
	if phase ~= "idle" then
		return
	end
	activeSite = site
	gui.Enabled = true
	appRef.modalBlocked = true
	if appRef.sound then
		appRef.sound(Juice.cues.dig)
	end
	Effects.digBegin(site)
	local siteDef = site and SiteTypes.get(site.type)
	widgets.siteLabel.Text = string.upper(siteDef and siteDef.name or "SITE")
	widgets.revealFrame.Visible = false
	widgets.choiceRow.Visible = false
	startRound(data)
end

function Extraction.init(app)
	appRef = app
	gui = app.ensureGui("ExtractionUI", 20, "Extraction")
	gui.Enabled = false
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)

	local root = UIBuild.new("Frame", {
		Parent = gui,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	})
	local backdrop = UIBuild.new("Frame", {
		Parent = root,
		BackgroundColor3 = Theme.Color.Void,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Active = true,
	})
	card = UIBuild.new("Frame", {
		Parent = root,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(0.96, 0, 1, -24),
		BackgroundColor3 = Theme.Color.Panel,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	UIBuild.corner(card, Theme.Radius.Card)
	UIBuild.stroke(card, Theme.Color.Line, 1)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(600, 344)
	constraint.MinSize = Vector2.new(280, 300)
	constraint.Parent = card

	local header = UIBuild.new("Frame", {
		Parent = card,
		BackgroundColor3 = Theme.Color.PanelAlt,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 40),
	})
	widgets.flash = UIBuild.new("Frame", {
		Parent = card,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
	})
	UIBuild.text({
		Parent = header,
		Text = "FIELD EXTRACTION",
		Font = Theme.Font.Display,
		TextSize = 15,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(0.6, -12, 0, 24),
	})
	widgets.siteLabel = UIBuild.text({
		Parent = header,
		Text = "SITE",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(0.6, 0, 0, 12),
		Size = UDim2.new(0.26, 0, 0, 16),
	})
	-- Skip control for the loot moment. It sits outside the card, because the
	-- card hides while the relic rises.
	widgets.skipLoot = UIBuild.button(root, "TAP TO SKIP", {
		style = "ghost",
		size = UDim2.fromOffset(200, 56),
		position = UDim2.new(0.5, -100, 1, -96),
		height = 56,
		textSize = 12,
	})
	widgets.skipLoot.Visible = false
	widgets.skipLoot.Activated:Connect(function()
		Effects.skipLoot()
	end)

	local abort = UIBuild.button(header, "ABORT", {
		style = "ghost",
		size = UDim2.fromOffset(64, 24),
		position = UDim2.new(1, -72, 0, 8),
		textSize = 9,
	})
	abort.Activated:Connect(function()
		if phase == "reveal" then
			close()
			return
		end
		appRef.request("Abort")
		close()
	end)

	widgets.playFrame = UIBuild.new("Frame", {
		Parent = card,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 1, -40),
	})

	widgets.roundLabel = UIBuild.text({
		Parent = widgets.playFrame,
		Text = "ROUND 1 OF 3",
		Font = Theme.Font.Display,
		TextSize = 12,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(0.5, 0, 0, 16),
	})
	for index = 1, 5 do
		widgets.pips = widgets.pips or {}
		local pip = UIBuild.new("Frame", {
			Parent = widgets.playFrame,
			BackgroundColor3 = Theme.Color.LineSoft,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(20, 4),
			Position = UDim2.new(1, -12 - (6 - index) * 24, 0, 12),
		})
		UIBuild.corner(pip, UDim.new(1, 0))
		table.insert(widgets.pips, pip)
	end

	local track = UIBuild.new("Frame", {
		Parent = widgets.playFrame,
		BackgroundColor3 = Color3.fromRGB(38, 44, 52),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -24, 0, 44),
		ClipsDescendants = true,
	})
	UIBuild.corner(track, Theme.Radius.Small)
	UIBuild.stroke(track, Theme.Color.LineSoft, 1)
	for tick = 1, 9 do
		local mark = UIBuild.new("Frame", {
			Parent = track,
			BackgroundColor3 = Theme.Color.LineSoft,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 1, 0.5, 0),
			Position = UDim2.new(tick / 10, 0, 0.25, 0),
		})
		mark.BackgroundTransparency = 0.4
	end
	widgets.zone = UIBuild.new("Frame", {
		Parent = track,
		BackgroundColor3 = Theme.Color.Amber,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.new(0.3, 0, 1, 0),
		Position = UDim2.new(0.35, 0, 0, 0),
	})
	UIBuild.stroke(widgets.zone, Theme.Color.Amber, 2)
	widgets.marker = UIBuild.new("Frame", {
		Parent = track,
		BackgroundColor3 = Theme.Color.Text,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 4, 1, 0),
		Position = UDim2.fromOffset(0, 0),
	})

	widgets.feedback = UIBuild.text({
		Parent = widgets.playFrame,
		Text = "",
		Font = Theme.Font.Display,
		TextSize = 13,
		TextColor3 = Theme.Color.TextMuted,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(12, 78),
		Size = UDim2.new(1, -24, 0, 18),
	})

	widgets.stability = UIBuild.bar(widgets.playFrame, {
		size = UDim2.new(1, -24, 0, 8),
		color = Theme.Color.Teal,
	})
	widgets.stability.track.Position = UDim2.fromOffset(12, 104)
	widgets.stability.track.Size = UDim2.new(1, -24, 0, 8)
	widgets.stabilityLabel = UIBuild.text({
		Parent = widgets.playFrame,
		Text = "STABILITY 100%",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(12, 112),
		Size = UDim2.new(1, -24, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	widgets.tap = UIBuild.button(widgets.playFrame, "TAP", {
		style = "primary",
		size = UDim2.new(1, -24, 0, 72),
		position = UDim2.fromOffset(12, 140),
		height = 72,
		textSize = 26,
	})
	widgets.tap.Activated:Connect(tap)

	widgets.hint = UIBuild.text({
		Parent = widgets.playFrame,
		Text = "Tap when the marker crosses the amber window. Space or (A) also works.",
		TextSize = 10,
		TextColor3 = Theme.Color.TextDim,
		Position = UDim2.fromOffset(12, 218),
		Size = UDim2.new(1, -24, 0, 28),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	widgets.choiceRow = UIBuild.new("Frame", {
		Parent = widgets.playFrame,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 140),
		Size = UDim2.new(1, 0, 0, 100),
		Visible = false,
	})
	widgets.finish = UIBuild.button(widgets.choiceRow, "FINISH NOW", {
		style = "primary",
		size = UDim2.new(0.5, -12, 0, 56),
		position = UDim2.fromOffset(12, 0),
		height = 56,
	})
	widgets.careful = UIBuild.button(widgets.choiceRow, "CAREFUL +2 ROUNDS", {
		style = "teal",
		size = UDim2.new(0.5, -12, 0, 56),
		position = UDim2.new(0.5, 0, 0, 0),
		height = 56,
		textSize = 13,
	})
	widgets.finish.Activated:Connect(finish)
	widgets.careful.Activated:Connect(careful)
	UIBuild.text({
		Parent = widgets.choiceRow,
		Text = "Finishing now keeps what you have. Careful rounds add quality but misses lower stability.",
		TextSize = 10,
		TextColor3 = Theme.Color.TextDim,
		Position = UDim2.fromOffset(12, 66),
		Size = UDim2.new(1, -24, 0, 28),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	-- Reveal card ------------------------------------------------------------
	widgets.revealFrame = UIBuild.new("Frame", {
		Parent = card,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 1, -40),
		Visible = false,
	})
	widgets.revealAccent = UIBuild.new("Frame", {
		Parent = widgets.revealFrame,
		BackgroundColor3 = Theme.Color.Amber,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 4, 0, 118),
		Position = UDim2.fromOffset(10, 8),
	})
	widgets.revealName = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "RELIC",
		Font = Theme.Font.Display,
		TextSize = 20,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(22, 6),
		Size = UDim2.new(1, -110, 0, 26),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	widgets.revealRarity = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "RARITY",
		TextSize = 10,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(22, 30),
		Size = UDim2.new(1, -110, 0, 14),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	widgets.revealDesc = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "",
		TextSize = 11,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(22, 46),
		Size = UDim2.new(1, -40, 0, 34),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	widgets.revealGrade = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "GRADE A",
		Font = Theme.Font.Display,
		TextSize = 18,
		TextColor3 = Theme.Color.Teal,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -110, 0, 8),
		Size = UDim2.fromOffset(98, 24),
	})

	widgets.quality = UIBuild.bar(widgets.revealFrame, { color = Theme.Color.Teal })
	widgets.quality.track.Position = UDim2.fromOffset(22, 88)
	widgets.quality.track.Size = UDim2.new(0.5, -30, 0, 8)
	widgets.qualityLabel = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "QUALITY 0",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(22, 96),
		Size = UDim2.new(0.5, -30, 0, 12),
	})
	widgets.condition = UIBuild.bar(widgets.revealFrame, { color = Theme.Color.Amber })
	widgets.condition.track.Position = UDim2.new(0.5, 0, 0, 88)
	widgets.condition.track.Size = UDim2.new(0.5, -30, 0, 8)
	widgets.conditionLabel = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "CONDITION 0",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.new(0.5, 0, 0, 96),
		Size = UDim2.new(0.5, -30, 0, 12),
	})

	widgets.revealValue = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "$0",
		Font = Theme.Font.Display,
		TextSize = 22,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(22, 116),
		Size = UDim2.fromOffset(150, 26),
	})
	widgets.revealBreakdown = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "",
		TextSize = 9,
		TextColor3 = Theme.Color.TextDim,
		Position = UDim2.fromOffset(22, 142),
		Size = UDim2.new(1, -40, 0, 14),
	})
	widgets.revealResearch = UIBuild.text({
		Parent = widgets.revealFrame,
		Text = "",
		TextSize = 9,
		TextColor3 = Theme.Color.Teal,
		Position = UDim2.fromOffset(22, 156),
		Size = UDim2.new(1, -40, 0, 14),
	})

	widgets.sell = UIBuild.button(widgets.revealFrame, "SELL", {
		style = "primary",
		size = UDim2.new(0.34, -14, 0, 56),
		position = UDim2.fromOffset(12, 178),
		height = 56,
	})
	widgets.research = UIBuild.button(widgets.revealFrame, "RESEARCH", {
		style = "teal",
		size = UDim2.new(0.34, -14, 0, 56),
		position = UDim2.new(0.34, -2, 0, 178),
		height = 56,
	})
	widgets.display = UIBuild.button(widgets.revealFrame, "DISPLAY", {
		style = "ghost",
		size = UDim2.new(0.34, -6, 0, 56),
		position = UDim2.new(0.68, 0, 0, 178),
		height = 56,
	})
	app.tutorialTargets.sell = widgets.sell
	app.tutorialTargets.research = widgets.research
	widgets.sell.Activated:Connect(function()
		decide("sell")
	end)
	widgets.research.Activated:Connect(function()
		decide("research")
	end)
	widgets.display.Activated:Connect(function()
		decide("display")
	end)

	widgets.keep = UIBuild.button(widgets.revealFrame, "KEEP IN BAG", {
		style = "ghost",
		size = UDim2.new(0.6, -12, 0, 48),
		position = UDim2.fromOffset(12, 244),
		height = 48,
		textSize = 11,
	})
	widgets.lock = UIBuild.button(widgets.revealFrame, "LOCK", {
		style = "ghost",
		size = UDim2.new(0.4, -12, 0, 48),
		position = UDim2.new(0.6, 0, 0, 244),
		height = 48,
		textSize = 11,
	})
	widgets.keep.Activated:Connect(close)
	widgets.lock.Activated:Connect(function()
		if not revealRelic then
			return
		end
		local ok, data = appRef.request("Lock", { uid = revealRelic.uid })
		if ok and data then
			revealRelic.locked = data.locked
			widgets.lock.Text = data.locked and "UNLOCK" or "LOCK"
			appRef.toast(data.locked and "Relic locked. It cannot be sold or studied." or "Relic unlocked.", "info")
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or phase == "idle" then
			return
		end
		if phase == "loot" then
			if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA then
				Effects.skipLoot()
			end
			return
		end
		if phase ~= "play" then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
			tap()
		elseif input.KeyCode == Enum.KeyCode.ButtonA then
			tap()
		end
	end)

	app.onState(function()
		if phase == "reveal" then
			showRevealBars()
		end
	end)
end

return Extraction
