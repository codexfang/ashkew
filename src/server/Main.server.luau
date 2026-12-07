-- Server entry point. Round logic gets wired in here as it is built.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoomRegistry = require(ReplicatedStorage.Shared.RoomRegistry)
local RoomBuilder = require(script.Parent.RoomBuilder)
local PerceptionService = require(script.Parent.PerceptionService)
local RoundService = require(script.Parent.RoundService)
local VoteService = require(script.Parent.VoteService)
local DebugService = require(script.Parent.DebugService)

RoomBuilder.build(RoomRegistry.byId.Motel)
PerceptionService.start()
VoteService.start()
DebugService.start()
RoundService.start()
print("[Ashkew] Server started, room built")
