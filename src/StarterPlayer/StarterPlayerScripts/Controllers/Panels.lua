--!nocheck
-- Panels: map, relic catalogue, equipment, research, outpost, contracts,
-- profile and settings. Every visible button is wired to a server action or a
-- local view change. Nothing here invents a feature.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)
local Util = require(ReplicatedStorage.Shared.Util)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Valuation = require(ReplicatedStorage.Shared.Valuation)
local Rarities = require(ReplicatedStorage.DataDefinitions.Rarities)
local Relics = require(ReplicatedStorage.DataDefinitions.Relics)
local Families = require(ReplicatedStorage.DataDefinitions.Families)
local SiteTypes = require(ReplicatedStorage.DataDefinitions.SiteTypes)
local Equipment = require(ReplicatedStorage.Config.Equipment)
local Research = require(ReplicatedStorage.Config.Research)
local Contracts = require(ReplicatedStorage.Config.Contracts)
local Regions = require(ReplicatedStorage.Config.Regions)
local Outpost = require(ReplicatedStorage.Config.Outpost)
local Balance = require(ReplicatedStorage.Config.Balance)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local PrestigeMath = require(ReplicatedStorage.Shared.Prestige)
local Settings = require(ReplicatedStorage.Shared.Settings)

local Panels = {}

local appRef = nil
local panels = {}
local catalogueFilter = { family = "all", rarity = "all", owned = "all" }
-- The last prestige preview the server sent. Cleared on confirm or cancel.
local prestigePreview = nil

local function clearBody(body)
	UIBuild.clearBody(body)
end

local function section(body, title, subtitle)
	local frame = UIBuild.new("Frame", {
		Parent = body,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 30),
	})
	UIBuild.text({
		Parent = frame,
		Text = string.upper(title),
		Font = Theme.Font.Display,
		TextSize = 15,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(2, 4),
		Size = UDim2.new(1, 0, 0, 20),
	})
	if subtitle then
		UIBuild.text({
			Parent = frame,
			Text = subtitle,
			TextSize = 10,
			TextColor3 = Theme.Color.TextMuted,
			Position = UDim2.fromOffset(2, 22),
			Size = UDim2.new(1, 0, 0, 14),
		})
	end
	return frame
end

local function card(parent, height)
	local frame = UIBuild.new("Frame", {
		Parent = parent,
		BackgroundColor3 = Theme.Color.PanelAlt,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height or 70),
		ClipsDescendants = true,
	})
	UIBuild.corner(frame, Theme.Radius.Small)
	UIBuild.stroke(frame, Theme.Color.LineSoft, 1)
	return frame
end

