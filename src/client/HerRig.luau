--!strict
-- The Housekeeper's body: jointed by hand rather than with an Animator, so she can move
-- in ways that don't look like anybody else in Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HerRig = {}
HerRig.__index = HerRig

local SCALE = 0.87 -- just tall enough to have to duck under the door frames

type Segment = { { part: BasePart, offset: CFrame } }

export type Pose = {
	lean: number, -- body tilts forward
	reach: number, -- arms lift toward you
	tilt: number, -- head falls to one side
	stride: number, -- walk cycle, radians
	tremble: number,
	crouch: number,
}

export type Rig = typeof(setmetatable(
	{} :: { model: Model, segments: { [string]: Segment }, parts: { BasePart }, frames: { CFrame }, eyes: { BasePart }, visible: boolean },
	HerRig
))

function HerRig.new(name: string): Rig
	local source = ReplicatedStorage:WaitForChild("MonsterParts", 60)
	local model = Instance.new("Model")
	model.Name = name
	local segments: { [string]: Segment } = {}
	local parts, eyes = {}, {}

	local function segment(key: string, meshName: string)
		local list: Segment = {}
		local from = source and source:FindFirstChild(meshName)
		for _, original in if from then from:GetChildren() else {} do
			if original:IsA("BasePart") then
				local part = original:Clone()
				part.Size *= SCALE
				local cf = original.CFrame
				table.insert(list, { part = part, offset = CFrame.new(cf.Position * SCALE) * cf.Rotation })
				table.insert(parts, part)
				part.Parent = model
			end
		end
		segments[key] = list
	end
	segment("skirt", "HK_Skirt")
	segment("torso", "HK_Torso")
	segment("head", "HK_Head")
	segment("hair", "HK_Hair")
	for _, s in { "L", "R" } do
		segment("upper" .. s, "HK_UpperArm")
		segment("fore" .. s, "HK_Forearm")
		segment("hand" .. s, "HK_Hand")
	end

	-- Pinpricks deep in the sockets. They don't match either.
	local head = segments.head
	for i, at in { Vector3.new(0.215, 0.14, -0.47), Vector3.new(-0.2, 0.22, -0.5) } do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.one * (if i == 1 then 0.085 else 0.055)
		eye.Color = Color3.fromRGB(255, 246, 226)
		eye.Material = Enum.Material.Neon
		eye.CastShadow = false
		table.insert(head, { part = eye, offset = CFrame.new(at * SCALE) })
		table.insert(parts, eye)
		table.insert(eyes, eye)
		eye.Parent = model
	end
	-- Just enough light that you can always make her out if you are meant to see her.
	local glow = Instance.new("PointLight")
	glow.Range = 9
	glow.Brightness = 0.55
	glow.Color = Color3.fromRGB(190, 206, 230)
	glow.Parent = eyes[1]

	for _, part in parts do
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end
	return setmetatable({ model = model, segments = segments, parts = parts, frames = table.create(#parts) :: { CFrame }, eyes = eyes, visible = false }, HerRig)
end

function HerRig.setVisible(self: Rig, visible: boolean)
	if self.visible ~= visible then
		self.visible = visible
		self.model.Parent = if visible then workspace else nil
	end
end

-- Poses every joint from the ground up. `cf` stands on the floor, facing -Z.
function HerRig.pose(self: Rig, cf: CFrame, p: Pose, clock: number): CFrame
	local s = SCALE
	local shiver = p.tremble * 0.05
	local function jitter(seed: number): number
		return math.noise(clock * 17, seed) * shiver * 2
	end
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x * s, y * s, z * s)
	end

	local step = math.sin(p.stride)
	local sway = math.sin(p.stride * 0.5)
	local waist = cf * at(sway * 0.12, 4.6 - p.crouch * 1.4 + math.abs(step) * 0.12, 0) * CFrame.Angles(-p.lean * 0.35, sway * 0.08, sway * 0.035)
	local torso = waist * CFrame.Angles(-p.lean, -sway * 0.12, jitter(1)) * at(0, 1.35, 0)
	-- The neck snaps between angles instead of gliding.
	local snap = math.floor(clock * 2.3 + math.noise(clock * 0.7, 9) * 2)
	local twitch = math.noise(snap * 7.13, 4.2) * 0.5
	local neck = torso * at(0, 1.5, -0.1) * CFrame.Angles(p.lean * 1.15 + 0.05 + jitter(2), twitch * 0.6, p.tilt + twitch * 0.35 + jitter(3)) * at(0, 2.2, -0.3)

	local joints: { [string]: CFrame } = { skirt = waist, torso = torso, head = neck, hair = neck }
	for i, key in { "L", "R" } do
		local side = if i == 1 then -1 else 1
		local swing = step * 0.28 * side * (1 - p.reach)
		local shoulder = torso * at(side, 1, 0) * CFrame.Angles(p.reach * 1.35 + swing + p.lean * 0.7 + jitter(4 + i), 0, side * (0.12 - p.reach * 0.1))
		local elbow = shoulder * at(0, -2.3, 0) * CFrame.Angles(0.18 + p.reach * 0.35 + math.max(0, swing), 0, jitter(6 + i))
		local wrist = elbow * at(0, -2.4, 0) * CFrame.Angles(-p.reach * 0.9 + jitter(8 + i) * 2, side * 0.5, 0)
		joints["upper" .. key] = shoulder
		joints["fore" .. key] = elbow
		joints["hand" .. key] = wrist
	end

	local n = 0
	local parts, frames = self.parts, self.frames
	for name, list in self.segments do
		local joint = joints[name]
		for _, piece in list do
			n += 1
			parts[n] = piece.part
			frames[n] = joint * piece.offset
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	return neck
end

return HerRig
