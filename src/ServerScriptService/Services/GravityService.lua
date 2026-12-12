--!nocheck
-- GravityService: low-gravity pockets in Astral Crater. A BodyForce lifts part
-- of the player's weight while they stand in the bowl, and is removed on exit.
-- Server-owned and cheap: two checks a second.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Regions = require(ReplicatedStorage.Config.Regions)
local PlayerData = require(script.Parent.PlayerDataService)

local GravityService = {}

local function root(player)
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return part
end

local function clearForce(part)
	local force = part and part:FindFirstChild("LowGravityForce")
	if force then
		force:Destroy()
	end
end

local function inside(zone, def, position)
	local center = def.center
	local dx = position.X - (center.X + zone.x)
	local dz = position.Z - (center.Z + zone.z)
	return dx * dx + dz * dz <= zone.radius * zone.radius
end

local function tick()
	local def = Regions.get("astral")
	local zone = def and def.lowGravity
	if not zone then
		return
	end
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		local part = root(player)
		if not part then
			continue
		end
		local data = PlayerData.Get(player)
		local inZone = data and data.region == "astral" and inside(zone, def, part.Position)
		local force = part:FindFirstChild("LowGravityForce")
		if inZone then
			if not force then
				force = Instance.new("BodyForce")
				force.Name = "LowGravityForce"
				force.ApplyAtCenterOfMass = true
				force.Parent = part
			end
			local lift = part.AssemblyMass * Workspace.Gravity * (1 - (zone.multiplier or 0.45))
			force.Force = Vector3.new(0, lift, 0)
		elseif force then
			clearForce(part)
		end
	end
end

function GravityService.Start()
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		local part = root(player)
		clearForce(part)
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			pcall(tick)
		end
	end)
end

return GravityService
