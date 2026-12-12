--!nocheck
-- CameraIntro: a short first-join shot of the outpost door that eases back to
-- the character in 1.4 seconds. Reduced motion skips it. After the shot the
-- normal Roblox camera takes over, so walking near the building keeps the
-- standard smooth follow.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CameraIntro = {}

local DURATION = 1.4

function CameraIntro.init(app)
	local player = Players.LocalPlayer
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	task.spawn(function()
		-- Wait for the first state so a reduced-motion player never sees it.
		for _ = 1, 40 do
			if app.ready and app.state then
				break
			end
			task.wait(0.1)
		end
		local settings = (app.state and app.state.settings) or {}
		if settings.reducedMotion then
			return
		end
		local character = player.Character or player.CharacterAdded:Wait()
		local root = character:WaitForChild("HumanoidRootPart", 6)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then
			return
		end

		-- The character spawns facing the outpost door, so the shot looks forward
		-- from behind the character and shows the building, then settles behind.
		local door = root.Position + root.CFrame.LookVector * 46 + Vector3.new(0, 12, 0)
		local startCFrame = CFrame.lookAt(root.Position - root.CFrame.LookVector * 24 + Vector3.new(0, 15, 0), door)
		local finishCFrame = CFrame.lookAt(root.Position - root.CFrame.LookVector * 15 + Vector3.new(0, 8, 0), root.Position + Vector3.new(0, 1, 0))

		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = startCFrame
		local tween = TweenService:Create(
			camera,
			TweenInfo.new(DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = finishCFrame }
		)
		tween:Play()
		task.wait(DURATION + 0.05)
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
		-- A small distance keeps the character readable and the door in frame.
		player.CameraMaxZoomDistance = math.max(player.CameraMaxZoomDistance, 24)
	end)
end

return CameraIntro
