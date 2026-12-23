--!strict
-- Every playable room. To add one: create src/shared/Rooms/<Name>.luau returning a
-- RoomKit.RoomDef, then add it to `list` below.

local RoomKit = require(script.Parent.RoomKit)
local Rooms = script.Parent.Rooms

local list: { RoomKit.RoomDef } = {
	require(Rooms.Motel),
	require(Rooms.Hospital),
}

local byId: { [string]: RoomKit.RoomDef } = {}
for _, room in list do
	byId[room.id] = room
end

return {
	list = list,
	byId = byId,
}
