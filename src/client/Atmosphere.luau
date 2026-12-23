-- Makes the room feel worse as the anomaly meter rises. Purely local and cosmetic.
--
--   * Colour drains and tints red, contrast climbs.
--   * The ceiling light flickers more and more often.
--   * Past 60% the camera starts to "breathe" (FOV sway + blur pulse).
--   * When the room folds, the view crushes in and fades to black.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Sounds = require(script.Parent.Sounds)

local Atmosphere = {}

local BASE_FOV = 70
local BREATHE_START = 0.6 -- meter fraction where the camera starts to sway
local FOLD_SECONDS = 2.5

local colour: ColorCorrectionEffect
local blur: BlurEffect

local shown = 0 -- smoothed meter fraction actually being rendered
local nextFlicker = 0
local flickering = false
local foldStarted: number? = nil

local function targetIntensity(): number
	-- Between rounds the meter still holds the last round's value; don't haunt the lobby.
	local phase = ReplicatedStorage:GetAttribute("Phase")
	if phase ~= "Stage" and phase ~= "Folded" then
		return 0
	end
	local meter = ReplicatedStorage:GetAttribute("Meter") or 0
	return math.clamp(meter / Config.MeterMax, 0, 1)
end

-- Every light fixture named CeilingLight in the current room's shell.
local function ceilingLights(): { PointLight }
	local lights = {}
	local room = workspace:FindFirstChild("Room")
	local shell = room and room:FindFirstChild("Shell")
	if shell then
		for _, fixture in shell:GetChildren() do
			local light = if fixture.Name == "CeilingLight" then fixture:FindFirstChildOfClass("PointLight") else nil
			if light then
				table.insert(lights, light)
			end
		end
	end
	return lights
end

-- One flicker = one or two short dips of the ceiling light.
local function flicker()
	local lights = ceilingLights()
	if #lights == 0 or flickering then
		return
	end
	local original: { [PointLight]: number } = {}
	for _, light in lights do
		original[light] = light.Brightness
	end
	flickering = true
	Sounds.play("Flicker", 0.35 + 0.4 * shown, 0.9 + math.random() * 0.2)
	task.spawn(function()
		local dips = if math.random() < 0.4 then 2 else 1
		for _ = 1, dips do
			for _, light in lights do
				light.Brightness = 0.03
			end
			task.wait(0.04 + math.random() * 0.12)
			for light, brightness in original do
				light.Brightness = brightness
			end
			task.wait(0.05 + math.random() * 0.1)
		end
		flickering = false
	end)
end

local function update(dt: number)
	local now = os.clock()
	shown += (targetIntensity() - shown) * math.min(1, dt * 1.5)
	local t = shown

	colour.Saturation = -0.1 - 0.65 * t
	colour.Contrast = 0.05 + 0.3 * t
	colour.Brightness = -0.06 * t
	colour.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 165, 160), t)

	-- Flicker interval shrinks from ~12s at an empty meter to ~0.6s near full.
	if now >= nextFlicker then
		if t > 0.05 then
			flicker()
		end
		local interval = 12 - 11.4 * t
		nextFlicker = now + interval * (0.6 + math.random() * 0.8)
	end

	local camera = workspace.CurrentCamera
	local fov = BASE_FOV
	local blurSize = 0

	if t > BREATHE_START then
		local breathe = (t - BREATHE_START) / (1 - BREATHE_START)
		fov += breathe * 5 * math.sin(now * 1.3)
		blurSize = breathe * 6 * (0.5 + 0.5 * math.sin(now * 2.1))
	end

	if foldStarted then
		local p = math.clamp((now - foldStarted) / FOLD_SECONDS, 0, 1)
		local crush = math.sin(p * math.pi * 0.5) -- eases in fast, settles
		fov = BASE_FOV + 50 * crush
		blurSize = math.max(blurSize, 24 * crush)
		colour.Brightness = -0.06 - 0.9 * crush
	end

	if camera then
		camera.FieldOfView = fov
	end
	blur.Size = blurSize
end

function Atmosphere.start()
	colour = Instance.new("ColorCorrectionEffect")
	colour.Name = "AshkewColour"
	colour.Parent = Lighting

	blur = Instance.new("BlurEffect")
	blur.Name = "AshkewBlur"
	blur.Size = 0
	blur.Parent = Lighting

	ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = ReplicatedStorage:GetAttribute("Phase")
		foldStarted = if phase == "Folded" then os.clock() else nil
	end)

	RunService.RenderStepped:Connect(update)
end

return Atmosphere
