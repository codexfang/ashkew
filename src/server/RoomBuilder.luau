--!strict
-- Builds a room from its RoomDef (see src/shared/Rooms/) into workspace.Room:
--   Room
--   ├─ Shell    walls, floor, lights (never perceivable)
--   ├─ Objects  perceivable models the anomalies target
--   └─ RoomSpawn
-- The room's id is stored as the "RoomId" attribute on ReplicatedStorage.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoomKit = require(ReplicatedStorage.Shared.RoomKit)

local RoomBuilder = {}

local function applyMood(mood: RoomKit.Mood)
	Lighting.ClockTime = mood.ClockTime
	Lighting.Brightness = mood.Brightness
	Lighting.Ambient = mood.Ambient
	Lighting.OutdoorAmbient = mood.OutdoorAmbient
	Lighting.FogColor = mood.FogColor
	Lighting.FogEnd = mood.FogEnd
	Lighting.GlobalShadows = true
end

function RoomBuilder.build(def: RoomKit.RoomDef): Folder
	local existing = workspace:FindFirstChild("Room")
	if existing then
		existing:Destroy()
	end

	-- The Baseplate template ships with its own SpawnLocation outside our room; remove it.
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	local room = Instance.new("Folder")
	room.Name = "Room"

	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	shell.Parent = room

	local objects = Instance.new("Folder")
	objects.Name = "Objects"
	objects.Parent = room

	def.build(shell, objects)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "RoomSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(4, 0.1, 4)
	spawn.Position = def.spawnPosition
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = room

	room.Parent = workspace
	applyMood(def.mood)
	ReplicatedStorage:SetAttribute("RoomId", def.id)
	return room
end

return RoomBuilder
