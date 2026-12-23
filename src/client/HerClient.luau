--!strict
-- Draws the Housekeeper for the players allowed to see her, and lets everybody else feel
-- her: torches stutter, hall lights sag, a heartbeat gets louder.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Atmosphere = require(script.Parent.Atmosphere)
local Flashlights = require(script.Parent.Flashlights)
local HerRig = require(script.Parent.HerRig)
local Movement = require(script.Parent.Movement)
local Settings = require(script.Parent.Settings)
local Sounds = require(script.Parent.Sounds)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local HerView = Remotes:WaitForChild("HerView") :: UnreliableRemoteEvent
local HerEvent = Remotes:WaitForChild("HerEvent") :: RemoteEvent
local WorldEvent = Remotes:WaitForChild("WorldEvent") :: RemoteEvent

local HerClient = {}

type View = { cf: CFrame?, mood: string?, held: boolean?, d: number, s: number?, present: boolean }

local player = Players.LocalPlayer
local rig: HerRig.Rig
local anchor: Part -- carries her sounds
local squeak: Sound?
local breathing: Sound?

local view: View? = nil
local viewAt = 0
local shownCF: CFrame? = nil
local stride = 0
local pose = { lean = 0.1, reach = 0, tilt = 0.3, stride = 0, tremble = 0, crouch = 0 }

-- When set, a scripted moment owns the rig instead of the server's view.
type Moment = (clock: number, dt: number) -> boolean -- returns false when finished
local moment: Moment? = nil
local busyUntil = 0

HerClient.closeness = 0 -- 0..1, read by the HUD's vignette
HerClient.folding = 0 -- how far along the last hallway she is

-- Hall lights sag as she passes (only for those who can see where she is).
local dimmed: { [PointLight]: number } = {}
local function dimHallLights(position: Vector3?)
	for _, bulb in CollectionService:GetTagged("HallLight") do
		if bulb:IsA("BasePart") then
			local light = bulb:FindFirstChildOfClass("PointLight")
			if light and light.Enabled then
				local base = dimmed[light] or light.Brightness
				dimmed[light] = base
				local k = 1
				if position then
					k = math.clamp(((bulb.Position - position).Magnitude - 5) / 22, 0.08, 1)
				end
				light.Brightness = base * k
			end
		end
	end
end

local lastBeat = 0
local function heartbeat(closeness: number, clock: number)
	if closeness < 0.08 then
		return
	end
	local gap = 1.05 - 0.6 * closeness
	if clock - lastBeat > gap then
		lastBeat = clock
		Sounds.play("Heart", 0.25 + 0.6 * closeness, 0.62)
		task.delay(0.2, function()
			Sounds.play("Heart", 0.18 + 0.42 * closeness, 0.55)
		end)
	end
end

local function setPose(dt: number, lean: number, reach: number, tilt: number, tremble: number, crouch: number)
	local k = math.min(1, dt * 6)
	pose.lean += (lean - pose.lean) * k
	pose.reach += (reach - pose.reach) * k
	pose.tilt += (tilt - pose.tilt) * k
	pose.tremble += (tremble - pose.tremble) * k
	pose.crouch += (crouch - pose.crouch) * k
	pose.stride = stride
end

local function follow(v: View, dt: number, clock: number)
	local goal = v.cf :: CFrame
	local from = shownCF or goal
	if (from.Position - goal.Position).Magnitude > 25 then
		from = goal -- she relocated
	end
	local now = from:Lerp(goal, math.min(1, dt * 9))
	local travelled = (now.Position - from.Position).Magnitude
	shownCF = now
	stride += travelled * (if v.held then 1.6 else 0.72)

	if v.held then
		setPose(dt, 0.05, 0.05, 0.75, 1.4, 0) -- straining against being seen
	elseif v.mood == "Hunt" then
		setPose(dt, 0.55, 1, 0.1, 0.5, 0.5)
	elseif v.mood == "Alert" then
		setPose(dt, -0.1, 0, 1.1, 0.9, 0)
	elseif v.mood == "Search" then
		setPose(dt, 0.4, 0.25, 0.6, 0.3, 0.6)
	else
		setPose(dt, 0.12, 0, 0.35, 0.15, 0.1)
	end
	-- Move on twos while she walks: smooth in the hall, wrong in the body.
	local stepped = math.floor(clock * 14) / 14
	rig:pose(now, pose, if v.held then clock else stepped)
	rig:setVisible(v.present)
	anchor.CFrame = now * CFrame.new(0, 5, 0)
end

local function update(dt: number)
	local clock = os.clock()
	local current = moment
	if current then
		if current(clock, dt) then
			return
		end
		moment = nil
		rig:setVisible(false)
	end

	local v = view
	if v and clock - viewAt > 1.5 then
		view, v = nil, nil -- the server stopped talking about her
	end
	local closeness = 0
	if v and v.present then
		closeness = math.clamp(1 - (v.d - 6) / 55, 0, 1)
	end
	HerClient.closeness += (closeness - HerClient.closeness) * math.min(1, dt * 4)
	Flashlights.interference = HerClient.closeness
	heartbeat(HerClient.closeness, clock)

	if v and v.cf then
		follow(v, dt, clock)
		dimHallLights(if v.present then v.cf.Position else nil)
		if squeak then
			squeak.Volume = if v.present and not v.held then 0.5 else 0
			squeak.PlaybackSpeed = if v.mood == "Hunt" then 1.6 else 0.85
		end
		if breathing then
			breathing.Volume = if v.present then 0.9 else 0
		end
		if ReplicatedStorage:GetAttribute("Phase") == "Chase" then
			HerClient.folding = v.s or 0
			Atmosphere.shake(HerClient.closeness * 0.35)
		end
	else
		rig:setVisible(false)
		shownCF = nil
		if next(dimmed) then
			dimHallLights(nil)
		end
		if squeak then
			squeak.Volume = 0
		end
		if breathing then
			breathing.Volume = 0
		end
		-- If you can't see her you still hear something, with no idea where from.
		if v and v.present and HerClient.closeness > 0.35 and math.random() < dt * 0.35 then
			Sounds.play("HerBreath", HerClient.closeness * 0.5, 0.9)
		end
	end
