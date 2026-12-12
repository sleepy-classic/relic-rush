--!nocheck
-- Loading: a plain cover with the game name, shown until the first server
-- state arrives. The player never sees an empty sky or a half-built HUD.
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)

local Loading = {}

local gui = nil
local coverFrame = nil
local shownAt = 0

-- Only a Frame has BackgroundTransparency. The ScreenGui that holds it does
-- not, so fade the Frame and destroy the ScreenGui when the fade is done. A
-- failed tween must never stop the first frame from appearing.
local function hide()
	if not gui then
		return
	end
	local screen = gui
	local cover = coverFrame
	gui = nil
	coverFrame = nil
	pcall(function()
		if cover and cover:IsA("Frame") then
			TweenService:Create(cover, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		end
		for _, child in ipairs(screen:GetDescendants()) do
			if child:IsA("TextLabel") then
				TweenService:Create(child, TweenInfo.new(0.30), { TextTransparency = 1 }):Play()
			elseif child:IsA("Frame") then
				TweenService:Create(child, TweenInfo.new(0.30), { BackgroundTransparency = 1 }):Play()
			end
		end
	end)
	task.delay(0.5, function()
		if screen.Parent then
			screen:Destroy()
		end
	end)
end

function Loading.init(app)
	gui = Instance.new("ScreenGui")
	gui.Name = "LoadingUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 60
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = app.playerGui
	shownAt = os.clock()

	local cover = UIBuild.new("Frame", {
		Parent = gui,
		Name = "Cover",
		BackgroundColor3 = Theme.Color.Void,
		BackgroundTransparency = 0,
		-- Not a ScreenGui: this is the Frame that owns the fade.
		ZIndex = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	})
	coverFrame = cover
	UIBuild.new("Frame", {
		Parent = cover,
		BackgroundColor3 = Theme.Color.Amber,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 44, 0, 3),
		Position = UDim2.new(0.5, -22, 0.5, -62),
	})
	UIBuild.text({
		Parent = cover,
		Text = "RELIC RUSH",
		Font = Theme.Font.Display,
		TextSize = 34,
		TextColor3 = Theme.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0.5, -52),
		Size = UDim2.new(1, 0, 0, 44),
	})
	UIBuild.text({
		Parent = cover,
		Text = "PREPARING YOUR EXPEDITION",
		TextSize = 11,
		TextColor3 = Theme.Color.Teal,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0.5, -4),
		Size = UDim2.new(1, 0, 0, 18),
	})
	local hint = UIBuild.text({
		Parent = cover,
		Text = "Loading your profile...",
		TextSize = 10,
		TextColor3 = Theme.Color.TextDim,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0.5, 14),
		Size = UDim2.new(1, 0, 0, 18),
	})

	-- If the profile is slow, say so instead of leaving a silent screen.
	task.spawn(function()
		while gui do
			task.wait(1)
			if gui and os.clock() - shownAt > 4 then
				hint.Text = "Still loading. The server is busy."
			end
		end
	end)

	app.onState(function()
		hide()
	end)
end

return Loading
