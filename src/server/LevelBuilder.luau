--!strict
-- Lays out one whole run: room, hall, room, hall ... and the long hallway at the end.
-- Everything marches away from the parking lot along -Z, so nothing can ever overlap.
--
--   workspace.Level
--   ├─ Room1_Lobby    (Shell, Objects, note)
--   ├─ Hall
--   ├─ Room2_Motel ...
--   └─ Finale

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RoomKit = require(ReplicatedStorage.Shared.RoomKit)
local RoomRegistry = require(ReplicatedStorage.Shared.RoomRegistry)
local Gate = require(script.Parent.Gate)
local HallBuilder = require(script.Parent.HallBuilder)

local LevelBuilder = {}

export type Room = {
	name: string, -- folder name under workspace.Level
	def: RoomKit.RoomDef,
	origin: CFrame,
	entry: Model,
	exit: Model,
	spawn: CFrame, -- just inside the way in
	note: BasePart?,
}
export type Level = {
	folder: Folder,
	rooms: { Room },
	halls: { HallBuilder.Hall }, -- halls[i] joins rooms[i] to rooms[i + 1]
	finale: HallBuilder.Finale,
}

local function pickRooms(rng: Random): { RoomKit.RoomDef }
	local middle = table.clone(RoomRegistry.middle)
	rng:Shuffle(middle)
	local ids = table.clone(RoomRegistry.first)
	for i = 1, math.min(Config.MiddleRooms, #middle) do
		table.insert(ids, middle[i])
	end
	table.insert(ids, RoomRegistry.last)
	local defs = {}
	for _, id in ids do
		table.insert(defs, RoomRegistry.byId[id])
	end
	return defs
end

local function buildNote(def: RoomKit.RoomDef, parent: Instance): BasePart?
	local note = def.note
	if not note then
		return nil
	end
	local paper = RoomKit.part({ Name = "Note", Size = Vector3.new(0.9, 0.03, 1.2), CFrame = CFrame.new(note.at) * CFrame.Angles(0, note.at.X, 0),
		Color = Color3.fromRGB(222, 210, 178), Material = Enum.Material.SmoothPlastic, CanCollide = false }, parent)
	RoomKit.sign(paper, { Text = note.title .. "\n~~~~~~\n~~~~~~~~\n~~~~~", Face = Enum.NormalId.Top, Color = Color3.fromRGB(70, 56, 44) })
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ReadPrompt"
	prompt.ActionText = "Read"
	prompt.ObjectText = note.title
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = paper
	return paper
end

local function buildRoom(index: number, def: RoomKit.RoomDef, origin: CFrame, parent: Instance): Room
	local folder = Instance.new("Folder")
	folder.Name = string.format("Room%d_%s", index, def.id)
	folder:SetAttribute("RoomId", def.id)
	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	shell.Parent = folder
	local objects = Instance.new("Folder")
	objects.Name = "Objects"
	objects.Parent = folder

	RoomKit.setOrigin(origin)
	def.build(shell, objects)
	local note = buildNote(def, folder)
	RoomKit.setOrigin(CFrame.identity)

	local half = def.size.Z / 2
	local entry = Gate.build(folder, origin * CFrame.new(def.entryX, 0, half + 1), def.displayName)
	local exit = Gate.build(folder, origin * CFrame.new(def.exitX, 0, -half), "HALL")
	folder.Parent = parent
	return {
		name = folder.Name,
		def = def,
		origin = origin,
		entry = entry,
		exit = exit,
		spawn = origin * CFrame.new(def.entryX, 3, half - 4),
		note = note,
	}
end

-- A path of right-angled points, `shift` studs sideways overall, always ending facing -Z.
local function hallPath(start: Vector3, shift: number, length: number, bends: boolean): { Vector3 }
	local function step(x: number, z: number): Vector3
		return start + Vector3.new(x, 0, -z)
	end
	if not bends then
		return { start, step(0, length) }
	end
	return { start, step(0, length * 0.42), step(shift, length * 0.42), step(shift, length) }
end

function LevelBuilder.build(rng: Random): Level
	local existing = workspace:FindFirstChild("Level")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Level"

	local defs = pickRooms(rng)
	local rooms: { Room } = {}
	local halls: { HallBuilder.Hall } = {}
	local doorway = Vector3.zero -- the outside face of the next way in

	for i, def in defs do
		local origin = CFrame.new(doorway + Vector3.new(-def.entryX, 0, -1 - def.size.Z / 2))
		local room = buildRoom(i, def, origin, folder)
		table.insert(rooms, room)
		local out = origin * Vector3.new(def.exitX, 0, -def.size.Z / 2 - 1)

		if i < #defs then
			local decay = (i - 1) / (#defs - 1)
			-- The first hall is short and straight; later ones get longer and always bend.
			local length = if i == 1 then 56 else rng:NextInteger(92, 112) + i * 4
			local shift = rng:NextInteger(38, 52) * (if rng:NextNumber() < 0.5 then -1 else 1)
			local hall = HallBuilder.hall(folder, hallPath(out, shift, length, i > 1), decay, rng)
			table.insert(halls, hall)
			doorway = hall.path[#hall.path]
		else
			doorway = out
		end
		task.wait()
	end

	local finale = HallBuilder.finale(folder, doorway, Config.ChaseSlices, rng)
	folder.Parent = workspace
	return { folder = folder, rooms = rooms, halls = halls, finale = finale }
end

-- True once a position is properly inside the room, clear of the doorway.
function LevelBuilder.contains(room: Room, position: Vector3): boolean
	local p = room.origin:PointToObjectSpace(position)
	local size = room.def.size
	return math.abs(p.X) < size.X / 2 + 1 and p.Z < size.Z / 2 - 1.5 and p.Z > -size.Z / 2 - 1 and p.Y > -6 and p.Y < size.Y + 4
end

return LevelBuilder
