--!strict
-- First-person movement and the camera: sprinting, stamina, head bob, and the special
-- views for hiding, being caught, and watching the others.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Atmosphere = require(script.Parent.Atmosphere)
local Config = require(ReplicatedStorage.Shared.Config)
local Settings = require(script.Parent.Settings)
local Sounds = require(script.Parent.Sounds)

local LeaveHiding = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LeaveHiding") :: RemoteEvent

local Movement = {}

local player = Players.LocalPlayer
local BASE_FOV = 72

Movement.stamina = 1 -- 0..1, read by the HUD
Movement.enabled = false -- off while the title card is up
Movement.frozen = false -- the title camera, or a jumpscare, has control
Movement.sprintHeld = false -- touch button

local exhausted = false
local bob = 0
local roll = 0
local lookX, lookY = 0, 0 -- free look while the body is fixed in place
local fov = BASE_FOV
local lastState = ""
local watching: Player? = nil
local lastBreath = 0

local function state(): string
	local value = Attr.string(player, "State")
	return if value == "" then "Lot" else value
end

local function humanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function root(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function wantsSprint(): boolean
	return Movement.sprintHeld
		or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL3)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL2)
end

function Movement.isSprinting(): boolean
	local h = humanoid()
	return h ~= nil and h.WalkSpeed > Config.WalkSpeed + 1 and h.MoveDirection.Magnitude > 0.1
end

local function updateSpeed(h: Humanoid, dt: number)
	local moving = h.MoveDirection.Magnitude > 0.1
	local chased = ReplicatedStorage:GetAttribute("Phase") == "Chase"
	local sprint = wantsSprint() and moving and not exhausted
	if chased then
		Movement.stamina = 1 -- adrenaline
		exhausted = false
	elseif sprint then
		Movement.stamina = math.max(0, Movement.stamina - dt / Config.StaminaSeconds)
		if Movement.stamina == 0 then
			exhausted = true
			Sounds.play("Gasp", 0.5)
		end
	else
		Movement.stamina = math.min(1, Movement.stamina + dt / Config.StaminaRecoverSeconds)
		if exhausted and Movement.stamina > 0.35 then
			exhausted = false
		end
	end
	local goal = if not Movement.enabled then 0 elseif sprint then Config.SprintSpeed elseif exhausted then Config.WalkSpeed * 0.85 else Config.WalkSpeed
	h.WalkSpeed += (goal - h.WalkSpeed) * math.min(1, dt * 9)
end

-- Free look for when the character is anchored: mouse, touch-drag or right stick.
local stick = Vector2.zero
local function freeLook(dt: number, limitX: number, limitY: number)
	local delta = UserInputService:GetMouseDelta()
	lookX = math.clamp(lookX - delta.X * 0.0035 - stick.X * dt * 2, -limitX, limitX)
	lookY = math.clamp(lookY - delta.Y * 0.0035 + stick.Y * dt * 2, -limitY, limitY)
end

local function pickSomebodyToWatch(): Player?
	local current = watching
	if current and current.Parent and (current:GetAttribute("State") == "Alive" or current:GetAttribute("State") == "Hidden") then
		return current
	end
	for _, other in Players:GetPlayers() do
		if other ~= player and other:GetAttribute("State") == "Alive" then
			return other
		end
	end
	return nil
end

local function setFirstPerson(on: boolean)
	player.CameraMode = if on then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
end

local function onStateChanged(now: string)
	lookX, lookY = 0, 0
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	watching = nil
	local h = humanoid()
	if now == "Hidden" or now == "Down" then
		camera.CameraType = Enum.CameraType.Scriptable
		if now == "Hidden" then
			Sounds.play("Wardrobe", 0.6)
		end
	elseif now == "Lost" or now == "Escaped" then
		setFirstPerson(false)
		camera.CameraType = Enum.CameraType.Custom
	else
		if h then
			camera.CameraSubject = h
		end
		camera.CameraType = Enum.CameraType.Custom
		setFirstPerson(true)
		if lastState == "Hidden" then
			Sounds.play("Wardrobe", 0.6, 1.1)
		end
	end
end

