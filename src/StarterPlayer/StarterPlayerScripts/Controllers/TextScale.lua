--!nocheck
-- TextScale: applies the saved text size to every label in the PlayerGui and
-- keeps new labels at the chosen size. The base size is stored once per
-- instance, so switching back and forth never drifts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = require(ReplicatedStorage.Shared.Settings)

local TextScale = {}

local current = 1
local playerGui = nil

local function applyToObject(object)
	if not (object:IsA("TextLabel") or object:IsA("TextButton")) then
		return
	end
	local base = object:GetAttribute("BaseTextSize")
	if not base then
		base = object.TextSize
		object:SetAttribute("BaseTextSize", base)
	end
	object.TextSize = math.max(8, math.floor(base * current + 0.5))
end

function TextScale.apply(target, settings)
	playerGui = target
	current = Settings.scale(settings)
	for _, object in ipairs(playerGui:GetDescendants()) do
		applyToObject(object)
	end
end

function TextScale.setScale(value)
	current = math.clamp(tonumber(value) or 1, 0.8, 1.4)
	if playerGui then
		for _, object in ipairs(playerGui:GetDescendants()) do
			applyToObject(object)
		end
	end
end

function TextScale.init(app)
	playerGui = app.playerGui
	playerGui.DescendantAdded:Connect(function(object)
		task.defer(applyToObject, object)
	end)
end

return TextScale
