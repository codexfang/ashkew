--!strict
-- Swings doors to match the Open attribute the server sets on each gate.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Sounds = require(script.Parent.Sounds)

local Doors = {}

local OPEN_ANGLE = math.rad(-104)

type Door = { slab: Model, closed: CFrame, hinge: CFrame, angle: number, goal: number, slam: boolean }
local doors: { [Instance]: Door } = {}

local function add(gate: Instance)
	local slab = gate:WaitForChild("Slab", 10)
	local hinge = Attr.cframe(gate, "Hinge")
	if not slab or not slab:IsA("Model") or not hinge then
		return
	end
	local open = gate:GetAttribute("Open") == true
	local door: Door = { slab = slab, closed = slab:GetPivot(), hinge = hinge, angle = 0, goal = if open then OPEN_ANGLE else 0, slam = false }
	doors[gate] = door
	gate:GetAttributeChangedSignal("Open"):Connect(function()
		local nowOpen = gate:GetAttribute("Open") == true
		door.goal = if nowOpen then OPEN_ANGLE else 0
		door.slam = not nowOpen
		Sounds.playAt(if nowOpen then "DoorOpen" else "DoorSlam", hinge.Position + Vector3.yAxis * 4, 0.9, 0.95 + math.random() * 0.1)
	end)
end

function Doors.start()
	for _, gate in CollectionService:GetTagged("Gate") do
		task.spawn(add, gate)
	end
	CollectionService:GetInstanceAddedSignal("Gate"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Gate"):Connect(function(gate)
		doors[gate] = nil
	end)
	RunService.Heartbeat:Connect(function(dt)
		for _, door in doors do
			local gap = door.goal - door.angle
			if math.abs(gap) > 0.002 then
				-- Opens like an old door; shuts like somebody meant it.
				door.angle += if door.slam then math.clamp(gap, -14 * dt, 14 * dt) else gap * math.min(1, dt * 2.6)
				local swing = door.hinge * CFrame.Angles(0, door.angle, 0) * door.hinge:Inverse()
				door.slab:PivotTo(swing * door.closed)
			end
		end
	end)
end

return Doors
