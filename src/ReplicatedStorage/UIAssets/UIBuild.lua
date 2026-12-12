--!nocheck
-- UIBuild: shared constructors for every screen. Panels, buttons, bars and
-- chips are built once and updated by text, never rebuilt per frame.
local Theme = require(script.Parent.Parent.Shared.Theme)

local UIBuild = {}
UIBuild.Theme = Theme

local TweenService = game:GetService("TweenService")

function UIBuild.new(className, props)
	local instance = Instance.new(className)
	for key, value in pairs(props or {}) do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

function UIBuild.corner(instance, radius)
	local created = Instance.new("UICorner")
	created.CornerRadius = radius or Theme.Radius.Card
	created.Parent = instance
	return created
end

function UIBuild.stroke(instance, color, thickness)
	local created = Instance.new("UIStroke")
	created.Color = color or Theme.Color.Line
	created.Thickness = thickness or 1
	created.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	created.Parent = instance
	return created
end

function UIBuild.padding(instance, all)
	local created = Instance.new("UIPadding")
	local pad = UDim.new(0, all or Theme.Pad.Sm)
	created.PaddingTop = pad
	created.PaddingBottom = pad
	created.PaddingLeft = pad
	created.PaddingRight = pad
	created.Parent = instance
	return created
end

function UIBuild.list(parent, padding, horizontal, align)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, padding or Theme.Pad.Sm)
	layout.FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = align or Enum.HorizontalAlignment.Left
	layout.Parent = parent
	return layout
end

function UIBuild.text(props)
	local defaults = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = Theme.Font.Body,
		TextColor3 = Theme.Color.Text,
		TextSize = Theme.Text.Body,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	return UIBuild.new("TextLabel", defaults)
end

function UIBuild.heading(parent, text, size, color)
	return UIBuild.text({
		Parent = parent,
		Text = text,
		Font = Theme.Font.Display,
		TextSize = size or Theme.Text.Heading,
		TextColor3 = color or Theme.Color.Text,
		Size = UDim2.new(1, 0, 0, (size or Theme.Text.Heading) + 10),
	})
end

function UIBuild.button(parent, text, props)
	props = props or {}
	local style = props.style or "default"
	local height = props.height or Theme.MinButtonHeight
	local background = Theme.Color.PanelAlt
	local textColor = Theme.Color.Text
	local strokeColor = Theme.Color.Line
	if style == "primary" then
		background = Theme.Color.Amber
		textColor = Theme.Color.Ink
		strokeColor = Theme.Color.AmberDim
	elseif style == "teal" then
		background = Theme.Color.Teal
		textColor = Theme.Color.Ink
		strokeColor = Theme.Color.TealDim
	elseif style == "ghost" then
		background = Theme.Color.Panel
		strokeColor = Theme.Color.LineSoft
	elseif style == "danger" then
		background = Theme.Color.Danger
		textColor = Theme.Color.Text
		strokeColor = Theme.Color.Danger
	elseif style == "bare" then
		background = Theme.Color.Panel
		background = Theme.Color.PanelAlt
	end
	local button = UIBuild.new("TextButton", {
		Parent = parent,
		Text = props.uppercase == false and text or string.upper(text),
		Font = Theme.Font.Body,
		TextSize = props.textSize or Theme.Text.Body,
		TextColor3 = props.textColor or textColor,
		BackgroundColor3 = props.background or background,
		BackgroundTransparency = props.transparency or 0,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Size = props.size or UDim2.new(1, 0, 0, height),
		Position = props.position or UDim2.new(0, 0, 0, 0),
		LayoutOrder = props.layoutOrder or 0,
		Visible = props.visible ~= false,
		Active = true,
		Selectable = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	UIBuild.corner(button, props.radius or Theme.Radius.Card)
	UIBuild.stroke(button, props.strokeColor or strokeColor, 1)
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = props.hover or background:Lerp(Color3.new(1, 1, 1), 0.12) }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = props.background or background }):Play()
	end)
	return button
end

