--!nocheck
-- Net: the two remotes used by the game.
-- Request (RemoteFunction) is client -> server. Every call carries an action id
-- and a flat table payload; the server validates type, range and rate.
-- Push (RemoteEvent) is server -> client state and notifications.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

return {
	Request = Remotes:WaitForChild("Request"),
	Push = Remotes:WaitForChild("Push"),
}
