--!strict
-- Room 9: Room 6 again, except you are standing on its ceiling.

local RoomKit = require(script.Parent.Parent.RoomKit)
local Shell = require(script.Parent.Parent.Shell)
local Motel = require(script.Parent.Motel)

local rgb = Color3.fromRGB
local M = Enum.Material

-- Plaster underfoot, carpet overhead.
local STYLE: Shell.Style = {
	wall = { Color = rgb(116, 122, 92), Material = M.Plaster },
	trim = { Color = rgb(70, 46, 32), Material = M.Wood },
	floor = { Color = rgb(170, 162, 140), Material = M.Plaster },
	ceiling = { Color = rgb(104, 58, 46), Material = M.Carpet },
	grime = 1,
}

local function build(shell: Instance, objects: Instance)
	local size = Motel.size
	Shell.room(shell, size, -9, -9, STYLE)
	for _, z in { -1, 1 } do -- the panelling hangs from the top of the walls
		RoomKit.part({ Name = "Wainscot", Size = Vector3.new(size.X, 2.3, 0.14), Position = Vector3.new(0, size.Y - 1.15, z * (size.Z / 2 - 0.07)),
			Color = rgb(92, 62, 42), Material = M.Wood, CanCollide = false }, shell)
	end
	for _, x in { -1, 1 } do
		RoomKit.part({ Name = "Wainscot", Size = Vector3.new(0.14, 2.3, size.Z), Position = Vector3.new(x * (size.X / 2 - 0.07), size.Y - 1.15, 0),
			Color = rgb(92, 62, 42), Material = M.Wood, CanCollide = false }, shell)
	end

	-- Turn local space over, furnish it, then put it back.
	local upright = RoomKit.getOrigin()
	RoomKit.setOrigin(upright * CFrame.new(0, size.Y, 0) * CFrame.Angles(0, 0, math.pi))
	assert(Motel.furnish)(shell, objects)
	RoomKit.setOrigin(upright)
end

-- These read oddly, or can't be seen, once the room is overhead.
local SKIP = { ClockMoved = true, FadingDoor = true, BedSinking = true }

local anomalies: { RoomKit.Anomaly } = {}
for _, a in Motel.anomalies do
	if not SKIP[a.id] then
		table.insert(anomalies, { id = "Nine" .. a.id, objectId = a.objectId, description = a.description, apply = a.apply })
	end
end

local Room9: RoomKit.RoomDef = {
	id = "Room9",
	displayName = "ROOM 9",
	subtitle = "You have been here before",
	size = Motel.size,
	entryX = -9,
	exitX = -9,
	mood = { Ambient = rgb(24, 14, 14), FogColor = rgb(30, 10, 10), Density = 0.3, Tint = rgb(255, 214, 200) },
	build = build,
	anomalies = anomalies,
	note = { title = "Written on the ceiling", at = Vector3.new(3, 0.1, 3),
		text = "She only ever cleans the rooms people are still in.\n\nIf you can see her, tell them. If they can't see her, that doesn't mean she isn't there.\n\nIt means it's your turn." },
}

return Room9