function UIBuild.chip(parent, text, color, props)
	props = props or {}
	local chip = UIBuild.new("Frame", {
		Parent = parent,
		BackgroundColor3 = color or Theme.Color.PanelAlt,
		BackgroundTransparency = props.transparency or 0.1,
		BorderSizePixel = 0,
		Size = props.size or UDim2.new(0, 92, 0, 24),
		Position = props.position or UDim2.fromOffset(0, 0),
		LayoutOrder = props.layoutOrder or 0,
		ClipsDescendants = true,
	})
	UIBuild.corner(chip, Theme.Radius.Pill)
	local label = UIBuild.text({
		Parent = chip,
		Text = string.upper(text),
		Font = Theme.Font.Body,
		TextSize = props.textSize or Theme.Text.Tiny,
		TextColor3 = props.textColor or Theme.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	return chip, label
end

function UIBuild.bar(parent, props)
	props = props or {}
	local track = UIBuild.new("Frame", {
		Parent = parent,
		BackgroundColor3 = props.trackColor or Color3.fromRGB(38, 44, 52),
		BorderSizePixel = 0,
		Size = props.size or UDim2.new(1, 0, 0, 8),
		LayoutOrder = props.layoutOrder or 0,
		ClipsDescendants = true,
	})
	UIBuild.corner(track, UDim.new(1, 0))
	local fill = UIBuild.new("Frame", {
		Parent = track,
		BackgroundColor3 = props.color or Theme.Color.Teal,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
	})
	UIBuild.corner(fill, UDim.new(1, 0))

	local api = { track = track, fill = fill, value = 0 }
	function api.set(value)
		local clamped = math.clamp(value or 0, 0, 1)
		api.value = clamped
		if props.instant then
			fill.Size = UDim2.new(clamped, 0, 1, 0)
		else
			TweenService:Create(fill, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Size = UDim2.new(clamped, 0, 1, 0) }):Play()
		end
		if props.colorFn then
			fill.BackgroundColor3 = props.colorFn(clamped)
		end
	end
	function api.setColor(color)
		fill.BackgroundColor3 = color
	end
	return api
end

function UIBuild.scroller(parent, props)
	props = props or {}
	local scroll = UIBuild.new("ScrollingFrame", {
		Parent = parent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = props.size or UDim2.new(1, 0, 1, 0),
		Position = props.position or UDim2.fromOffset(0, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.Color.Line,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
	})
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, props.padding or Theme.Pad.Sm)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	local padding = Instance.new("UIPadding")
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = scroll
	return scroll
end

function UIBuild.divider(parent)
	return UIBuild.new("Frame", {
		Parent = parent,
		BackgroundColor3 = Theme.Color.LineSoft,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
	})
end

-- Full screen modal card used by every menu screen.
function UIBuild.modal(screenGui, title, subtitle)
	local root = UIBuild.new("Frame", {
		Parent = screenGui,
		Name = "Root",
		BackgroundColor3 = Theme.Color.Void,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
	})
	local backdrop = UIBuild.new("TextButton", {
		Parent = root,
		Name = "Backdrop",
		Text = "",
		BackgroundColor3 = Theme.Color.Void,
		BackgroundTransparency = 0.35,
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
		Active = true,
	})
	local card = UIBuild.new("Frame", {
		Parent = root,
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.94, 0, 0.92, 0),
		BackgroundColor3 = Theme.Color.Panel,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	UIBuild.corner(card, Theme.Radius.Card)
	UIBuild.stroke(card, Theme.Color.Line, 1)

	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(1040, 700)
	constraint.MinSize = Vector2.new(300, 300)
	constraint.Parent = card

	-- Header is 76 px so the close control is a 56 px tap target.
	local header = UIBuild.new("Frame", {
		Parent = card,
		Name = "Header",
		BackgroundColor3 = Theme.Color.PanelAlt,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 76),
	})
	local accent = UIBuild.new("Frame", {
		Parent = header,
		BackgroundColor3 = Theme.Color.Amber,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 4, 1, 0),
	})
	local titleLabel = UIBuild.text({
		Parent = header,
		Text = string.upper(title),
		Font = Theme.Font.Display,
		TextSize = 22,
		TextColor3 = Theme.Color.Text,
		Position = UDim2.fromOffset(18, 8),
		Size = UDim2.new(1, -140, 0, 30),
	})
	local subtitleLabel = UIBuild.text({
		Parent = header,
		Text = subtitle or "",
		TextSize = Theme.Text.Small,
		TextColor3 = Theme.Color.TextMuted,
		Position = UDim2.fromOffset(18, 40),
		Size = UDim2.new(1, -140, 0, 22),
	})
	local close = UIBuild.button(header, "Close", {
		style = "ghost",
		size = UDim2.fromOffset(96, 56),
		position = UDim2.new(1, -110, 0, 10),
		textSize = Theme.Text.Small,
	})
	local body = UIBuild.new("ScrollingFrame", {
		Parent = card,
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(14, 76),
		Size = UDim2.new(1, -28, 1, -77),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Theme.Color.Line,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
	})
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, Theme.Pad.Sm)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingLeft = UDim.new(0, 0)
	pad.PaddingRight = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 18)
	pad.Parent = body

	return {
		root = root,
		card = card,
		header = header,
		body = body,
		title = titleLabel,
		subtitle = subtitleLabel,
		close = close,
	}
end

function UIBuild.clearBody(body)
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

return UIBuild
