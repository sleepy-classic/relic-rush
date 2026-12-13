--!nocheck
-- Audio: the cue table for short interface sounds. Every cue uses a sound that
-- ships inside the Roblox client (rbxasset://sounds/...), so nothing has to be
-- uploaded, and every cue stays quiet. The client checks the mute setting.
local Audio = {}

Audio.cues = {
	hit = { id = "rbxasset://sounds/hit.wav", volume = 0.16, pitch = 1.08 },
	miss = { id = "rbxasset://sounds/collide.wav", volume = 0.10, pitch = 0.85 },
	found = { id = "rbxasset://sounds/victory.wav", volume = 0.16, pitch = 1 },
	sell = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.18, pitch = 1 },
	study = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.16, pitch = 1.2 },
	upgrade = { id = "rbxasset://sounds/button.wav", volume = 0.18, pitch = 1 },
	claim = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.18, pitch = 1.35 },
	event = { id = "rbxasset://sounds/bass.wav", volume = 0.12, pitch = 1 },
	scan = { id = "rbxasset://sounds/switch.wav", volume = 0.12, pitch = 1.1 },
	-- Effects cues. Same built-in library, kept quiet.
	dig = { id = "rbxasset://sounds/switch.wav", volume = 0.10, pitch = 0.82 },
	digDone = { id = "rbxasset://sounds/collide.wav", volume = 0.12, pitch = 1.1 },
	relic = { id = "rbxasset://sounds/victory.wav", volume = 0.14, pitch = 1.05 },
	rarity = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.14, pitch = 0.95 },
	rarityHigh = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.16, pitch = 1.25 },
	rarityTop = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.18, pitch = 1.5 },
	machine = { id = "rbxasset://sounds/button.wav", volume = 0.08, pitch = 0.9 },
	prestige = { id = "rbxasset://sounds/victory.wav", volume = 0.16, pitch = 0.85 },
	purchase = { id = "rbxasset://sounds/button.wav", volume = 0.15, pitch = 1.15 },
	coin = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.12, pitch = 1.6 },
	travel = { id = "rbxasset://sounds/bass.wav", volume = 0.10, pitch = 1.3 },
}

Audio.maxVolume = 0.25

function Audio.cue(name)
	return Audio.cues[name]
end

function Audio.shouldPlay(settings)
	if type(settings) ~= "table" then
		return true
	end
	return settings.muted ~= true
end

return Audio