local function statPair(parent, caption, value, offsetX, offsetY, width)
	UIBuild.text({
		Parent = parent,
		Text = string.upper(caption),
		TextSize = 9,
		TextColor3 = Theme.Color.TextDim,
		Position = UDim2.fromOffset(offsetX, offsetY),
		Size = UDim2.fromOffset(width or 100, 12),
	})
	UIBuild.text({
		Parent = parent,
		Text = value,
		Font = Theme.Font.Display,
		TextSize = 14,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(offsetX, offsetY + 12),
		Size = UDim2.fromOffset(width or 100, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
end

-- MAP -----------------------------------------------------------------------
local function oddsLine(def)
	local total = Regions.weightTotal(def.rarityWeights)
	local parts = {}
	for _, rarityId in ipairs(Rarities.order) do
		local weight = def.rarityWeights and def.rarityWeights[rarityId]
		if weight and weight > 0 then
			local percent = weight / total * 100
			local text
			if percent >= 10 then
				text = string.format("%.0f%%", percent)
			elseif percent >= 1 then
				text = string.format("%.1f%%", percent)
			else
				text = string.format("%.2f%%", percent)
			end
			table.insert(parts, string.sub(string.upper(Rarities.get(rarityId).name), 1, 1) .. " " .. text)
		end
	end
	return table.concat(parts, "  ")
end

local function requirementLine(def)
	if not def.unlock then
		return "Open from the start"
	end
	local bits = {}
	if def.unlock.cash and def.unlock.cash > 0 then
		table.insert(bits, "$" .. Util.formatNumber(def.unlock.cash))
	end
	if def.unlock.equipment then
		local gear = Equipment.get(def.unlock.equipment)
		table.insert(bits, gear and gear.name or def.unlock.equipment)
	end
	if def.unlock.research then
		local node = Research.get(def.unlock.research)
		table.insert(bits, "Research: " .. (node and node.name or def.unlock.research))
	end
	return table.concat(bits, " · ")
end

local function progressBar(parent, caption, value, total, color, offsetY)
	local row = UIBuild.new("Frame", {
		Parent = parent,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(12, offsetY),
	})
	UIBuild.text({
		Parent = row,
		Text = string.upper(caption),
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Size = UDim2.new(1, -92, 0, 11),
	})
	UIBuild.text({
		Parent = row,
		Text = string.format("%d/%d", value, total),
		TextSize = 9,
		TextColor3 = Theme.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -84, 0, 0),
		Size = UDim2.fromOffset(84, 11),
	})
	local bar = UIBuild.bar(row, { size = UDim2.new(1, -12, 0, 6), color = color })
	bar.track.Position = UDim2.fromOffset(0, 13)
	bar.track.Size = UDim2.new(1, -12, 0, 6)
	bar.set(total > 0 and value / total or 0)
	return row
end

local function renderMap(state)
	local panel = panels.MapUI
	clearBody(panel.modal.body)
	local body = panel.modal.body
	local region = Regions.get(state.region) or Regions.get("meadowlands")
	panel.modal.subtitle.Text = region.blurb

	-- Region progress: sites surveyed, relics found, family sets completed.
	local progress = state.regionProgress or {}
	local foundProgress = UIBuild.new("Frame", {
		Parent = body,
		BackgroundColor3 = Theme.Color.Panel,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 106),
	})
	UIBuild.corner(foundProgress, Theme.Radius.Small)
	UIBuild.stroke(foundProgress, Theme.Color.LineSoft, 1)
	UIBuild.text({
		Parent = foundProgress,
		Text = string.upper(region.name) .. " PROGRESS",
		Font = Theme.Font.Display,
		TextSize = 12,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -24, 0, 16),
	})
	progressBar(foundProgress, "Sites surveyed", progress.surveyed or 0, progress.sitesTotal or 0, Theme.Color.Teal, 24)
	progressBar(foundProgress, "Relics found", progress.found or 0, progress.poolSize or 0, Theme.Color.Amber, 52)
	progressBar(foundProgress, "Family sets", progress.setsCompleted or 0, progress.setsTotal or 0, Theme.Color.Success, 80)

	if region.zones then
		section(body, region.name .. " zones", "Sites are called out by type. Locked zones hide their sites.")
	end
	for _, zoneId in ipairs({ "fields", "creek" }) do
		local zone = region.zones and region.zones[zoneId]
		if zone then
			local active = 0
			local total = 0
			for _, site in ipairs(state.sites or {}) do
				if site.zone == zoneId then
					total = total + 1
					if site.active then
						active = active + 1
					end
				end
			end
			local unlocked = state.zones and state.zones[zoneId] == true or (zone.lockedByDefault == false)
			local row = card(body, 74)
			UIBuild.text({
				Parent = row,
				Text = string.upper(zone.name),
				Font = Theme.Font.Display,
				TextSize = 14,
				TextColor3 = Theme.Color.Text,
				Position = UDim2.fromOffset(12, 8),
				Size = UDim2.new(0.6, 0, 0, 20),
			})
			UIBuild.text({
				Parent = row,
				Text = zone.blurb .. string.format("  %d/%d sites listed.", active, total),
				TextSize = 10,
				TextColor3 = Theme.Color.TextMuted,
				Position = UDim2.fromOffset(12, 30),
				Size = UDim2.new(1, -140, 0, 30),
				TextWrapped = true,
			})
			if unlocked then
				UIBuild.chip(row, "Open", Theme.Color.TealDim, {
					size = UDim2.fromOffset(76, 26),
					position = UDim2.new(1, -92, 0, 12),
				})
			else
				local unlock = UIBuild.button(row, "Unlock", {
					style = "primary",
					size = UDim2.fromOffset(88, 34),
					position = UDim2.new(1, -100, 0, 10),
					textSize = 11,
				})
				unlock.Activated:Connect(function()
					appRef.request("UnlockZone", { zoneId = zoneId })
				end)
			end
		end
	end

	section(body, "Regions", "Each card shows the lock, the requirement, the published odds and what the region is known for.")
	for _, id in ipairs(Regions.order) do
		local def = Regions.get(id)
		local here = state.region == id
		local unlocked = state.regions and state.regions[id] == true or id == "meadowlands"
		local row = card(body, here and 232 or 164)
		UIBuild.text({
			Parent = row,
			Text = string.upper(def.name),
			Font = Theme.Font.Display,
			TextSize = 14,
			TextColor3 = here and Theme.Color.Amber or Theme.Color.Text,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -150, 0, 20),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if here then
			UIBuild.chip(row, "You are here", Theme.Color.AmberDim, {
				size = UDim2.fromOffset(112, 24),
				position = UDim2.new(1, -124, 0, 10),
			})
		elseif unlocked then
			UIBuild.chip(row, "Open", Theme.Color.TealDim, {
				size = UDim2.fromOffset(70, 24),
				position = UDim2.new(1, -82, 0, 10),
			})
		else
			UIBuild.chip(row, "Locked", Theme.Color.PanelAlt, {
				size = UDim2.fromOffset(70, 24),
				position = UDim2.new(1, -82, 0, 10),
				textColor = Theme.Color.TextDim,
			})
		end
		UIBuild.text({
			Parent = row,
			Text = def.knownFor or def.blurb,
			TextSize = 10,
			TextColor3 = Theme.Color.TextMuted,
			Position = UDim2.fromOffset(12, 30),
			Size = UDim2.new(1, -24, 0, 24),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		UIBuild.text({
			Parent = row,
			Text = oddsLine(def),
			TextSize = 9,
			TextColor3 = Theme.Color.Teal,
			Position = UDim2.fromOffset(12, 54),
			Size = UDim2.new(1, -120, 0, 14),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})

		if here then
			progressBar(row, "Sites surveyed", progress.surveyed or 0, progress.sitesTotal or 0, Theme.Color.Teal, 74)
			progressBar(row, "Relics found", progress.found or 0, progress.poolSize or 0, Theme.Color.Amber, 100)
			progressBar(row, "Family sets", progress.setsCompleted or 0, progress.setsTotal or 0, Theme.Color.Success, 126)
			local returnButton = UIBuild.button(row, "Return to the outpost", {
				style = "teal",
				size = UDim2.new(1, -24, 0, 40),
				position = UDim2.fromOffset(12, 158),
				height = 40,
				textSize = 11,
			})
			returnButton.Activated:Connect(function()
				appRef.request("ReturnToOutpost")
				appRef.closePanel()
			end)
		else
			if not unlocked then
				UIBuild.text({
					Parent = row,
					Text = "Requires: " .. requirementLine(def),
					TextSize = 9,
					TextColor3 = Theme.Color.Warning,
					Position = UDim2.fromOffset(12, 72),
					Size = UDim2.new(1, -140, 0, 26),
					TextWrapped = true,
					TextYAlignment = Enum.TextYAlignment.Top,
				})
				UIBuild.text({
					Parent = row,
					Text = def.blurb,
					TextSize = 9,
					TextColor3 = Theme.Color.TextDim,
					Position = UDim2.fromOffset(12, 100),
					Size = UDim2.new(1, -140, 0, 22),
					TextWrapped = true,
				})
				local unlockButton = UIBuild.button(row, "Unlock", {
					style = "primary",
					size = UDim2.new(1, -24, 0, 36),
					position = UDim2.fromOffset(12, 124),
					height = 36,
					textSize = 11,
				})
				unlockButton.Activated:Connect(function()
					appRef.request("UnlockRegion", { regionId = id })
				end)
			else
				local travel = UIBuild.button(row, "Travel", {
					style = "primary",
					size = UDim2.new(1, -24, 0, 38),
					position = UDim2.fromOffset(12, 108),
					height = 38,
					textSize = 11,
				})
				travel.Activated:Connect(function()
					appRef.request("Travel", { regionId = id })
					appRef.closePanel()
				end)
			end
		end
	end

	section(body, "Published odds in " .. region.name, "Base chances before your luck bonus. Deeper regions weight the rarer tiers.")
	local total = Regions.weightTotal(region.rarityWeights)
	for _, rarityId in ipairs(Rarities.order) do
		local weight = region.rarityWeights and region.rarityWeights[rarityId]
		if weight then
			local def = Rarities.get(rarityId)
			local line = UIBuild.new("Frame", {
				Parent = body,
				BackgroundColor3 = Theme.Color.Panel,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 26),
			})
			UIBuild.corner(line, Theme.Radius.Small)
			UIBuild.chip(line, def.name, def.color, {
				size = UDim2.fromOffset(120, 20),
				position = UDim2.fromOffset(6, 3),
				textColor = Theme.contrastText(def.color),
			})
			UIBuild.text({
				Parent = line,
				Text = Rarities.formatChance(weight, total),
				TextSize = 11,
				TextColor3 = Theme.Color.Text,
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -90, 0, 3),
				Size = UDim2.fromOffset(80, 20),
			})
		end
	end
end

-- CATALOGUE -----------------------------------------------------------------
local function renderCatalogue(state)
	local panel = panels.CatalogueUI
	clearBody(panel.modal.body)
	local body = panel.modal.body
	local discovered = state.discovered or {}
	local foundCount = 0
	for _ in pairs(discovered) do
		foundCount = foundCount + 1
	end
	panel.modal.subtitle.Text = string.format("%d of %d relics recorded. Region pools decide what a site can give.", foundCount, Relics.count)

	-- Filters: two cycling buttons plus three status buttons. Cycling keeps
	-- every control on screen at phone widths.
	local filters = UIBuild.new("Frame", {
		Parent = body,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 34),
	})
	local filterLayout = UIBuild.list(filters, 6, true)
	filterLayout.VerticalAlignment = Enum.VerticalAlignment.Center

	local familyOrder = { "all" }
	for _, id in ipairs(Families.order) do
		table.insert(familyOrder, id)
	end
	local familyLabel = "ALL"
	for _, id in ipairs(familyOrder) do
		if id == catalogueFilter.family then
			familyLabel = id == "all" and "ALL" or string.upper(Families.get(id).short)
		end
	end
	local familyButton = UIBuild.button(filters, "FAMILY: " .. familyLabel, {
		style = catalogueFilter.family ~= "all" and "primary" or "ghost",
		size = UDim2.fromOffset(206, 30),
		textSize = 9,
		height = 30,
	})
	familyButton.Activated:Connect(function()
		local current = 1
		for index, id in ipairs(familyOrder) do
			if id == catalogueFilter.family then
				current = index
			end
		end
		catalogueFilter.family = familyOrder[(current % #familyOrder) + 1]
		renderCatalogue(appRef.state)
	end)

	local rarityOrder = { "all" }
	for _, id in ipairs(Rarities.order) do
		table.insert(rarityOrder, id)
	end
	local rarityLabel = "ALL"
	for _, id in ipairs(rarityOrder) do
		if id == catalogueFilter.rarity then
			rarityLabel = id == "all" and "ALL" or string.upper(Rarities.get(id).name)
		end
	end
	local rarityButton = UIBuild.button(filters, "RARITY: " .. rarityLabel, {
		style = catalogueFilter.rarity ~= "all" and "primary" or "ghost",
		size = UDim2.fromOffset(196, 30),
		textSize = 9,
		height = 30,
	})
	rarityButton.Activated:Connect(function()
		local current = 1
		for index, id in ipairs(rarityOrder) do
			if id == catalogueFilter.rarity then
				current = index
			end
		end
		catalogueFilter.rarity = rarityOrder[(current % #rarityOrder) + 1]
		renderCatalogue(appRef.state)
	end)

	local statusRow = UIBuild.new("Frame", {
		Parent = body,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 34),
	})
	local statusLayout = UIBuild.list(statusRow, 6, true)
	statusLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	local function statusButton(text, value, width)
		local button = UIBuild.button(statusRow, text, {
			style = catalogueFilter.owned == value and "teal" or "ghost",
			size = UDim2.fromOffset(width or 84, 30),
			textSize = 10,
			height = 30,
		})
		button.Activated:Connect(function()
			catalogueFilter.owned = value
			renderCatalogue(appRef.state)
		end)
	end
	statusButton("All", "all", 62)
	statusButton("Found", "found", 84)
	statusButton("Unfound", "unfound", 96)

	local shown = 0
	for _, def in ipairs(Relics.list) do
		local record = discovered[def.id]
		local familyOk = catalogueFilter.family == "all" or def.family == catalogueFilter.family
		local rarityOk = catalogueFilter.rarity == "all" or def.rarity == catalogueFilter.rarity
		local ownedOk = catalogueFilter.owned == "all"
			or (catalogueFilter.owned == "found" and record ~= nil)
			or (catalogueFilter.owned == "unfound" and record == nil)
		if familyOk and rarityOk and ownedOk then
			shown = shown + 1
			local rarityDef = Rarities.get(def.rarity)
			local familyDef = Families.get(def.family)
			local row = card(body, 66)
			local swatch = UIBuild.new("Frame", {
				Parent = row,
				BackgroundColor3 = record and rarityDef.color or Theme.Color.Raised,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(34, 34),
				Position = UDim2.fromOffset(10, 12),
			})
			UIBuild.corner(swatch, Theme.Radius.Small)
			UIBuild.stroke(swatch, rarityDef.color, 1)
			UIBuild.text({
				Parent = swatch,
				Text = record and string.sub(string.upper(def.name), 1, 1) or "?",
				Font = Theme.Font.Display,
				TextSize = 16,
				TextColor3 = record and Theme.contrastText(rarityDef.color) or Theme.Color.TextDim,
				TextXAlignment = Enum.TextXAlignment.Center,
				Size = UDim2.fromScale(1, 1),
			})

			UIBuild.text({
				Parent = row,
				Text = record and string.upper(def.name) or "UNIDENTIFIED " .. string.upper(familyDef.short),
				Font = Theme.Font.Display,
				TextSize = 13,
				TextColor3 = record and Theme.Color.Text or Theme.Color.TextDim,
				Position = UDim2.fromOffset(54, 8),
				Size = UDim2.new(1, -220, 0, 18),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			UIBuild.text({
				Parent = row,
				Text = string.format(
					"%s · %s · %s",
					familyDef.short,
					rarityDef.name,
					Regions.get(def.regions[1]) and Regions.get(def.regions[1]).name or def.regions[1]
				),
				TextSize = 9,
				TextColor3 = Theme.Color.TextMuted,
				Position = UDim2.fromOffset(54, 26),
				Size = UDim2.new(1, -220, 0, 14),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			UIBuild.text({
				Parent = row,
				Text = record
					and string.format("BEST Q%d · C%d · FOUND %d", record.bestQuality, record.bestCondition, record.count)
					or "Not yet found",
				TextSize = 9,
				TextColor3 = record and Theme.Color.Teal or Theme.Color.TextDim,
				Position = UDim2.fromOffset(54, 42),
				Size = UDim2.new(1, -220, 0, 14),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})

			if record then
				local fav = UIBuild.button(row, record.favourite and "STARRED" or "STAR", {
					style = record.favourite and "primary" or "ghost",
					size = UDim2.fromOffset(88, 30),
					position = UDim2.new(1, -100, 0, 10),
					textSize = 9,
					height = 30,
				})
				fav.Activated:Connect(function()
					local ok = appRef.request("Favourite", { relicId = def.id })
					if ok then
						renderCatalogue(appRef.state)
					end
				end)
			end
			UIBuild.text({
				Parent = row,
				Text = record and string.format("$%s", Util.formatNumber(def.baseValue)) or "???",
				TextSize = 10,
				TextColor3 = record and Theme.Color.Amber or Theme.Color.TextDim,
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -220, 0, 44),
				Size = UDim2.fromOffset(60, 14),
			})
		end
	end
	UIBuild.text({
		Parent = body,
		Text = string.format("%d relics match this filter.", shown),
		TextSize = 10,
		TextColor3 = Theme.Color.TextDim,
		Size = UDim2.new(1, 0, 0, 18),
	})
end

-- EQUIPMENT -----------------------------------------------------------------
local function renderEquipment(state)
	local panel = panels.EquipmentUI
	clearBody(panel.modal.body)
	local body = panel.modal.body
	local stats = state.derived or {}
	panel.modal.subtitle.Text = string.format("Cash $%s · scan range %d · carry %d · window %.2f",
		Util.formatCash(state.cash), math.floor(stats.scanRange or 0), stats.carry or 0, stats.tolerance or 0)

	for _, line in ipairs(Equipment.lines) do
		section(body, line.name, line.hint)
		for _, id in ipairs(Equipment.order) do
			local def = Equipment.get(id)
			if def.line == line.id then
				local owned = state.equipment.owned[id] == true
				local row = card(body, 92)
				UIBuild.text({
					Parent = row,
					Text = string.upper(def.name),
					Font = Theme.Font.Display,
					TextSize = 14,
					TextColor3 = owned and Theme.Color.Teal or Theme.Color.Text,
					Position = UDim2.fromOffset(12, 8),
					Size = UDim2.new(1, -190, 0, 18),
					TextTruncate = Enum.TextTruncate.AtEnd,
				})
				UIBuild.text({
					Parent = row,
					Text = def.blurb,
					TextSize = 10,
					TextColor3 = Theme.Color.TextMuted,
					Position = UDim2.fromOffset(12, 26),
					Size = UDim2.new(1, -190, 0, 26),
					TextWrapped = true,
				})
				-- Comparison for the most useful stat on this upgrade.
				local comparison = nil
				for _, key in ipairs(Equipment.StatOrder) do
					local value = def.mods and def.mods[key]
					if value and value ~= 0 then
						local current = stats[key] or 0
						local nextStats = Stats.withEquipment(state, id)
						local nextValue = nextStats[key] or 0
						local info = Equipment.StatNames[key]
						if info then
							local function fmt(v)
								if info.percent then
									return math.floor(v * 100 + 0.5) .. "%"
								end
								if v == math.floor(v) then
									return tostring(math.floor(v))
								end
								return string.format("%.2f", v)
							end
							comparison = string.format("%s  %s → %s", info.name, fmt(current), fmt(nextValue))
						end
						break
					end
				end
				UIBuild.text({
					Parent = row,
					Text = comparison or "No stat change",
					TextSize = 10,
					TextColor3 = Theme.Color.Teal,
					Position = UDim2.fromOffset(12, 54),
					Size = UDim2.new(1, -190, 0, 14),
				})
				local requirement = nil
				if def.requires and not state.equipment.owned[def.requires] then
					requirement = "Needs " .. (Equipment.get(def.requires).name)
				elseif def.requiresResearch and not state.research.completed[def.requiresResearch] then
					requirement = "Needs research: " .. (Research.get(def.requiresResearch) and Research.get(def.requiresResearch).name or "")
				elseif def.requiresStation then
					local level = state.outpost.stations[def.requiresStation.station] or 1
					if level < def.requiresStation.level then
						requirement = string.format("Needs %s Lv%d", Outpost.get(def.requiresStation.station).name, def.requiresStation.level)
					end
				end
				UIBuild.text({
					Parent = row,
					Text = requirement or string.format("Tier %d", def.tier),
					TextSize = 9,
					TextColor3 = requirement and Theme.Color.Warning or Theme.Color.TextDim,
					Position = UDim2.fromOffset(12, 70),
					Size = UDim2.new(1, -190, 0, 14),
					TextTruncate = Enum.TextTruncate.AtEnd,
				})
				if owned then
					UIBuild.chip(row, "Installed", Theme.Color.TealDim, {
						size = UDim2.fromOffset(96, 28),
						position = UDim2.new(1, -110, 0, 30),
					})
				else
					local affordable = state.cash >= def.cost and requirement == nil
					local buy = UIBuild.button(row, def.cost == 0 and "Free" or ("Buy $" .. Util.formatNumber(def.cost)), {
						style = affordable and "primary" or "ghost",
						size = UDim2.fromOffset(120, 38),
						position = UDim2.new(1, -134, 0, 26),
						textSize = 10,
						height = 38,
					})
					buy.Activated:Connect(function()
						local ok = appRef.request("BuyEquipment", { id = def.id })
						if ok and appRef.sound then
							appRef.sound("purchase")
						end
					end)
				end
			end
		end
	end
end

-- RESEARCH ------------------------------------------------------------------
local function renderResearch(state)
	local panel = panels.ResearchUI
	clearBody(panel.modal.body)
	local body = panel.modal.body
	panel.modal.subtitle.Text = string.format("%s research points available. Spent points are permanent.", Util.formatCash(state.researchPoints))
	for _, branch in ipairs(Research.branches) do
		section(body, branch.name, nil)
		for _, id in ipairs(Research.order) do
			local node = Research.get(id)
			if node.branch == branch.id then
				local done = state.research.completed[id] == true
				local available = Research.requirementsMet(node, state.research.completed)
				local row = card(body, 76)
				UIBuild.text({
					Parent = row,
					Text = string.upper(node.name),
					Font = Theme.Font.Display,
					TextSize = 13,
					TextColor3 = done and Theme.Color.Teal or (available and Theme.Color.Text or Theme.Color.TextDim),
					Position = UDim2.fromOffset(12, 8),
					Size = UDim2.new(1, -160, 0, 18),
				})
				UIBuild.text({
					Parent = row,
					Text = node.desc,
					TextSize = 10,
					TextColor3 = Theme.Color.TextMuted,
					Position = UDim2.fromOffset(12, 26),
					Size = UDim2.new(1, -160, 0, 30),
					TextWrapped = true,
				})
				UIBuild.text({
					Parent = row,
					Text = string.format("%d RP", node.cost),
					TextSize = 10,
					TextColor3 = Theme.Color.Amber,
					Position = UDim2.fromOffset(12, 58),
					Size = UDim2.new(1, -160, 0, 14),
				})
				if done then
					UIBuild.chip(row, "Researched", Theme.Color.TealDim, {
						size = UDim2.fromOffset(100, 28),
						position = UDim2.new(1, -114, 0, 24),
					})
				else
					local button = UIBuild.button(row, "Research", {
						style = (available and state.researchPoints >= node.cost) and "primary" or "ghost",
						size = UDim2.fromOffset(104, 36),
						position = UDim2.new(1, -118, 0, 20),
						textSize = 10,
						height = 36,
					})
					button.Activated:Connect(function()
						appRef.request("Research", { id = node.id })
					end)
				end
			end
		end
	end
end

-- OUTPOST -------------------------------------------------------------------
local function renderOutpost(state)
	local panel = panels.OutpostUI
	clearBody(panel.modal.body)
	local body = panel.modal.body
	local stats = state.derived or {}
	panel.modal.subtitle.Text = string.format("Cash $%s · display slots %d · %d relics on display",
		Util.formatCash(state.cash), stats.museumSlots or 0, #(state.museum or {}))

	-- Profile and Settings sit here now: six bottom tabs keep every tap target
	-- at least 56 px wide on a phone.
	local quick = UIBuild.new("Frame", {
		Parent = body,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 56),
	})
	local profileButton = UIBuild.button(quick, "Profile", {
		style = "ghost",
		size = UDim2.new(0.5, -4, 0, 56),
		position = UDim2.fromOffset(0, 0),
		height = 56,
	})
	profileButton.Activated:Connect(function()
		appRef.openPanel("ProfileUI")
	end)
	local settingsButton = UIBuild.button(quick, "Settings", {
		style = "ghost",
		size = UDim2.new(0.5, -4, 0, 56),
		position = UDim2.new(0.5, 4, 0, 0),
		height = 56,
	})
	settingsButton.Activated:Connect(function()
		appRef.openPanel("SettingsUI")
	end)

	section(body, "Stations", "Each level applies its bonus immediately and changes the model on your plot.")
	for _, id in ipairs(Outpost.order) do
		local def = Outpost.get(id)
		local level = state.outpost.stations[id] or 1
		local nextInfo = def.levels[level + 1]
		local row = card(body, 88)
		UIBuild.text({
			Parent = row,
			Text = string.upper(def.name),
			Font = Theme.Font.Display,
			TextSize = 13,
			TextColor3 = Theme.Color.Text,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -170, 0, 18),
		})
		UIBuild.text({
			Parent = row,
			Text = string.format("LV %d/%d · %s", level, #def.levels, def.levels[level].text),
			TextSize = 10,
			TextColor3 = Theme.Color.Teal,
			Position = UDim2.fromOffset(12, 26),
			Size = UDim2.new(1, -170, 0, 16),
		})
		UIBuild.text({
			Parent = row,
			Text = nextInfo and string.format("Next: %s", nextInfo.text) or "Fully upgraded",
			TextSize = 9,
			TextColor3 = Theme.Color.TextMuted,
			Position = UDim2.fromOffset(12, 44),
			Size = UDim2.new(1, -170, 0, 26),
			TextWrapped = true,
		})
		if nextInfo then
			local button = UIBuild.button(row, "Up $" .. Util.formatNumber(nextInfo.cost), {
				style = state.cash >= nextInfo.cost and "primary" or "ghost",
				size = UDim2.fromOffset(112, 38),
				position = UDim2.new(1, -124, 0, 24),
				textSize = 10,
				height = 38,
			})
			button.Activated:Connect(function()
				local ok = appRef.request("BuyStation", { id = def.id })
				if ok and appRef.sound then
					appRef.sound("purchase")
				end
			end)
		else
			UIBuild.chip(row, "Max", Theme.Color.TealDim, {
				size = UDim2.fromOffset(60, 28),
				position = UDim2.new(1, -74, 0, 26),
			})
		end
	end

	section(body, "Museum display", "Displayed relics stay yours and can be taken back to the bag.")
	local slots = stats.museumSlots or 0
	local used = 0
	for i = 1, slots do
		local relic = nil
		for _, candidate in ipairs(state.museum or {}) do
			if candidate.displaySlot == i then
				relic = candidate
				break
			end
		end
		local row = card(body, 46)
		UIBuild.text({
			Parent = row,
			Text = string.format("SLOT %d", i),
			Font = Theme.Font.Display,
			TextSize = 11,
			TextColor3 = Theme.Color.TextDim,
			Position = UDim2.fromOffset(12, 14),
			Size = UDim2.fromOffset(60, 18),
		})
		if relic then
			used = used + 1
			local def = Relics.get(relic.id)
			local rarityDef = Rarities.get(relic.rarity)
			UIBuild.text({
				Parent = row,
				Text = string.upper(def and def.name or relic.id),
				Font = Theme.Font.Body,
				TextSize = 11,
				TextColor3 = rarityDef.color,
				Position = UDim2.fromOffset(74, 14),
				Size = UDim2.new(1, -200, 0, 18),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local remove = UIBuild.button(row, "Take back", {
				style = "ghost",
				size = UDim2.fromOffset(92, 30),
				position = UDim2.new(1, -104, 0, 8),
				textSize = 9,
				height = 30,
			})
			remove.Activated:Connect(function()
				appRef.request("RemoveDisplay", { slot = i })
			end)
		else
			UIBuild.text({
				Parent = row,
				Text = "Empty plinth",
				TextSize = 10,
				TextColor3 = Theme.Color.TextDim,
				Position = UDim2.fromOffset(74, 14),
				Size = UDim2.new(1, -90, 0, 18),
			})
		end
	end
	UIBuild.text({
		Parent = body,
		Text = string.format("%d of %d slots in use. Museum milestones arrive with the collection system in a later milestone.", used, slots),
		TextSize = 9,
		TextColor3 = Theme.Color.TextDim,
		Size = UDim2.new(1, 0, 0, 24),
		TextWrapped = true,
	})
end

-- CONTRACTS -----------------------------------------------------------------
local function renderGoalSection(body, title, subtitle, list, period)
	section(body, title, subtitle)
	if #list == 0 then
		UIBuild.text({
			Parent = body,
			Text = "No goals in this period yet.",
			TextSize = 10,
			TextColor3 = Theme.Color.TextDim,
			Size = UDim2.new(1, 0, 0, 18),
		})
		return
	end
	for _, goal in ipairs(list) do
		local row = card(body, 80)
		local complete = goal.progress >= goal.target
		UIBuild.text({
			Parent = row,
			Text = string.upper(goal.title),
			Font = Theme.Font.Display,
			TextSize = 13,
			TextColor3 = goal.claimed and Theme.Color.TextDim or Theme.Color.Text,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -160, 0, 18),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		UIBuild.text({
			Parent = row,
			Text = goal.desc,
			TextSize = 10,
			TextColor3 = Theme.Color.TextMuted,
			Position = UDim2.fromOffset(12, 26),
			Size = UDim2.new(1, -160, 0, 14),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local bar = UIBuild.bar(row, { color = complete and Theme.Color.Success or Theme.Color.Teal })
		bar.track.Position = UDim2.fromOffset(12, 46)
		bar.track.Size = UDim2.new(0.5, -12, 0, 8)
		bar.set(math.clamp(goal.progress / goal.target, 0, 1))
		UIBuild.text({
			Parent = row,
			Text = string.format("%d / %d · $%s + %d RP", goal.progress, goal.target,
				Util.formatNumber(goal.reward.cash), goal.reward.research),
			TextSize = 9,
			TextColor3 = Theme.Color.TextMuted,
			Position = UDim2.fromOffset(12, 58),
			Size = UDim2.new(1, -160, 0, 14),
		})
		if goal.claimed then
			UIBuild.chip(row, "Claimed", Theme.Color.PanelAlt, {
				size = UDim2.fromOffset(104, 28),
				position = UDim2.new(1, -116, 0, 24),
				textColor = Theme.Color.TextDim,
			})
		elseif complete then
			local claim = UIBuild.button(row, "Claim", {
				style = "primary",
				size = UDim2.fromOffset(104, 34),
				position = UDim2.new(1, -116, 0, 22),
				height = 34,
				textSize = 11,
			})
			claim.Activated:Connect(function()
				local ok = appRef.request("ClaimGoal", { period = period, id = goal.id })
				if ok and appRef.sound then
					appRef.sound("claim")
				end
			end)
		else
			UIBuild.chip(row, "IN PROGRESS", Theme.Color.TealDim, {
				size = UDim2.fromOffset(104, 26),
				position = UDim2.new(1, -116, 0, 24),
			})
		end
	end
end

local function renderEventSection(body, event)
	section(body, "Server event", "One event at a time. Everyone in this server shares it and the reward.")
	if not event then
		UIBuild.text({
			Parent = body,
			Text = "No event data yet.",
			TextSize = 10,
			TextColor3 = Theme.Color.TextDim,
			Size = UDim2.new(1, 0, 0, 18),
		})
		return
	end
	local row = card(body, 132)
	UIBuild.text({
		Parent = row,
		Text = string.upper(event.name),
		Font = Theme.Font.Display,
		TextSize = 14,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -140, 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	UIBuild.chip(row, event.active and string.format("LIVE %ds", event.secondsLeft or 0) or string.format("IN %ds", event.secondsLeft or 0),
		event.active and Theme.Color.AmberDim or Theme.Color.PanelAlt, {
			size = UDim2.fromOffset(104, 24),
			position = UDim2.new(1, -116, 0, 8),
			textColor = event.active and Theme.Color.Text or Theme.Color.TextDim,
		})
	UIBuild.text({
		Parent = row,
		Text = event.desc or "",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(12, 28),
		Size = UDim2.new(1, -24, 0, 26),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	UIBuild.text({
		Parent = row,
		Text = event.effect or "",
		TextSize = 10,
		TextColor3 = Theme.Color.Teal,
		Position = UDim2.fromOffset(12, 58),
		Size = UDim2.new(1, -24, 0, 16),
	})
	UIBuild.text({
		Parent = row,
		Text = string.format("Reward: $%s and %d research, paid once when the event ends.",
			Util.formatNumber((event.reward and event.reward.cash) or 0), (event.reward and event.reward.research) or 0),
		TextSize = 9,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(12, 78),
		Size = UDim2.new(1, -24, 0, 16),
	})
	UIBuild.text({
		Parent = row,
		Text = string.format("%d explorer(s) taking part. Dig once during the event to qualify.", event.participants or 0),
		TextSize = 9,
		TextColor3 = Theme.Color.TextDim,
		Position = UDim2.fromOffset(12, 96),
		Size = UDim2.new(1, -24, 0, 16),
	})
end

local function renderContracts(state)
	local panel = panels.ContractUI
	clearBody(panel.modal.body)
	local body = panel.modal.body
	panel.modal.subtitle.Text = string.format("%d completed · %d of %d slots used",
		state.contracts.completed or 0, #(state.contracts.slots or {}), Contracts.maxActive)

	renderEventSection(body, state.event)

	local goals = state.goals or { daily = {}, weekly = {} }
	renderGoalSection(body, "Daily goals", "Reset at 00:00 UTC every day. The reward pays once.", goals.daily or {}, "daily")
	renderGoalSection(body, "Weekly goals", "Reset Monday 00:00 UTC. The reward pays once.", goals.weekly or {}, "weekly")

	section(body, "Active contracts", "Progress is tracked by the server as you scan, dig and sell.")
	if #(state.contracts.slots or {}) == 0 then
		UIBuild.text({
			Parent = body,
			Text = "No active contracts. Accept one from the list below.",
			TextSize = 11,
			TextColor3 = Theme.Color.TextDim,
			Size = UDim2.new(1, 0, 0, 24),
		})
	end
	for index, slot in ipairs(state.contracts.slots or {}) do
		local template = Contracts.get(slot.templateId)
		if template then
			local row = card(body, 84)
			UIBuild.text({
				Parent = row,
				Text = string.upper(template.title),
				Font = Theme.Font.Display,
				TextSize = 13,
				TextColor3 = Theme.Color.Text,
				Position = UDim2.fromOffset(12, 8),
				Size = UDim2.new(1, -180, 0, 18),
			})
			UIBuild.text({
				Parent = row,
				Text = template.desc,
				TextSize = 10,
				TextColor3 = Theme.Color.TextMuted,
				Position = UDim2.fromOffset(12, 26),
				Size = UDim2.new(1, -180, 0, 16),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local bar = UIBuild.bar(row, { color = Theme.Color.Teal })
			bar.track.Position = UDim2.fromOffset(12, 50)
			bar.track.Size = UDim2.new(0.55, -12, 0, 8)
			bar.set(math.clamp(slot.progress / template.target, 0, 1))
			UIBuild.text({
				Parent = row,
				Text = string.format("%d / %d · $%s + %d RP", slot.progress, template.target,
					Util.formatNumber(template.reward.cash), template.reward.research),
				TextSize = 9,
				TextColor3 = Theme.Color.TextMuted,
				Position = UDim2.fromOffset(12, 60),
				Size = UDim2.new(1, -180, 0, 16),
			})
			if slot.progress >= template.target then
				local claim = UIBuild.button(row, "Claim", {
					style = "primary",
					size = UDim2.fromOffset(104, 36),
					position = UDim2.new(1, -116, 0, 10),
					textSize = 11,
					height = 36,
				})
				claim.Activated:Connect(function()
					local ok = appRef.request("ClaimContract", { index = index })
					if ok and appRef.sound then
						appRef.sound("claim")
					end
				end)
			else
				local abandon = UIBuild.button(row, "Abandon", {
					style = "ghost",
					size = UDim2.fromOffset(104, 30),
					position = UDim2.new(1, -116, 0, 14),
					textSize = 9,
					height = 30,
				})
				abandon.Activated:Connect(function()
					appRef.request("AbandonContract", { index = index })
				end)
			end
			UIBuild.chip(row, string.format("REWARD $%s", Util.formatNumber(template.reward.cash)), Theme.Color.AmberDim, {
				size = UDim2.fromOffset(120, 24),
				position = UDim2.new(1, -116, 0, 50),
			})
		end
	end

	section(body, "Shared board", "The same four contracts are on offer to everyone in this server today. Two explorers can take the same one and both get credit.")
	for _, offerId in ipairs(state.contracts.offers or {}) do
		local template = Contracts.get(offerId)
		if template then
			local row = card(body, 62)
			UIBuild.text({
				Parent = row,
				Text = string.upper(template.title),
				Font = Theme.Font.Display,
				TextSize = 12,
				TextColor3 = Theme.Color.Text,
				Position = UDim2.fromOffset(12, 8),
				Size = UDim2.new(1, -150, 0, 16),
			})
			UIBuild.text({
				Parent = row,
				Text = template.desc .. string.format("  ($%s + %d RP)", Util.formatNumber(template.reward.cash), template.reward.research),
				TextSize = 9,
				TextColor3 = Theme.Color.TextMuted,
				Position = UDim2.fromOffset(12, 26),
				Size = UDim2.new(1, -150, 0, 28),
				TextWrapped = true,
			})
			local accept = UIBuild.button(row, "Accept", {
				style = "teal",
				size = UDim2.fromOffset(100, 34),
				position = UDim2.new(1, -112, 0, 14),
				textSize = 10,
				height = 34,
			})
			accept.Activated:Connect(function()
				appRef.request("AcceptContract", { templateId = template.id })
			end)
		end
	end
end

-- PROFILE -------------------------------------------------------------------
local function renderProfile(state)
	local panel = panels.ProfileUI
	clearBody(panel.modal.body)
	local body = panel.modal.body
	panel.modal.subtitle.Text = string.format("Player %s · member since this profile was created", state.displayName or "Explorer")

	local stats = state.stats or {}
	local grid = card(body, 150)
	statPair(grid, "Cash earned", "$" .. Util.formatNumber(stats.cashEarned or 0), 14, 12, 120)
	statPair(grid, "Relics found", Util.formatNumber(stats.extractions or 0), 150, 12, 120)
	statPair(grid, "Signals scanned", Util.formatNumber(stats.scans or 0), 286, 12, 120)
	statPair(grid, "Sold", Util.formatNumber(stats.sold or 0), 14, 68, 120)
	statPair(grid, "Researched", Util.formatNumber(stats.researched or 0), 150, 68, 120)
	statPair(grid, "On display", Util.formatNumber(stats.displayed or 0), 286, 68, 120)
	statPair(grid, "Best quality", tostring(stats.bestQuality or 0), 14, 112, 120)
	local bestRarity = Rarities.byTier[stats.bestTier or 1]
	statPair(grid, "Best rarity", bestRarity and bestRarity.name or "Standard", 150, 112, 120)
	statPair(grid, "Time played", Util.formatDuration(stats.playSeconds or 0), 286, 112, 120)

	local server = state.server or { count = 1, max = 12 }
	section(body, "In this server", string.format("%d of %d explorers. Each plot belongs to one player only.", server.count or 1, server.max or 12))
	for _, entry in ipairs(state.players or {}) do
		local row = card(body, entry.isYou and 42 or 34)
		UIBuild.text({
			Parent = row,
			Text = string.upper(entry.name or "Explorer"),
			Font = Theme.Font.Display,
			TextSize = 11,
			TextColor3 = entry.isYou and Theme.Color.Amber or Theme.Color.Text,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -170, 0, 18),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		UIBuild.text({
			Parent = row,
			Text = string.format("%d RELICS", entry.relics or 0),
			TextSize = 9,
			TextColor3 = Theme.Color.TextMuted,
			Position = UDim2.new(1, -142, 0, 10),
			Size = UDim2.fromOffset(64, 14),
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		if entry.plot and entry.plot > 0 then
			UIBuild.chip(row, string.format("PLOT %d", entry.plot), entry.isYou and Theme.Color.AmberDim or Theme.Color.TealDim, {
				size = UDim2.fromOffset(66, 22),
				position = UDim2.new(1, -72, 0, 7),
			})
		end
	end

	local leaderboard = state.leaderboard or { deepest = {}, most = {}, rarest = {} }
	local function leaderSection(title, subtitle, rows, lineFor)
		section(body, title, subtitle)
		if #rows == 0 then
			UIBuild.text({
				Parent = body,
				Text = "No find recorded yet this server. Dig something and take the top spot.",
				TextSize = 10,
				TextColor3 = Theme.Color.TextDim,
				Size = UDim2.new(1, 0, 0, 18),
			})
		end
		for index, entry in ipairs(rows) do
			local row = card(body, 38)
			UIBuild.text({
				Parent = row,
				Text = string.format("%d", index),
				Font = Theme.Font.Display,
				TextSize = 13,
				TextColor3 = index == 1 and Theme.Color.Amber or Theme.Color.TextDim,
				Position = UDim2.fromOffset(12, 8),
				Size = UDim2.fromOffset(22, 20),
			})
			UIBuild.text({
				Parent = row,
				Text = string.upper(entry.name or "Explorer"),
				TextSize = 11,
				TextColor3 = Theme.Color.Text,
				Position = UDim2.fromOffset(38, 9),
				Size = UDim2.new(1, -190, 0, 18),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			UIBuild.text({
				Parent = row,
				Text = lineFor(entry),
				TextSize = 10,
				TextColor3 = Theme.Color.Teal,
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -160, 0, 9),
				Size = UDim2.fromOffset(148, 18),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
	end
	leaderSection("Deepest relic", "Server only. The deepest region any explorer has recovered from.", leaderboard.deepest or {}, function(entry)
		local region = Regions.get(entry.deepestRegion)
		return string.format("DEPTH %d · %s", entry.deepest or 0, region and region.name or "UNKNOWN")
	end)
	leaderSection("Most relics", "Server only. Total relics recovered by each explorer.", leaderboard.most or {}, function(entry)
		return string.format("%d RELICS", entry.relics or 0)
	end)
	leaderSection("Rarest family", "Server only. The highest-tier find and the family it belongs to.", leaderboard.rarest or {}, function(entry)
		local family = entry.rarestFamily and Families.get(entry.rarestFamily)
		local rarity = Rarities.byTier[entry.rarestTier or 0]
		return string.format("%s · %s", family and family.short or "?", rarity and rarity.name or "?")
	end)

	local found = 0
	for _ in pairs(state.discovered or {}) do
		found = found + 1
	end
	UIBuild.text({
		Parent = body,
		Text = string.format("Catalogue: %d of %d relics recorded. Families: %d. Contracts completed: %d.",
			found, Relics.count, #Families.order, state.contracts.completed or 0),
		TextSize = 11,
		TextColor3 = Theme.Color.TextMuted,
		Size = UDim2.new(1, 0, 0, 40),
		TextWrapped = true,
	})
	local replay = UIBuild.button(body, "Replay tutorial", { style = "ghost", height = 42 })
	replay.Activated:Connect(function()
		appRef.request("Tutorial", { command = "replay" })
		appRef.closePanel()
	end)
	-- Expedition Prestige: real reset, previewed before confirm.
	section(body, "Expedition Prestige", "Optional long-term reset. Nothing resets until you confirm it.")
	local level = PrestigeMath.count(state)
	local current = PrestigeMath.bonusFor(level)
	local requirement = PrestigeMath.requirement(state)
	local tokens = (state.prestige and state.prestige.tokens) or 0
	local summary = card(body, 152)
	UIBuild.text({
		Parent = summary,
		Text = string.format("PRESTIGE LEVEL %d", level),
		Font = Theme.Font.Display,
		TextSize = 14,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -150, 0, 18),
	})
	UIBuild.chip(summary, string.format("%d TOKENS", tokens), Theme.Color.TealDim, {
		size = UDim2.fromOffset(104, 24),
		position = UDim2.new(1, -116, 0, 8),
	})
	UIBuild.text({
		Parent = summary,
		Text = string.format("RESEARCH +%d%% · SALES +%d%% · LUCK +%d%% · DISPLAY +%d",
			math.floor(current.researchMult * 100 + 0.5),
			math.floor(current.sellMult * 100 + 0.5),
			math.floor(current.luck * 100 + 0.5),
			current.museumSlots),
		TextSize = 10,
		TextColor3 = Theme.Color.Teal,
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -24, 0, 16),
	})
	UIBuild.text({
		Parent = summary,
		Text = string.format("Needs %d relics recovered and $%s earned. You have %d relics and $%s.",
			requirement.relicsNeed, Util.formatNumber(requirement.cashNeed),
			requirement.relics, Util.formatNumber(requirement.cashEarned)),
		TextSize = 9,
		TextColor3 = requirement.met and Theme.Color.Teal or Theme.Color.TextMuted,
		Position = UDim2.fromOffset(12, 52),
		Size = UDim2.new(1, -24, 0, 32),
		TextWrapped = true,
	})
	UIBuild.text({
		Parent = summary,
		Text = "Your relics, museum displays, catalogue and lifetime stats never reset.",
		TextSize = 9,
		TextColor3 = Theme.Color.TextDim,
		Position = UDim2.fromOffset(12, 92),
		Size = UDim2.new(1, -24, 0, 16),
	})
	local previewButton = UIBuild.button(summary, "Preview prestige", {
		style = requirement.met and "primary" or "ghost",
		size = UDim2.new(1, -24, 0, 34),
		position = UDim2.fromOffset(12, 112),
		height = 34,
		textSize = 11,
	})
	previewButton.Activated:Connect(function()
		local ok, plan = appRef.request("Prestige", { command = "preview" })
		if ok and plan then
			prestigePreview = plan
			renderProfile(appRef.state)
		end
	end)

	if prestigePreview then
		local plan = prestigePreview
		section(body, string.format("Prestige %d plan", plan.nextLevel), "This is exactly what the server will do when you confirm.")
		local header = card(body, 58)
		UIBuild.text({
			Parent = header,
			Text = string.format("RESEARCH +%d%% to +%d%% · SALES +%d%% to +%d%% · STARTING CASH $%s",
				math.floor(plan.current.researchMult * 100 + 0.5),
				math.floor(plan.bonus.researchMult * 100 + 0.5),
				math.floor(plan.current.sellMult * 100 + 0.5),
				math.floor(plan.bonus.sellMult * 100 + 0.5),
				Util.formatNumber(plan.bonus.startingCash)),
			TextSize = 10,
			TextColor3 = Theme.Color.Teal,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -24, 0, 16),
			TextWrapped = true,
		})
		UIBuild.text({
			Parent = header,
			Text = string.format("Kept: %d relic records, %d on display, %d catalogue entries.", plan.relics, plan.displayed, plan.discovered),
			TextSize = 10,
			TextColor3 = Theme.Color.Amber,
			Position = UDim2.fromOffset(12, 30),
			Size = UDim2.new(1, -24, 0, 20),
			TextWrapped = true,
		})

		local resetCard = card(body, 30 + #plan.resets * 14)
		UIBuild.text({
			Parent = resetCard,
			Text = "RESETS",
			Font = Theme.Font.Display,
			TextSize = 11,
			TextColor3 = Theme.Color.Danger,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -24, 0, 16),
		})
		for index, line in ipairs(plan.resets) do
			UIBuild.text({
				Parent = resetCard,
				Text = "· " .. line,
				TextSize = 9,
				TextColor3 = Theme.Color.TextMuted,
				Position = UDim2.fromOffset(12, 24 + (index - 1) * 14),
				Size = UDim2.new(1, -24, 0, 14),
			})
		end

		local keepCard = card(body, 34 + #plan.keeps * 14)
		UIBuild.text({
			Parent = keepCard,
			Text = "KEEPS",
			Font = Theme.Font.Display,
			TextSize = 11,
			TextColor3 = Theme.Color.Success,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -24, 0, 16),
		})
		for index, line in ipairs(plan.keeps) do
			UIBuild.text({
				Parent = keepCard,
				Text = "· " .. line,
				TextSize = 9,
				TextColor3 = Theme.Color.TextMuted,
				Position = UDim2.fromOffset(12, 26 + (index - 1) * 14),
				Size = UDim2.new(1, -24, 0, 14),
			})
		end

		if not plan.available then
			UIBuild.text({
				Parent = body,
				Text = "You cannot confirm yet. Reach the requirement first.",
				TextSize = 10,
				TextColor3 = Theme.Color.Warning,
				Size = UDim2.new(1, 0, 0, 18),
			})
		end

		local actions = UIBuild.new("Frame", {
			Parent = body,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 44),
		})
		local cancel = UIBuild.button(actions, "Cancel", {
			style = "ghost",
			size = UDim2.fromOffset(140, 40),
			position = UDim2.fromOffset(0, 0),
			height = 40,
			textSize = 11,
		})
		cancel.Activated:Connect(function()
			prestigePreview = nil
			renderProfile(appRef.state)
		end)
		if plan.available then
			local confirm = UIBuild.button(actions, string.format("Confirm prestige %d", plan.nextLevel), {
				style = "primary",
				size = UDim2.new(1, -156, 0, 40),
				position = UDim2.fromOffset(156, 0),
				height = 40,
				textSize = 11,
			})
			confirm.Activated:Connect(function()
				local ok = appRef.request("Prestige", { command = "confirm" })
				if ok and appRef.sound then
					appRef.sound("prestige")
				end
				prestigePreview = nil
				renderProfile(appRef.state)
			end)
		end
	end
end

-- SETTINGS ------------------------------------------------------------------
local function renderSettings(state)
	local panel = panels.SettingsUI
	clearBody(panel.modal.body)
	local body = panel.modal.body
	panel.modal.subtitle.Text = "Accessibility and control options"

	local function toggle(key, title, desc)
		local row = card(body, 74)
		UIBuild.text({
			Parent = row,
			Text = string.upper(title),
			Font = Theme.Font.Display,
			TextSize = 12,
			TextColor3 = Theme.Color.Text,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -150, 0, 18),
		})
		UIBuild.text({
			Parent = row,
			Text = desc,
			TextSize = 9,
			TextColor3 = Theme.Color.TextMuted,
			Position = UDim2.fromOffset(12, 26),
			Size = UDim2.new(1, -150, 0, 34),
			TextWrapped = true,
		})
		local on = state.settings[key] == true
		local button = UIBuild.button(row, on and "ON" or "OFF", {
			style = on and "teal" or "ghost",
			size = UDim2.fromOffset(74, 34),
			position = UDim2.new(1, -86, 0, 18),
			textSize = 11,
			height = 34,
		})
		button.Activated:Connect(function()
			appRef.request("Settings", { key = key, value = not on })
		end)
	end

	toggle("muted", "Sound", "Quiet interface sounds for digs, finds, sales, upgrades and events.")
	toggle("reducedMotion", "Reduced motion", "Skips the camera intro and the reveal flash, and turns off the pop animations.")
	toggle("simplifiedExtraction", "Simplified extraction", "Two rounds instead of three, a wider window and a slower marker. Rewards are unchanged.")

	section(body, "Text size", "Saved with your profile and applied to every screen.")
	local scaleName = (state.settings and state.settings.textScale) or "default"
	local sizeRow = card(body, 74)
	UIBuild.text({
		Parent = sizeRow,
		Text = "TEXT SIZE",
		Font = Theme.Font.Display,
		TextSize = 12,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -150, 0, 18),
	})
	UIBuild.text({
		Parent = sizeRow,
		Text = "Small, default or large. Every label follows your choice.",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(12, 26),
		Size = UDim2.new(1, -150, 0, 34),
		TextWrapped = true,
	})
	local sizeButton = UIBuild.button(sizeRow, Settings.label(scaleName), {
		style = "ghost",
		size = UDim2.fromOffset(96, 56),
		position = UDim2.new(1, -108, 0, 9),
		height = 56,
		textSize = 11,
	})
	sizeButton.Activated:Connect(function()
		appRef.request("Settings", { key = "textScale", value = Settings.nextScale(scaleName) })
	end)

	section(body, "Tutorial", "Both options are safe to use at any time.")
	local replay = UIBuild.button(body, "Replay tutorial", { style = "ghost", height = 42 })
	replay.Activated:Connect(function()
		appRef.request("Tutorial", { command = "replay" })
		appRef.closePanel()
	end)

	local help = card(body, 128)
	UIBuild.text({
		Parent = help,
		Text = "CONTROLS",
		Font = Theme.Font.Display,
		TextSize = 11,
		TextColor3 = Theme.Color.Amber,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 16),
	})
	UIBuild.text({
		Parent = help,
		Text = "Touch: tap any button, tap the TAP bar during extraction.\nKeyboard: M map · C relics · E gear · R research · O outpost · K contracts · P profile · S settings · Space taps during extraction.\nGamepad: D-pad or stick selects, (A) taps during extraction.",
		TextSize = 9,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(12, 28),
		Size = UDim2.new(1, -24, 0, 88),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
end

local RENDERERS = {
	MapUI = { title = "Map", subtitle = "", render = renderMap },
	CatalogueUI = { title = "Relic catalogue", subtitle = "", render = renderCatalogue },
	EquipmentUI = { title = "Equipment", subtitle = "", render = renderEquipment },
	ResearchUI = { title = "Research", subtitle = "", render = renderResearch },
	OutpostUI = { title = "Outpost", subtitle = "", render = renderOutpost },
	ContractUI = { title = "Field contracts", subtitle = "", render = renderContracts },
	ProfileUI = { title = "Profile", subtitle = "", render = renderProfile },
	SettingsUI = { title = "Settings", subtitle = "", render = renderSettings },
}

function Panels.init(app)
	appRef = app
	for name, def in pairs(RENDERERS) do
		local gui = app.ensureGui(name, 10, "Panels")
		local modal = UIBuild.modal(gui, def.title, def.subtitle)
		local panel = { gui = gui, modal = modal, render = def.render }
		panels[name] = panel
		app.registerPanel(name, panel)
		modal.close.Activated:Connect(function()
			app.closePanel()
		end)
	end
end

return Panels
