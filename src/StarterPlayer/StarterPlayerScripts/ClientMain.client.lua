--!nocheck
-- RELIC RUSH client entry point.
-- The controllers sit in ReplicatedStorage, not under StarterPlayerScripts, so
-- they are present in every built place. A missing controller tree is a build
-- error: stop loudly instead of running a client with no UI.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local client = ReplicatedStorage:WaitForChild("Client", 10)
local controllers = client and client:FindFirstChild("Controllers")
if not controllers or not controllers:FindFirstChild("App") then
	error("[RelicRush] ReplicatedStorage.Client.Controllers.App is missing from the built place. The client cannot start. Rebuild the place with Rojo.", 0)
end

local App = require(ReplicatedStorage.Client.Controllers.App)
App.start()