local function update(dt: number)
	local camera = workspace.CurrentCamera
	if not camera or Movement.frozen then
		return
	end
	local now = state()
	if now ~= lastState then
		onStateChanged(now)
		lastState = now
	end

	local h, r = humanoid(), root()
	local clock = os.clock()
	local meter = Attr.run("Meter") / Config.MeterMax

	if now == "Hidden" then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		freeLook(dt, 0.5, 0.3)
		local inside = Attr.cframe(player, "HidingAt")
		if inside then
			-- Eye at the slats, breathing.
			camera.CFrame = inside * CFrame.new(0, 1.55 + math.sin(clock * 2.2) * 0.03, -0.25) * CFrame.Angles(0, lookX, 0) * CFrame.Angles(lookY, 0, 0)
		end
		if clock - lastBreath > 2.9 then
			lastBreath = clock
			Sounds.play("Breath", 0.28, 1.15)
		end
	elseif now == "Down" and r then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		freeLook(dt, 1.4, 0.5)
		local flat = CFrame.new(r.Position + Vector3.yAxis * 0.4)
		camera.CFrame = flat * CFrame.Angles(0, lookX, 0) * CFrame.Angles(0.75 + lookY, 0, 0.35)
	elseif now == "Lost" or now == "Escaped" then
		watching = pickSomebodyToWatch()
		local other = watching and watching.Character
		local subject = other and other:FindFirstChildOfClass("Humanoid") or h
		if subject and camera.CameraSubject ~= subject then
			camera.CameraSubject = subject
		end
	elseif h and r then
		updateSpeed(h, dt)
		local v = r.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		local walking = speed > 1
		bob += dt * (if walking then 3.4 + speed * 0.42 else 1.1)
		local amount = if walking then 0.045 + speed * 0.0042 else 0.02
		h.CameraOffset = h.CameraOffset:Lerp(Vector3.new(math.cos(bob) * amount * 0.8, math.abs(math.sin(bob)) * -amount * 1.4, 0), math.min(1, dt * 12))
		-- Lean into strafes a little.
		local strafe = if walking then camera.CFrame.RightVector:Dot(Vector3.new(v.X, 0, v.Z)) / 20 else 0
		roll += (-strafe * 0.022 + math.cos(bob) * amount * 0.05 - roll) * math.min(1, dt * 6)
		camera.CFrame *= CFrame.Angles(0, 0, roll + math.sin(clock * 0.6) * 0.02 * meter)
	end

	local shake = Atmosphere.getShake()
	if shake > 0 then
		local k = shake * (if Settings.reduceFlashing then 0.015 else 0.05)
		camera.CFrame *= CFrame.Angles((math.random() - 0.5) * k, (math.random() - 0.5) * k, (math.random() - 0.5) * k)
	end
	local goal = BASE_FOV + Atmosphere.fovOffset + (if Movement.isSprinting() then 7 else 0)
	fov += (goal - fov) * math.min(1, dt * 7)
	camera.FieldOfView = fov
end

function Movement.leaveHiding()
	if state() == "Hidden" then
		LeaveHiding:FireServer()
	end
end

-- Points the view along a direction; ordinary mouse look carries on from there.
function Movement.face(direction: Vector3)
	local camera = workspace.CurrentCamera
	if camera and direction.Magnitude > 0.01 then
		camera.CFrame = CFrame.lookAlong(camera.CFrame.Position, direction)
	end
end

function Movement.begin()
	Movement.enabled = true
	Movement.frozen = false
	lastState = "" -- re-applies the camera for whatever state we are in
end

function Movement.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed and input.UserInputType ~= Enum.UserInputType.Gamepad1 then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.Space or key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.ButtonX then
			Movement.leaveHiding()
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Thumbstick2 then
			local p = input.Position
			stick = if Vector2.new(p.X, p.Y).Magnitude > 0.15 then Vector2.new(p.X, p.Y) else Vector2.zero
		end
	end)
	player.CharacterAdded:Connect(function()
		lastState = ""
	end)
	RunService:BindToRenderStep("AshkewMovement", Enum.RenderPriority.Camera.Value + 1, update)
end

return Movement
