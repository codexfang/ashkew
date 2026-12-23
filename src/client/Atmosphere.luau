--!strict
-- Light, air and lens. Purely local and cosmetic.
--
--   * Each room has its own mood; the meter drains colour and thickens the air on top.
--   * Ceiling lights flicker more and more often as the meter climbs.
--   * Past 60% the view starts to "breathe". When the motel folds, it is crushed in.
--   * Only lights near you are switched on, so a long level stays cheap to draw.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Config = require(ReplicatedStorage.Shared.Config)
local RoomRegistry = require(ReplicatedStorage.Shared.RoomRegistry)
local Settings = require(script.Parent.Settings)
local Sounds = require(script.Parent.Sounds)

local Atmosphere = {}

local BREATHE_START = 0.6
local LIGHT_REACH = 95

local colour: ColorCorrectionEffect
local flash: ColorCorrectionEffect
local blur: BlurEffect
local bloom: BloomEffect
local air: Atmosphere

type Mood = { Ambient: Color3, FogColor: Color3, Density: number, Tint: Color3, Exposure: number? }
local rgb = Color3.fromRGB

local LOT: Mood = { Ambient = rgb(62, 72, 98), FogColor = rgb(46, 58, 88), Density = 0.4, Tint = rgb(224, 234, 255), Exposure = 0.95 }
local HALL: Mood = { Exposure = -0.1, Ambient = rgb(20, 17, 17), FogColor = rgb(20, 14, 12), Density = 0.32, Tint = rgb(255, 230, 206) }
local DAWN: Mood = { Ambient = rgb(120, 104, 96), FogColor = rgb(236, 190, 150), Density = 0.4, Tint = rgb(255, 236, 214) }

local shown = 0 -- smoothed meter fraction actually being rendered
local nextFlicker = 0
local blackout = 0 -- 1 is pitch dark
local blackoutUntil = 0
local foldStarted: number? = nil
local shake = 0

-- Read by the camera each frame.
Atmosphere.fovOffset = 0

local function currentMood(): Mood
	local phase = ReplicatedStorage:GetAttribute("Phase")
	if phase == "Escaped" then
		return DAWN
	elseif phase == "Study" or phase == "Stage" or phase == "Reveal" then
		local folder = Attr.stageRoom()
		local def = if folder then RoomRegistry.byId[Attr.string(folder, "RoomId")] else nil
		return if def then (def.mood :: any) :: Mood else HALL
	end
	local camera = workspace.CurrentCamera
	return if camera and camera.CFrame.Position.Z > -0.5 then LOT else HALL
end

local function meterFraction(): number
	local phase = ReplicatedStorage:GetAttribute("Phase")
	-- Outside a run the meter still holds the last value; don't haunt the parking lot.
	if phase == "Lobby" or phase == "Countdown" or phase == "Escaped" then
		return 0
	end
	return math.clamp(Attr.run("Meter") / Config.MeterMax, 0, 1)
end

-- Lights ---------------------------------------------------------------------------------

type Fixture = { light: Light, part: BasePart, base: number, colour: Color3, ceiling: boolean }
local fixtures: { [Light]: Fixture } = {}
local near: { Fixture } = {}
local sinceScan = 0

local function track(d: Instance)
	if not d:IsA("Light") then
		return
	end
	local parent = d.Parent
	if parent and parent:IsA("BasePart") then
		fixtures[d] = { light = d, part = parent, base = d.Brightness, colour = parent.Color, ceiling = parent.Name == "CeilingLight" }
	end
end

local function scanLights()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	table.clear(near)
	for light, fixture in fixtures do
		if not light.Parent then
			fixtures[light] = nil
			continue
		end
		local on = (fixture.part.Position - eye).Magnitude < LIGHT_REACH
		if light.Enabled ~= on then
			light.Enabled = on
		end
		if on and fixture.ceiling then
			table.insert(near, fixture)
		end
	end
end

local function dim(k: number)
	for _, f in near do
		f.light.Brightness = f.base * k
		f.part.Color = f.colour:Lerp(Color3.new(0.04, 0.04, 0.04), 1 - k)
	end
end

