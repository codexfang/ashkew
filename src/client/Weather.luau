--!strict
-- Rain in the parking lot, distant lightning, and a neon sign on its last legs.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atmosphere = require(script.Parent.Atmosphere)
local Settings = require(script.Parent.Settings)
local Sounds = require(script.Parent.Sounds)

local Weather = {}

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local p = Instance.new("ParticleEmitter")
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

function Weather.start()
	local cloud = Instance.new("Part")
	cloud.Name = "RainCloud"
	cloud.Size = Vector3.new(70, 1, 70)
	cloud.Transparency = 1
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CanTouch = false
	cloud.Parent = workspace

	local rain = emitter(cloud, {
		Name = "Rain",
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		EmissionDirection = Enum.NormalId.Bottom,
		Rate = 420,
		Lifetime = NumberRange.new(0.55, 0.7),
		Speed = NumberRange.new(62, 74),
		SpreadAngle = Vector2.new(2, 2),
		Acceleration = Vector3.new(4, -40, 0),
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		Squash = NumberSequence.new(3),
		Size = NumberSequence.new(0.34),
		Transparency = NumberSequence.new(0.5),
		Color = ColorSequence.new(Color3.fromRGB(176, 196, 226)),
		LightInfluence = 0.15,
		LightEmission = 0.35,
	})
	local mist = emitter(cloud, {
		Name = "Mist",
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		EmissionDirection = Enum.NormalId.Bottom,
		Rate = 7,
		Lifetime = NumberRange.new(9, 13),
		Speed = NumberRange.new(3, 4),
		Acceleration = Vector3.new(0.5, 0.2, 0),
		Drag = 0.4,
		Size = NumberSequence.new(16, 26),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.93), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(110, 124, 150)),
		LightInfluence = 1,
		RotSpeed = NumberRange.new(-6, 6),
	})

	RunService.Heartbeat:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local outside = eye.Z > 8 and ReplicatedStorage:GetAttribute("Phase") ~= "Escaped"
		rain.Enabled = outside
		mist.Enabled = outside
		-- Stays over open ground: never lets rain fall through the motel roof.
		cloud.CFrame = CFrame.new(eye.X, eye.Y + 26, math.max(eye.Z, 46))
	end)

	task.spawn(function()
		while true do
			task.wait(18 + math.random() * 30)
			local camera = workspace.CurrentCamera
			if camera and camera.CFrame.Position.Z > 0 and ReplicatedStorage:GetAttribute("Phase") ~= "Escaped" then
				if not Settings.reduceFlashing then
					Atmosphere.flash(Color3.fromRGB(190, 210, 255), 0.22)
					task.wait(0.12)
					Atmosphere.flash(Color3.fromRGB(190, 210, 255), 0.3)
				end
				task.wait(0.6 + math.random() * 2)
				Sounds.play("Thunder", 0.5, 0.85 + math.random() * 0.2)
			end
		end
	end)

	-- One letter at a time, the sign gives up. Sometimes it says something else.
	task.spawn(function()
		while true do
			task.wait(3 + math.random() * 7)
			for _, face in CollectionService:GetTagged("NeonSign") do
				if math.random() < 0.4 then
					local label = face:FindFirstChildWhichIsA("TextLabel", true)
					local light = face:FindFirstChildWhichIsA("SurfaceLight")
					if label and light then
						local brightness, text = light.Brightness, label.Text
						local wrong = if face.Name == "NeonVacancy" and math.random() < 0.3 then "NO VACANCY" elseif face.Name == "NeonName" and math.random() < 0.15 then "START LIGHT" else text
						for _ = 1, if Settings.reduceFlashing then 1 else math.random(2, 4) do
							label.TextTransparency = 0.85
							light.Brightness = brightness * 0.1
							task.wait(0.04 + math.random() * 0.09)
							label.Text = wrong
							label.TextTransparency = 0
							light.Brightness = brightness
							task.wait(0.05 + math.random() * 0.1)
						end
						task.wait(if wrong ~= text then 0.5 else 0)
						label.Text = text
					end
				end
			end
		end
	end)
end

return Weather
