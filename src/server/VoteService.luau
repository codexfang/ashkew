--!strict
-- Players vote for the room object they believe holds the real anomaly.
--
-- * Votes can be changed freely until they lock.
-- * The first vote of a stage starts a Config.VoteSeconds countdown.
-- * Votes lock early if every player has voted for the same object.
-- * When they lock, the most-voted object is the team's answer. A tie is a wrong answer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anomalies = require(ReplicatedStorage.Shared.Anomalies)
local Config = require(ReplicatedStorage.Shared.Config)
local Party = require(script.Parent.Party)
local RoundService = require(script.Parent.RoundService)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CastVote = Remotes:WaitForChild("CastVote") :: RemoteEvent
local VoteUpdate = Remotes:WaitForChild("VoteUpdate") :: RemoteEvent

local VoteService = {}

local votes: { [Player]: string } = {}
local open = false
local deadline: number? = nil
local stageToken = 0 -- cancels a countdown left over from an earlier stage

local function tally(): ({ [string]: { string } }, number)
	local names: { [string]: { string } } = {}
	local voted = 0
	for player, objectId in votes do
		names[objectId] = names[objectId] or {}
		table.insert(names[objectId], player.DisplayName)
		voted += 1
	end
	return names, voted
end

local function publish()
	local names, voted = tally()
	VoteUpdate:FireAllClients({
		open = open,
		votes = names,
		voted = voted,
		playerCount = #Party.active(),
		deadline = deadline,
	})
end

-- The strict leader, or nil when nobody voted or the top spot is tied.
local function leader(): string?
	local names = tally()
	local best: string?, bestCount, tied = nil, 0, false
	for objectId, list in names do
		if #list > bestCount then
			best, bestCount, tied = objectId, #list, false
		elseif #list == bestCount then
			tied = true
		end
	end
	return if tied then nil else best
end

local function lock()
	if not open then
		return
	end
	open = false
	deadline = nil
	publish()
	local stage = RoundService.getCurrentStage()
	if stage then
		local answer = leader()
		RoundService.resolveStage(answer ~= nil and answer == Anomalies.byId[stage.realId].objectId)
	end
end

local function everyoneAgrees(): boolean
	local active = Party.active()
	local first = active[1] and votes[active[1]]
	if not first then
		return false
	end
	for _, player in active do
		if votes[player] ~= first then
			return false
		end
	end
	return true
end

local function validObject(objectId: string): boolean
	local stage = RoundService.getCurrentStage()
	if not stage then
		return false
	end
	for _, anomaly in Anomalies.forRoom(stage.roomId) do
		if anomaly.objectId == objectId then
			return true
		end
	end
	return false
end

local function onVote(player: Player, objectId: unknown)
	if not open or typeof(objectId) ~= "string" or not table.find(Party.active(), player) then
		return
	end
	if not validObject(objectId) or votes[player] == objectId then
		return
	end
	votes[player] = objectId

	if not deadline then
		deadline = workspace:GetServerTimeNow() + Config.VoteSeconds
		local token = stageToken
		task.delay(Config.VoteSeconds, function()
			if stageToken == token then
				lock()
			end
		end)
	end
	publish()
	if everyoneAgrees() then
		-- A beat to change your mind before it's final.
		local token = stageToken
		task.delay(1.2, function()
			if stageToken == token and open and everyoneAgrees() then
				lock()
			end
		end)
	end
end

function VoteService.start()
	CastVote.OnServerEvent:Connect(onVote)

	RoundService.StageStarted.Event:Connect(function()
		stageToken += 1
		table.clear(votes)
		deadline = nil
		open = true
		publish()
	end)
	RoundService.StageEnded.Event:Connect(function()
		stageToken += 1
		open = false
		deadline = nil
		publish()
	end)
	Players.PlayerRemoving:Connect(function(player)
		if votes[player] then
			votes[player] = nil
			if open then
				publish()
			end
		end
	end)
end

return VoteService
