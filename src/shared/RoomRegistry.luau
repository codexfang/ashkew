--!strict
-- Every playable room. To add one: create src/shared/Rooms/<Name>.luau returning a
-- RoomKit.RoomDef, then add it to `list` below. Rooms in `middle` are drawn at random.

local RoomKit = require(script.Parent.RoomKit)
local Rooms = script.Parent.Rooms

local list: { RoomKit.RoomDef } = {
	require(Rooms.Lobby),
	require(Rooms.Motel),
	require(Rooms.Hospital),
	require(Rooms.Laundry),
	require(Rooms.Diner),
	require(Rooms.Pool),
	require(Rooms.Boiler),
	require(Rooms.Room9),
}

local byId: { [string]: RoomKit.RoomDef } = {}
for _, room in list do
	byId[room.id] = room
end

return {
	list = list,
	byId = byId,
	first = { "Lobby", "Motel" },
	middle = { "Hospital", "Laundry", "Diner", "Pool", "Boiler" },
	last = "Room9",
}
