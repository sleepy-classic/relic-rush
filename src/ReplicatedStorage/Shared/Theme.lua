--!nocheck
-- Theme: the single source of colour, type and spacing for the whole game.
-- Look: deep charcoal instrument panels, warm amber action colour, teal data colour.
local Theme = {}

Theme.Color = {
	-- Surfaces
	Void = Color3.fromRGB(13, 15, 18),
	Base = Color3.fromRGB(20, 23, 28),
	Panel = Color3.fromRGB(27, 32, 39),
	PanelAlt = Color3.fromRGB(33, 39, 47),
	Raised = Color3.fromRGB(41, 48, 57),
	Line = Color3.fromRGB(58, 68, 80),
	LineSoft = Color3.fromRGB(42, 50, 60),

	-- Accents
	Amber = Color3.fromRGB(242, 166, 59),
	AmberDim = Color3.fromRGB(150, 100, 33),
	Teal = Color3.fromRGB(63, 208, 201),
	TealDim = Color3.fromRGB(30, 108, 106),

	-- Text
	Text = Color3.fromRGB(237, 241, 245),
	TextMuted = Color3.fromRGB(154, 167, 180),
	TextDim = Color3.fromRGB(108, 120, 133),
	Ink = Color3.fromRGB(16, 19, 23),

	-- Feedback
	Danger = Color3.fromRGB(224, 88, 77),
	Success = Color3.fromRGB(87, 199, 122),
	Warning = Color3.fromRGB(232, 183, 74),
}

Theme.Font = {
	Display = Enum.Font.Arcade,
	Body = Enum.Font.GothamBold,
}

Theme.Text = {
	Title = 26,
	Heading = 19,
	Body = 15,
	Small = 13,
	Tiny = 11,
	Mono = 16,
}

Theme.Radius = {
	Small = UDim.new(0, 6),
	Card = UDim.new(0, 10),
	Pill = UDim.new(1, 0),
}

Theme.Pad = {
	Xs = 6,
	Sm = 10,
	Md = 16,
	Lg = 24,
	Xl = 36,
}

Theme.NavBarHeight = 68
Theme.TopBarHeight = 56
Theme.MinButtonHeight = 46
Theme.DesignHeight = 720

-- Rarity presentation comes from DataDefinitions/Rarities; this is only the
-- shared frame treatment so every screen draws a rarity chip the same way.
function Theme.contrastText(color)
	local luminance = 0.2126 * color.R + 0.7152 * color.G + 0.0722 * color.B
	if luminance > 0.55 then
		return Theme.Color.Ink
	end
	return Theme.Color.Text
end

return Theme
