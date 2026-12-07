--!strict
-- Lookup for every anomaly in every room. The anomalies themselves live in each room's
-- file under src/shared/Rooms/, next to the objects they change.
--
-- Decoys stay at DECOY_INTENSITY forever; the real anomaly starts there and creeps toward
-- 1 as the meter rises. "Mine is getting worse" is the tell players have to trust.

local RoomKit = require(script.Parent.RoomKit)
local RoomRegistry = require(script.Parent.RoomRegistry)

export type Anomaly = RoomKit.Anomaly
export type ViewEntry = RoomKit.ViewEntry

local DECOY_INTENSITY = 0.3

local byId: { [string]: Anomaly } = {}
for _, room in RoomRegistry.list do
	for _, anomaly in room.anomalies do
		assert(not byId[anomaly.id], "Duplicate anomaly id " .. anomaly.id)
		byId[anomaly.id] = anomaly
	end
end

local function forRoom(roomId: string): { Anomaly }
	local room = RoomRegistry.byId[roomId]
	return if room then room.anomalies else {}
end

return {
	byId = byId,
	forRoom = forRoom,
	DECOY_INTENSITY = DECOY_INTENSITY,
}
