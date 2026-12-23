--!strict
-- Working doors between rooms and halls. The server owns the Open attribute and whether
-- the door blocks you; clients watch the attribute and swing the slab smoothly themselves.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoomKit = require(ReplicatedStorage.Shared.RoomKit)

local Gate = {}

local LOCKED, UNLOCKED = Color3.fromRGB(220, 30, 24), Color3.fromRGB(70, 230, 110)

-- `cf` (world space) sits on the floor in the middle of the doorway, -Z the way you walk through.
function Gate.build(parent: Instance, cf: CFrame, label: string): Model
	RoomKit.setOrigin(cf)
	local gate = Instance.new("Model")
	gate.Name = "Gate"
	gate:SetAttribute("Open", false)

	local slab = Instance.new("Model")
	slab.Name = "Slab"
	RoomKit.mesh("DoorPanel", { Name = "Panel", CFrame = CFrame.new(0, 3.98, -0.5), Color = Color3.fromRGB(214, 176, 150), CanCollide = false }, slab)
	RoomKit.mesh("DoorKnob", { Name = "Knob", CFrame = CFrame.new(1.5, 3.7, -0.39), CanCollide = false }, slab)
	RoomKit.mesh("DoorKnob", { Name = "Knob", CFrame = CFrame.new(1.5, 3.7, -0.61) * CFrame.Angles(0, math.pi, 0), CanCollide = false }, slab)
	local plate = RoomKit.part({ Name = "Plate", Size = Vector3.new(1.9, 0.62, 0.07), CFrame = CFrame.new(0, 6.1, -0.33) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(190, 155, 84), Material = Enum.Material.Metal, CanCollide = false }, slab)
	RoomKit.sign(plate, { Text = label, Font = Enum.Font.Antique, Color = Color3.fromRGB(32, 22, 14) })
	slab.Parent = gate

	-- What actually stops you, so a half-swung door never traps anybody.
	RoomKit.part({ Name = "Blocker", Size = Vector3.new(4.2, 8.2, 0.6), CFrame = CFrame.new(0, 4.1, -0.5), Transparency = 1, CastShadow = false }, gate)

	for _, z in { 0.12, -1.12 } do
		local bulb = RoomKit.part({ Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.34, Position = Vector3.new(0, 8.75, z),
			Color = LOCKED, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, gate)
		RoomKit.pointLight(bulb, { Range = 8, Brightness = 0.9, Color = LOCKED })
	end

	gate:SetAttribute("Hinge", cf * CFrame.new(-1.95, 0, -0.5))
	CollectionService:AddTag(gate, "Gate")
	gate.Parent = parent
	RoomKit.setOrigin(CFrame.identity)
	return gate
end

function Gate.setOpen(gate: Model, open: boolean)
	gate:SetAttribute("Open", open)
	local blocker = gate:FindFirstChild("Blocker") :: BasePart?
	if blocker then
		blocker.CanCollide = not open
		blocker.CanQuery = not open
	end
	for _, d in gate:GetChildren() do
		if d.Name == "Bulb" and d:IsA("BasePart") then
			d.Color = if open then UNLOCKED else LOCKED
			local light = d:FindFirstChildOfClass("PointLight")
			if light then
				light.Color = d.Color
			end
		end
	end
end

return Gate
