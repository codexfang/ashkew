--!strict
-- All game audio, played locally. Sound IDs live in Config.Sounds; any left empty are
-- simply skipped.
--
-- The ambience is three loops that are always running and cross-faded: a room tone that
-- sinks in pitch as the meter fills, a dread layer that swells with it, and rain outside.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Config = require(ReplicatedStorage.Shared.Config)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StageResult = Remotes:WaitForChild("StageResult") :: RemoteEvent

local Sounds = {}

type Loop = { sound: Sound, volume: number, speed: number }

local group: SoundGroup
local loops: { [string]: Loop } = {}

local function idFor(name: string): string?
	local id = Config.Sounds[name]
	return if type(id) == "string" and id ~= "" then id else nil
end

local function make(name: string, parent: Instance): Sound?
	local id = idFor(name)
	if not id then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.SoundGroup = group
	sound.Parent = parent
	return sound
end

local function release(sound: Sound, holder: Instance?)
	local doomed: Instance = holder or sound
	sound.Ended:Once(function()
		doomed:Destroy()
	end)
	-- Safety net in case Ended never fires (bad ID, failed load).
	task.delay(25, function()
		doomed:Destroy()
	end)
end

-- Fire-and-forget one-shot. `volume` and `pitch` are optional.
function Sounds.play(name: string, volume: number?, pitch: number?): Sound?
	local sound = make(name, group)
	if sound then
		sound.Volume = volume or 0.6
		sound.PlaybackSpeed = pitch or 1
		sound:Play()
		release(sound)
	end
	return sound
end

-- One-shot coming from a place in the world.
function Sounds.playAt(name: string, position: Vector3, volume: number?, pitch: number?, reach: number?)
	if not idFor(name) then
		return
	end
	local holder = Instance.new("Attachment")
	holder.Name = "SoundAt"
	holder.Position = position -- an attachment under Terrain uses world space
	holder.Parent = workspace.Terrain
	local sound = make(name, holder)
	if sound then
		sound.Volume = volume or 0.7
		sound.PlaybackSpeed = pitch or 1
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 6
		sound.RollOffMaxDistance = reach or 90
		sound:Play()
		release(sound, holder)
	end
end

-- A loop attached to something, controlled by the caller.
function Sounds.attach(name: string, parent: Instance, reach: number?): Sound?
	local sound = make(name, parent)
	if sound then
		sound.Looped = true
		sound.Volume = 0
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 5
		sound.RollOffMaxDistance = reach or 80
		sound:Play()
	end
	return sound
end

-- Sets where a background loop is heading; it fades there by itself.
function Sounds.loop(name: string, volume: number, speed: number?)
	local loop = loops[name]
	if not loop then
		local sound = make(name, group)
		if not sound then
			return
		end
		sound.Looped = true
		sound.Volume = 0
		sound:Play()
		loop = { sound = sound, volume = 0, speed = 1 }
		loops[name] = loop
	end
	loop.volume = volume
	loop.speed = speed or 1
end

function Sounds.setMasterVolume(volume: number)
	group.Volume = volume
end

local function updateAmbience(dt: number)
	local phase = ReplicatedStorage:GetAttribute("Phase")
	local meter = math.clamp(Attr.run("Meter") / Config.MeterMax, 0, 1)
	local indoors = phase == "Crossing" or phase == "Study" or phase == "Stage" or phase == "Reveal"
	local ended = phase == "Escaped" or phase == "Folded"

	Sounds.loop("RoomTone", if indoors then 0.3 + 0.25 * meter elseif ended then 0 else 0.1, 1 - 0.3 * meter)
	Sounds.loop("Dread", if indoors then 0.05 + 0.5 * meter * meter elseif phase == "Folded" then 0.5 else 0, 0.9)
	Sounds.loop("Rain", if phase == "Lobby" or phase == "Countdown" then 0.5 elseif indoors then 0.05 elseif phase == "Escaped" then 0.16 else 0)
	Sounds.loop("ChaseMusic", if phase == "Chase" then 0.75 else 0)
	Sounds.loop("LobbyMusic", if phase == "Lobby" or phase == "Countdown" then 0.22 elseif phase == "Escaped" then 0.3 else 0)

	local k = math.min(1, dt * 1.6)
	for _, loop in loops do
		loop.sound.Volume += (loop.volume - loop.sound.Volume) * k
		loop.sound.PlaybackSpeed += (loop.speed - loop.sound.PlaybackSpeed) * k
	end
end

function Sounds.start()
	group = Instance.new("SoundGroup")
	group.Name = "Ashkew"
	group.Volume = 1
	group.Parent = SoundService

	-- Old plaster and carpet: close, slightly boxy.
	SoundService.AmbientReverb = Enum.ReverbType.Room

	local compressor = Instance.new("CompressorSoundEffect") -- keeps stings from clipping
	compressor.Threshold = -14
	compressor.Ratio = 6
	compressor.Parent = group

	StageResult.OnClientEvent:Connect(function(result)
		Sounds.play(if result.correct then "RevealCorrect" else "RevealWrong", 0.75)
	end)
	ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = ReplicatedStorage:GetAttribute("Phase")
		if phase == "Folded" then
			Sounds.play("Fold", 0.9)
		elseif phase == "Chase" then
			-- Always start the chase track from the top.
			local loop = loops.ChaseMusic
			if loop then
				loop.sound.TimePosition = 0
				loop.sound.Volume = 0.6
			end
		end
	end)
	RunService.Heartbeat:Connect(updateAmbience)
end

return Sounds