end

-- Scripted moments ---------------------------------------------------------------------------

local function floorBelow(position: Vector3): number
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if player.Character then { player.Character } else {}
	local hit = workspace:Raycast(position, Vector3.yAxis * -14, params)
	return if hit then hit.Position.Y else position.Y - 5
end

local function blocked(from: Vector3, to: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if player.Character then { player.Character } else {}
	return workspace:Raycast(from, to - from, params) ~= nil
end

-- She stands somewhere in view for a moment, then she doesn't.
function HerClient.appear(distance: number, angle: number, seconds: number): boolean
	local camera = workspace.CurrentCamera
	if moment or not camera or (view and (view :: View).cf) or os.clock() < busyUntil then
		return false
	end
	local eye = camera.CFrame.Position
	local flat = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	if flat.Magnitude < 0.05 then
		return false
	end
	local dir = CFrame.Angles(0, angle, 0):VectorToWorldSpace(flat.Unit)
	local spot = eye + dir * distance
	if blocked(eye, eye + dir * (distance + 1.5)) then
		return false
	end
	local ground = Vector3.new(spot.X, floorBelow(spot), spot.Z)
	local cf = CFrame.lookAt(ground, Vector3.new(eye.X, ground.Y, eye.Z))
	local finish = os.clock() + seconds
	busyUntil = finish + 6
	moment = function(clock)
		if clock > finish then
			return false
		end
		rig:pose(cf, { lean = 0.08, reach = 0, tilt = 0.9, stride = 0, tremble = 0.4, crouch = 0 }, clock)
		rig:setVisible(true)
		return true
	end
	return true
end

function HerClient.jumpscare()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local start = os.clock()
	local LENGTH = 1.15
	Movement.frozen = true
	Sounds.play("Scare", if Settings.softScares then 0.25 else 1, 0.82)
	Sounds.play("ScareLow", if Settings.softScares then 0.2 else 0.9, 0.7)
	Atmosphere.flash(Color3.fromRGB(255, 70, 60), 0.35)
	Atmosphere.shake(if Settings.softScares then 0.4 else 1.6)
	local held = camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	moment = function(clock)
		local t = (clock - start) / LENGTH
		if t >= 1 then
			Movement.begin()
			return false
		end
		-- Her face, from arm's length to nothing.
		local near = 3.1 - 1.7 * math.min(1, t * 1.6)
		local shake = (1 - t) * 0.07
		camera.CFrame = held * CFrame.Angles((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
		local facing = held * CFrame.new(0, 0, -near) * CFrame.Angles(0, math.pi, 0)
		local p = { lean = 0.3, reach = 1.1, tilt = 0.25 + math.sin(clock * 31) * 0.12, stride = 0, tremble = 3, crouch = 0 }
		-- Solve for a root position that puts the face where we want it.
		local head = rig:pose(CFrame.identity, p, clock)
		rig:pose(facing * head:Inverse(), p, clock)
		rig:setVisible(true)
		return true
	end
end

-- Wiring --------------------------------------------------------------------------------------

function HerClient.start()
	rig = HerRig.new("Housekeeper")
	anchor = Instance.new("Part")
	anchor.Name = "HerSound"
	anchor.Size = Vector3.one
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Parent = workspace
	squeak = Sounds.attach("Cart", anchor, 75)
	breathing = Sounds.attach("HerBreath", anchor, 40)

	HerView.OnClientEvent:Connect(function(data: View)
		view = data
		viewAt = os.clock()
	end)

	HerEvent.OnClientEvent:Connect(function(what: string)
		if what == "Caught" then
			HerClient.jumpscare()
		elseif what == "Noticed" then
			Sounds.play("Noticed", 0.6, 0.8)
			Atmosphere.flicker()
		elseif what == "Hunted" then
			Sounds.play("Hunted", 0.8)
			Atmosphere.shake(0.5)
		elseif what == "Gone" then
			view = nil
			HerClient.folding = 0
		end
	end)

	WorldEvent.OnClientEvent:Connect(function(what: string, value: any)
		if what == "Face" then
			-- We were just moved somewhere: look the way we are going.
			if not Movement.frozen then
				Movement.face(value)
			end
		elseif what == "Blackout" then
			Atmosphere.blackout(value)
		elseif what == "ChaseStart" then
			Atmosphere.shake(1.2)
			Sounds.play("Fold", 0.8, 1.1)
			Sounds.play("Scare", if Settings.softScares then 0.15 else 0.6, 0.6)
		elseif what == "Visit" then
			-- After a wrong answer the lights go, and she is standing in the room with you.
			Atmosphere.blackout(0.9)
			task.delay(0.9, function()
				for _, angle in { 0, 0.5, -0.5, 1, -1 } do
					if HerClient.appear(13, angle, 1.3) or HerClient.appear(8, angle, 1.3) then
						Sounds.play("Sting", 0.7)
						break
					end
				end
				task.wait(1.1)
				Atmosphere.blackout(0.7)
			end)
		end
	end)

	RunService:BindToRenderStep("AshkewHer", Enum.RenderPriority.Camera.Value + 3, update)
end

return HerClient
