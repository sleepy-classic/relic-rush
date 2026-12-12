--!nocheck
-- Audio: short, quiet interface sounds from the Roblox built-in library. The
-- mute setting lives in the profile and is checked on every play.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cues = require(ReplicatedStorage.Shared.Audio)

local Audio = {}

local enabled = true
local folder = nil
local lastPlay = {}
local lastEventKey = nil

local function now()
	return os.clock()
end

function Audio.setEnabled(value)
	enabled = value == true
end

function Audio.play(name)
	if not enabled or not folder then
		return false
	end
	local cue = Cues.cue(name)
	if not cue then
		return false
	end
	-- Thin rate limit so a burst of taps cannot stack the same cue.
	local stamp = now()
	if lastPlay[name] and stamp - lastPlay[name] < 0.05 then
		return false
	end
	lastPlay[name] = stamp
	local sound = Instance.new("Sound")
	sound.Name = "Cue_" .. name
	sound.SoundId = cue.id
	sound.Volume = math.min(Cues.maxVolume, cue.volume or 0.1)
	sound.PlaybackSpeed = cue.pitch or 1
	sound.Parent = folder
	sound:Play()
	task.delay(3, function()
		sound:Destroy()
	end)
	return true
end

function Audio.init(app)
	folder = Instance.new("Folder")
	folder.Name = "RelicRushCues"
	folder.Parent = SoundService
	app.sound = Audio.play
	app.onState(function(state)
		Audio.setEnabled(Cues.shouldPlay(state and state.settings))
		-- Event start: the id and cycle pair changes once per event run.
		local event = state and state.event
		if event and event.active then
			local key = tostring(event.id) .. ":" .. tostring(event.cycleKey)
			if key ~= lastEventKey then
				lastEventKey = key
				Audio.play("event")
			end
		end
	end)
end

return Audio
