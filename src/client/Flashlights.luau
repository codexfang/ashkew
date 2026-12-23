--!strict
-- Your torch, and everybody else's. Yours hangs off the camera with a little lag so it
-- feels hand-held; other players' are drawn from their "Flashlight" attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Sounds = require(script.Parent.Sounds)

local Remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Flashlight") :: RemoteEvent

local Flashlights = {}

local player = Players.LocalPlayer
local on = false
local holder: Part
local beam: SpotLight
local spill: SpotLight
local others: { [Player]: Part } = {}

-- 0..1: how badly something nearby is interfering with it. Set by HerClient.
Flashlights.interference = 0

local function makeTorch(own: boolean): (Part, SpotLight, SpotLight)
	local part = Instance.new("Part")
	part.Name = "Torch"
	part.Size = Vector3.one * 0.1
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	local function light(angle: number, brightness: number, range: number, shadows: boolean): SpotLight
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Front
		l.Angle = angle
		l.Brightness = brightness
		l.Range = range
		l.Shadows = shadows
		l.Color = Color3.fromRGB(255, 236, 204)
		l.Parent = part
		return l
	end
	-- A tight hot spot inside a wide dim one, like a real cheap torch.
	return part, light(38, if own then 2.6 else 2, 58, true), light(82, 0.6, 30, false)
end

function Flashlights.toggle()
	on = not on
	Sounds.play("Switch", 0.35, 1.3)
	Remote:FireServer(on)
end

function Flashlights.set(value: boolean)
	if on ~= value then
		Flashlights.toggle()
	end
end

local function update(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local state = player:GetAttribute("State")
	local usable = on and state ~= "Hidden" and state ~= "Lost" and state ~= "Escaped"
	local flicker = 1
	if Flashlights.interference > 0.05 then
		local noise = math.noise(os.clock() * 13, 3.1)
		flicker = if noise > 0.55 - Flashlights.interference * 0.75 then 0.12 else 1
	end
	beam.Enabled, spill.Enabled = usable, usable
	beam.Brightness, spill.Brightness = 2.6 * flicker, 0.6 * flicker
	local goal = camera.CFrame * CFrame.new(0.7, -0.6, -0.4) * CFrame.Angles(math.rad(2), math.rad(2), 0)
	holder.CFrame = CFrame.new(goal.Position) * holder.CFrame.Rotation:Lerp(goal.Rotation, math.min(1, dt * 14))

	for _, other in Players:GetPlayers() do
		if other == player then
			continue
		end
		local character = other.Character
		local head = character and character:FindFirstChild("Head") :: BasePart?
		local torch = others[other]
		if head and other:GetAttribute("Flashlight") and other:GetAttribute("State") ~= "Hidden" then
			if not torch then
				torch = makeTorch(false)
				torch.Parent = workspace.CurrentCamera
				others[other] = torch
			end
			torch.CFrame = head.CFrame * CFrame.new(0.5, -0.6, -1)
		elseif torch then
			torch:Destroy()
			others[other] = nil
		end
	end
end

function Flashlights.start()
	holder, beam, spill = makeTorch(true)
	holder.Parent = workspace.CurrentCamera
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonY) then
			Flashlights.toggle()
		end
	end)
	Players.PlayerRemoving:Connect(function(other)
		local torch = others[other]
		if torch then
			torch:Destroy()
			others[other] = nil
		end
	end)
	RunService:BindToRenderStep("AshkewTorch", Enum.RenderPriority.Camera.Value + 2, update)
end

return Flashlights
