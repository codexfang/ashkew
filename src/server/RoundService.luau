--!strict
-- One run from check-in to check-out:
--
--   Lobby -> Countdown -> [ Crossing -> Study -> Stage -> Reveal ] per room -> Chase -> Escaped | Folded
--
-- Run state is published as attributes on ReplicatedStorage so any client UI can read it:
--   Phase       one of the names above
--   TimeLeft    seconds left in the current phase (0 when it is untimed)
--   Meter       anomaly meter, 0..Config.MeterMax
--   Stage       current room number, and StageCount how many there are
--   RoomName    title of the current room, and RoomSub the line under it
--   StageRoom   folder name of the current room under workspace.Level
--   Seer        UserId of the player who can see the Housekeeper, or 0

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Anomalies = require(ReplicatedStorage.Shared.Anomalies)
local Config = require(ReplicatedStorage.Shared.Config)
local Gate = require(script.Parent.Gate)
local Housekeeper = require(script.Parent.Housekeeper)
local LevelBuilder = require(script.Parent.LevelBuilder)
local LotBuilder = require(script.Parent.LotBuilder)
local Party = require(script.Parent.Party)
local PerceptionService = require(script.Parent.PerceptionService)
local StageGenerator = require(script.Parent.StageGenerator)
local StatsService = require(script.Parent.StatsService)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StageResult = Remotes:WaitForChild("StageResult") :: RemoteEvent
local ReadNote = Remotes:WaitForChild("ReadNote") :: RemoteEvent
local RunSummary = Remotes:WaitForChild("RunSummary") :: RemoteEvent
local WorldEvent = Remotes:WaitForChild("WorldEvent") :: RemoteEvent

local RoundService = {}

-- Server-side signals so other services (voting) can follow the round without
-- RoundService needing to know about them.
RoundService.StageStarted = Instance.new("BindableEvent")
RoundService.StageEnded = Instance.new("BindableEvent")

type Outcome = "Escaped" | "Folded" | "Abandoned"

local rng = Random.new()
local meter = 0
local currentStage: StageGenerator.Stage? = nil
local stageResult: boolean? = nil -- set by resolveStage(); nil while undecided
local skipRequested = false -- Studio test shortcut: end the current wait early
local checkedIn = false
local lastSeer: Player? = nil
local wrongVotes, caughtCount, notesFound = 0, 0, 0

local function setState(name: string, value: any)
	ReplicatedStorage:SetAttribute(name, value)
end

local function setPhase(phase: string)
	setState("TimeLeft", 0)
	setState("Phase", phase)
end

local function setMeter(value: number)
	meter = math.clamp(value, 0, Config.MeterMax)
	setState("Meter", meter)
end

local function folded(): boolean
	return meter >= Config.MeterMax
end

-- Waits up to `seconds`, publishing TimeLeft. Ends early if `done` says so.
local function countdown(phase: string, seconds: number, done: (() -> boolean)?)
	setState("TimeLeft", seconds)
	setState("Phase", phase)
	skipRequested = false
	local finish = os.clock() + seconds
	while os.clock() < finish and not skipRequested and not (done and done()) do
		setState("TimeLeft", math.ceil(finish - os.clock()))
		task.wait(0.2)
	end
	skipRequested = false
	setState("TimeLeft", 0)
end

-- Stages -----------------------------------------------------------------------------------

local function difficulty(index: number, count: number): number
	return if count > 1 then (index - 1) / (count - 1) else 0
end

local function realIntensity(progress: number): number
	-- Creeps up over the stage, and a fuller meter makes it start worse.
	local t = math.clamp(progress * 0.85 + (meter / Config.MeterMax) * 0.15, 0, 1)
	return Anomalies.DECOY_INTENSITY + (1 - Anomalies.DECOY_INTENSITY) * t
end

