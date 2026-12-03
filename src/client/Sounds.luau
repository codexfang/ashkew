-- All game audio, played locally. Sound IDs live in Config.Sounds; any left empty
-- are simply skipped, so the game runs silently until you pick sounds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StageResult = Remotes:WaitForChild("StageResult") :: RemoteEvent

local Sounds = {}

local folder: Folder
local ambience: Sound? = nil
local ambienceTarget = 0 -- volume the ambience is fading toward

local function idFor(name: string): string?
	local id = Config.Sounds[name]
	if type(id) ~= "string" or id == "" then
		return nil
	end
	return id
end

-- Fire-and-forget one-shot. `volume` and `pitch` are optional.
function Sounds.play(name: string, volume: number?, pitch: number?)
	local id = idFor(name)
	if not id then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.6
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = folder
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
	-- Safety net in case Ended never fires (bad ID, failed load).
	task.delay(15, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

local function meterFraction(): number
	local meter = ReplicatedStorage:GetAttribute("Meter") or 0
	return math.clamp(meter / Config.MeterMax, 0, 1)
end

local function onPhaseChanged()
	local phase = ReplicatedStorage:GetAttribute("Phase")
	ambienceTarget = if phase == "Stage" then 1 else 0
	if phase == "Folded" then
		Sounds.play("Fold", 0.9)
	elseif phase == "Escaped" then
		Sounds.play("Escape", 0.7)
	end
end

function Sounds.start()
	folder = Instance.new("Folder")
	folder.Name = "AshkewSounds"
	folder.Parent = SoundService

	-- Small motel room: make everything echo like one.
	SoundService.AmbientReverb = Enum.ReverbType.Room

	local ambienceId = idFor("Ambience")
	if ambienceId then
		local sound = Instance.new("Sound")
		sound.Name = "Ambience"
		sound.SoundId = ambienceId
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = folder
		sound:Play()
		ambience = sound
	end

	StageResult.OnClientEvent:Connect(function(result)
		Sounds.play(if result.correct then "RevealCorrect" else "RevealWrong", 0.8)
	end)

	ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(onPhaseChanged)
	onPhaseChanged()

	-- The hum gets louder and sinks in pitch as the meter fills.
	RunService.Heartbeat:Connect(function(dt)
		local sound = ambience
		if not sound then
			return
		end
		local t = meterFraction()
		local targetVolume = ambienceTarget * (0.25 + 0.5 * t)
		sound.Volume += (targetVolume - sound.Volume) * math.min(1, dt * 1.5)
		sound.PlaybackSpeed = 1 - 0.3 * t
	end)
end

return Sounds