local flickering = false
local function flicker()
	if flickering or #near == 0 or blackout > 0.1 then
		return
	end
	flickering = true
	Sounds.playAt("Flicker", near[math.random(1, #near)].part.Position, 0.35 + 0.4 * shown, 0.9 + math.random() * 0.25)
	task.spawn(function()
		if Settings.reduceFlashing then
			dim(0.55)
			task.wait(0.5)
		else
			for _ = 1, math.random(1, 3) do
				dim(0.06)
				task.wait(0.05 + math.random() * 0.1)
				dim(0.5 + math.random() * 0.5)
				task.wait(0.06 + math.random() * 0.12)
			end
		end
		dim(1)
		flickering = false
	end)
end

function Atmosphere.flicker()
	flicker()
end

-- Kills every light for a moment.
function Atmosphere.blackout(seconds: number)
	blackoutUntil = os.clock() + seconds
	Sounds.play("PowerDown", 0.7, 0.8)
	task.delay(seconds, function()
		Sounds.play("Switch", 0.5, 0.9)
	end)
end

function Atmosphere.flash(color: Color3, strength: number)
	if Settings.reduceFlashing then
		strength *= 0.25
	end
	flash.TintColor = color
	flash.Brightness = strength
end

function Atmosphere.shake(amount: number)
	shake = math.max(shake, amount)
end

function Atmosphere.getShake(): number
	return shake
end

-- Frame -----------------------------------------------------------------------------------

local function update(dt: number)
	local now = os.clock()
	sinceScan += dt
	if sinceScan > 0.4 then
		sinceScan = 0
		scanLights()
	end

	shown += (meterFraction() - shown) * math.min(1, dt * 1.5)
	local t = shown
	local k = math.min(1, dt * 1.8)

	local mood = currentMood()
	-- Room moods are written dark on purpose; this is the floor that keeps them readable.
	local ambient = Color3.new(mood.Ambient.R * 1.1, mood.Ambient.G * 1.1, mood.Ambient.B * 1.1)
	Lighting.Ambient = Lighting.Ambient:Lerp(ambient, k)
	Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(ambient, k)
	Lighting.ExposureCompensation += ((mood.Exposure or 0.15) - Lighting.ExposureCompensation) * k
	air.Color = air.Color:Lerp(mood.FogColor, k)
	air.Decay = air.Color
	air.Density += (mood.Density + 0.12 * t - air.Density) * k

	-- Blackouts snap on and ease off.
	local dark = now < blackoutUntil
	local was = blackout
	blackout = if dark then math.min(1, blackout + dt * 9) else math.max(0, blackout - dt * 2.2)
	if blackout > 0 or was > 0 then
		dim(1 - blackout)
	end

	colour.TintColor = colour.TintColor:Lerp(mood.Tint:Lerp(rgb(255, 150, 140), t * 0.7), k)
	colour.Saturation = -0.12 - 0.5 * t
	colour.Contrast = 0.12 + 0.24 * t
	colour.Brightness = -0.03 - 0.05 * t - 0.4 * blackout
	flash.Brightness += (0 - flash.Brightness) * math.min(1, dt * 5)
	flash.TintColor = flash.TintColor:Lerp(Color3.new(1, 1, 1), math.min(1, dt * 5))
	shake = math.max(0, shake - dt * 1.4)

	-- Flicker interval shrinks from ~14s at an empty meter to ~1s near full.
	if now >= nextFlicker then
		if t > 0.04 then
			flicker()
		end
		nextFlicker = now + (14 - 13 * t) * (0.6 + math.random() * 0.8)
	end

	local fov, blurSize = 0, 0
	if t > BREATHE_START then
		local breathe = (t - BREATHE_START) / (1 - BREATHE_START)
		fov = breathe * 5 * math.sin(now * 1.3)
		blurSize = breathe * 5 * (0.5 + 0.5 * math.sin(now * 2.1))
	end
	if foldStarted then
		local crush = math.sin(math.clamp((now - foldStarted) / 2.5, 0, 1) * math.pi * 0.5)
		fov += 45 * crush
		blurSize = math.max(blurSize, 22 * crush)
		colour.Brightness = -0.1 - 0.8 * crush
	end
	Atmosphere.fovOffset = fov
	blur.Size = blurSize
end

local function effect(class: string, name: string): any
	local e = Instance.new(class)
	e.Name = name
	e.Parent = Lighting
	return e
end

function Atmosphere.start()
	colour = effect("ColorCorrectionEffect", "AshkewColour")
	flash = effect("ColorCorrectionEffect", "AshkewFlash")
	blur = effect("BlurEffect", "AshkewBlur")
	blur.Size = 0
	bloom = effect("BloomEffect", "AshkewBloom")
	bloom.Intensity = 0.55
	bloom.Size = 30
	bloom.Threshold = 1.05
	air = effect("Atmosphere", "AshkewAir")
	air.Density = 0.35
	air.Haze = 1.6
	air.Glare = 0
	air.Offset = 0
	air.Color = LOT.FogColor
	air.Decay = LOT.FogColor

	-- Newer lighting options; harmless if a property isn't there.
	pcall(function()
		Lighting.LightingStyle = Enum.LightingStyle.Realistic
		Lighting.PrioritizeLightingQuality = true
	end)

	for _, d in workspace:GetDescendants() do
		track(d)
	end
	workspace.DescendantAdded:Connect(track)

	ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(function()
		foldStarted = if ReplicatedStorage:GetAttribute("Phase") == "Folded" then os.clock() else nil
	end)
	RunService:BindToRenderStep("AshkewAtmosphere", Enum.RenderPriority.Camera.Value - 1, update)

	-- Dust in the hall lights.
	local function dust(bulb: Instance)
		if not bulb:IsA("BasePart") then
			return
		end
		local p = Instance.new("ParticleEmitter")
		p.Name = "Dust"
		p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		p.Rate = 2
		p.Lifetime = NumberRange.new(5, 9)
		p.Speed = NumberRange.new(0.1, 0.4)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Size = NumberSequence.new(0.05)
		p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.55), NumberSequenceKeypoint.new(1, 1) })
		p.LightInfluence = 0.6
		p.Parent = bulb
	end
	for _, bulb in CollectionService:GetTagged("HallLight") do
		dust(bulb)
	end
	CollectionService:GetInstanceAddedSignal("HallLight"):Connect(dust)
end

return Atmosphere