local function pushStageViews(stage: StageGenerator.Stage, elapsed: number, seconds: number, restless: boolean)
	local active = Party.active()
	-- If the holder leaves, hand the real anomaly to somebody else or the stage can't be won.
	if not table.find(active, stage.holder) and #active > 0 then
		stage.holder = active[rng:NextInteger(1, #active)]
		stage.decoys[stage.holder] = nil
	end
	for i, player in active do
		local view = {}
		if player == stage.holder then
			table.insert(view, { id = stage.realId, intensity = realIntensity(elapsed / seconds) })
		end
		for k, id in stage.decoys[player] or {} do
			local intensity = Anomalies.DECOY_INTENSITY
			if restless then -- up and back down again: movement alone proves nothing
				intensity += 0.13 * math.sin(elapsed * 0.35 + i * 1.7 + k * 2.3)
			end
			table.insert(view, { id = id, intensity = intensity })
		end
		PerceptionService.setView(player, view)
	end
end

-- Runs one vote. Returns true if the team got it right.
local function runStage(room: LevelBuilder.Room, stage: StageGenerator.Stage, index: number): boolean
	local seconds = math.max(40, Config.StageSeconds - Config.StageSecondsLost * (index - 1))
	local restless = index >= Config.RestlessDecoysFrom
	PerceptionService.setRoom(room.name)
	currentStage = stage
	stageResult = nil
	skipRequested = false

	-- Everything changes in the dark.
	WorldEvent:FireAllClients("Blackout", Config.BlackoutSeconds)
	task.wait(Config.BlackoutSeconds * 0.5)
	pushStageViews(stage, 0, seconds, restless)
	task.wait(Config.BlackoutSeconds * 0.5)

	setState("TimeLeft", seconds)
	setPhase("Stage")
	RoundService.StageStarted:Fire()

	local elapsed = 0
	while stageResult == nil and elapsed < seconds and not folded() and #Party.active() > 0 do
		setState("TimeLeft", math.ceil(seconds - elapsed))
		pushStageViews(stage, elapsed, seconds, restless)
		task.wait(0.5)
		elapsed += 0.5
		setMeter(meter + Config.MeterPassivePerSecond * 0.5)
	end

	currentStage = nil
	-- Running out the clock counts as getting it wrong.
	local correct = stageResult == true
	setMeter(meter + (if correct then Config.MeterCorrect else Config.MeterWrongVote))
	if not correct then
		wrongVotes += 1
	end
	RoundService.StageEnded:Fire(correct)

	-- Reveal the truth to everyone: which object it was and who was seeing it.
	local real = Anomalies.byId[stage.realId]
	StageResult:FireAllClients({
		correct = correct,
		objectId = real.objectId,
		description = real.description,
		holderName = stage.holder.DisplayName,
		holderId = stage.holder.UserId,
	})
	setPhase("Reveal")
	task.wait(Config.RevealSeconds)
	PerceptionService.clearAll()
	return correct
end

-- Keeps rolling anomalies in one room until the team finds one. False if the run is over.
local function solveRoom(room: LevelBuilder.Room, index: number, count: number, used: { [string]: boolean }): boolean
	setState("Stage", index)
	setState("RoomName", room.def.displayName)
	setState("RoomSub", room.def.subtitle)
	setState("StageRoom", room.name)
	Party.setCheckpoint(room.spawn)
	countdown("Study", Config.StudySeconds)

	while not folded() do
		local stage = StageGenerator.generate(room.def.id, Party.active(), used, difficulty(index, count), rng)
		if not stage then
			return false -- everyone left
		end
		used[stage.realId] = true
		if runStage(room, stage, index) then
			return true
		end
		if not folded() then
			WorldEvent:FireAllClients("Visit") -- she looks in on you
			task.wait(3)
		end
	end
	return false
end

-- Halls ------------------------------------------------------------------------------------

local function pickSeer(): Player?
	local active = Party.active()
	if #active == 0 then
		return nil
	end
	if #active > 1 and lastSeer then
		local again = table.find(active, lastSeer)
		if again then
			table.remove(active, again)
		end
	end
	lastSeer = active[rng:NextInteger(1, #active)]
	return lastSeer
end

local function onCaught(_: Player)
	caughtCount += 1
	setMeter(meter + Config.MeterCaught)
end

-- Waits for the team to walk into `room`. The hall in between may have her in it.
local function cross(room: LevelBuilder.Room, hall: any, start: CFrame, index: number, count: number): boolean
	Party.setCheckpoint(start)
	setPhase("Crossing")
	setState("RoomName", room.def.displayName)
	skipRequested = false

	local haunted = hall ~= nil and index - 1 >= Config.HerFirstHall
	if haunted then
		local seer = pickSeer()
		setState("Seer", if seer then seer.UserId else 0)
		Housekeeper.begin({
			mode = "Hall",
			path = hall.path,
			length = hall.length,
			aggression = difficulty(index, count),
			seer = seer,
			onCaught = function(player)
				onCaught(player)
				Party.down(player)
			end,
		})
	end

	local began = os.clock()
	local firstIn: number? = nil
	while not folded() and #Party.inRun() > 0 do
		local active, inside = Party.active(), 0
		for _, player in active do
			local p = Party.position(player)
			if p and LevelBuilder.contains(room, p) then
				inside += 1
			end
		end
		if inside > 0 then
			firstIn = firstIn or os.clock()
			setState("TimeLeft", math.max(0, math.ceil(Config.GatherSeconds - (os.clock() - (firstIn :: number)))))
		end
		local everyone = inside > 0 and inside == #Party.inRun()
		local waited = firstIn ~= nil and os.clock() - firstIn > Config.GatherSeconds
		if everyone or waited or skipRequested then
			break
		end

		-- If the Seer is down or gone, somebody else starts seeing her.
		if haunted then
			local seer = Players:GetPlayerByUserId(Attr.run("Seer"))
			if not seer or Party.state(seer) == "Down" then
				local new = pickSeer()
				Housekeeper.setSeer(new)
				setState("Seer", if new then new.UserId else 0)
			end
		end

		-- Nobody left standing: she puts you all back where you started. On your own there is
		-- nobody to help you up, so she leaves you at the next door instead.
		if #active == 0 and inside == 0 then
			task.wait(2.5)
			setMeter(meter + Config.MeterAllCaught)
			WorldEvent:FireAllClients("Blackout", 2)
			task.wait(1)
			local fallen = Party.inRun()
			if #fallen == 1 then
				Party.bringTo(fallen, room.spawn, "Alive")
				break -- straight through, before they can wander back out to her
			end
			Party.bringTo(fallen, start, "Alive")
		end
		if os.clock() - began > Config.HallSeconds then
			setMeter(meter + Config.MeterDawdlePerSecond * 0.25)
		end
		task.wait(0.25)
	end

	Housekeeper.stop()
	setState("Seer", 0)
	if folded() or #Party.inRun() == 0 then
		return false
	end

	-- Bring in anybody left behind (or lying on the carpet), then shut the door.
	local late = {}
	for _, player in Party.inRun() do
		local p = Party.position(player)
		if Party.state(player) ~= "Alive" or not p or not LevelBuilder.contains(room, p) then
			table.insert(late, player)
		end
	end
	for _, player in Party.waiting() do -- people who joined during the run
		table.insert(late, player)
	end
	if #late > 0 then
		Party.bringTo(late, room.spawn, "Alive")
	end
	Gate.setOpen(room.entry, false)
	WorldEvent:FireAllClients("DoorSlam", room.entry:GetPivot().Position)
	setState("TimeLeft", 0)
	return true
end

-- The last hallway. Everybody can see her now.
local function chase(level: LevelBuilder.Level): boolean
	local finale = level.finale
	local lastRoom = level.rooms[#level.rooms]
	Party.setCheckpoint(lastRoom.spawn)
	setState("RoomName", "CHECK OUT")
	setPhase("Crossing")

	-- Wait for somebody to step into the hallway.
	local entrance = finale.path[1]
	skipRequested = false
	local waited = 0
	while waited < 40 and not skipRequested do
		local stepped = false
		for _, player in Party.active() do
			local p = Party.position(player)
			if p and p.Z < entrance.Z - 12 then
				stepped = true
			end
		end
		if stepped then
			break
		end
		waited += 0.2
		task.wait(0.2)
	end
	if #Party.inRun() == 0 then
		return false
	end
	-- Anyone still in the room is pulled to the start, so nobody is caught before it begins.
	local start = CFrame.new(entrance + Vector3.new(0, 3, -16))
	local behind = {}
	for _, player in Party.inRun() do
		local p = Party.position(player)
		if not p or p.Z > entrance.Z - 6 or Party.state(player) ~= "Alive" then
			table.insert(behind, player)
		end
	end
	Party.bringTo(behind, start, "Alive")
	Gate.setOpen(lastRoom.exit, false)

	setPhase("Chase")
	WorldEvent:FireAllClients("ChaseStart")
	Housekeeper.begin({
		mode = "Chase",
		path = finale.path,
		length = finale.length,
		aggression = 1,
		seer = nil,
		onCaught = function(player)
			onCaught(player)
			Party.lose(player)
		end,
	})
	local began = os.clock()
	while #Party.active() > 0 and os.clock() - began < 90 do
		for _, player in Party.active() do
			local p = Party.position(player)
			if p and p.Z < finale.exit.Position.Z + 5 then
				Party.escape(player)
			end
		end
		task.wait(0.1)
	end
	Housekeeper.stop()
	return #Party.withState("Escaped") > 0
end

-- Runs --------------------------------------------------------------------------------------

local function connectLevel(level: LevelBuilder.Level)
	for _, hall in level.halls do
		Party.connectSpots(hall.spots)
	end
	for _, room in level.rooms do
		local def, paper = room.def, room.note
		local prompt = paper and paper:FindFirstChildOfClass("ProximityPrompt")
		if prompt and def.note then
			local read = false
			prompt.Triggered:Connect(function(player)
				if not read then
					read = true
					notesFound += 1
					setState("Notes", notesFound)
				end
				ReadNote:FireClient(player, def.note.title, def.note.text)
			end)
		end
	end
end

local function runLevel(level: LevelBuilder.Level): Outcome
	setMeter(Config.MeterStart)
	wrongVotes, caughtCount, notesFound = 0, 0, 0
	setState("Notes", 0)
	setState("NoteCount", #level.rooms)
	setState("StageCount", #level.rooms)
	lastSeer = nil
	Party.enterRun(Party.waiting())

	local used: { [string]: boolean } = {}
	local count = #level.rooms
	for i, room in level.rooms do
		local hall = level.halls[i - 1]
		local start = if i == 1 then LotBuilder.doorstep else CFrame.new(hall.path[1] + Vector3.new(0, 3, -4))
		Gate.setOpen(room.entry, true)
		if i > 1 then
			Gate.setOpen(level.rooms[i - 1].exit, true)
		end
		if not cross(room, hall, start, i, count) or not solveRoom(room, i, count, used) then
			return if #Party.inRun() == 0 then "Abandoned" else "Folded"
		end
	end

	Gate.setOpen(level.rooms[count].exit, true)
	return if chase(level) then "Escaped" elseif #Party.withState("Lost") > 0 then "Folded" else "Abandoned"
end

-- Called by the vote system once the team commits to an answer.
function RoundService.resolveStage(correct: boolean)
	if currentStage and stageResult == nil then
		stageResult = correct
	end
end

function RoundService.getCurrentStage(): StageGenerator.Stage?
	return currentStage
end

function RoundService.checkIn()
	checkedIn = true
end

-- Test shortcuts (only reachable through DebugService, which only runs in Studio).
function RoundService.debugSkipCountdown()
	skipRequested = true
end

function RoundService.debugAddMeter(amount: number)
	setMeter(meter + amount)
end

local function session()
	setMeter(0)
	setState("Stage", 0)
	setState("Seer", 0)
	setState("RoomName", "")
	Party.setCheckpoint(LotBuilder.spawn)
	setPhase("Lobby")

	-- Build the next motel while people are still standing in the rain.
	local level = LevelBuilder.build(rng)
	connectLevel(level)

	checkedIn = false
	setState("Ready", true)
	local bell = LotBuilder.checkInPrompt()
	if bell then
		bell.Enabled = true
	end
	while not checkedIn or #Party.waiting() < Config.MinPlayers do
		task.wait(0.2)
	end
	setState("Ready", false)
	if bell then
		bell.Enabled = false
	end
	countdown("Countdown", Config.CountdownSeconds)
	if #Party.waiting() == 0 then
		return
	end

	local began = os.clock()
	local outcome = runLevel(level)
	Housekeeper.stop()
	PerceptionService.clearAll()
	if outcome ~= "Abandoned" then
		local seconds = math.floor(os.clock() - began)
		local results = {}
		for _, player in Players:GetPlayers() do
			local state = Party.state(player)
			if state ~= "Lot" then
				table.insert(results, { name = player.DisplayName, escaped = state == "Escaped" })
				StatsService.record(player, state == "Escaped", seconds)
			end
		end
		RunSummary:FireAllClients({
			escaped = outcome == "Escaped",
			seconds = seconds,
			wrongVotes = wrongVotes,
			caught = caughtCount,
			notes = notesFound,
			noteCount = #level.rooms,
			players = results,
		})
		countdown(outcome, Config.ResultSeconds)
	end
	Party.toLot(Players:GetPlayers())
end

function RoundService.start()
	task.spawn(function()
		while true do
			-- One bad run should never take the whole server down with it.
			local ok, problem = (xpcall :: any)(session, debug.traceback)
			if not ok then
				warn("[Ashkew] Run stopped early: " .. tostring(problem))
				Housekeeper.stop()
				Party.toLot(Players:GetPlayers())
				task.wait(2)
			end
		end
	end)
end

return RoundService
