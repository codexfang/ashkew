--!strict
-- Server entry point.
local Players = game:GetService("Players")

local CalloutService = require(script.Parent.CalloutService)
local DebugService = require(script.Parent.DebugService)
local LotBuilder = require(script.Parent.LotBuilder)
local MeshLibrary = require(script.Parent.MeshLibrary)
local Party = require(script.Parent.Party)
local PerceptionService = require(script.Parent.PerceptionService)
local RoundService = require(script.Parent.RoundService)
local StatsService = require(script.Parent.StatsService)
local VoteService = require(script.Parent.VoteService)

PerceptionService.start()
VoteService.start()
CalloutService.start()
StatsService.start()
DebugService.start()

-- CharacterAutoLoads is off in the place file so nobody spawns before there is ground.
MeshLibrary.load()
LotBuilder.build()
Party.setLotSpawn(LotBuilder.spawn)
Party.start()
Players.CharacterAutoLoads = true
for _, player in Players:GetPlayers() do
	if not player.Character then
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
end

local bell = LotBuilder.checkInPrompt()
if bell then
	bell.Triggered:Connect(RoundService.checkIn)
end
RoundService.start()
print("[Ashkew] Server started")
