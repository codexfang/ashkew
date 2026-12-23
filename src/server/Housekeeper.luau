--!strict
-- The Housekeeper. She walks the halls between rooms, and only one player (the Seer) is
-- ever told where she is. Nobody else's client receives her position, so it can't be
-- read out of the game by looking; the others only learn roughly how close she is.
--
-- She moves along the hall's path, so she can't get stuck: `s` is how far along it she
-- is, `side` how far off the middle.
--
--   * While the Seer looks straight at her she slows to a crawl.
--   * If she sees somebody she hunts them until they break line of sight.
--   * Hide while she can see you and she will open the wardrobe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Party = require(script.Parent.Party)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local HerView = Remotes:WaitForChild("HerView") :: UnreliableRemoteEvent
local HerEvent = Remotes:WaitForChild("HerEvent") :: RemoteEvent

local Housekeeper = {}

type Mode = "Hall" | "Chase"
export type Options = {
	mode: Mode,
	path: { Vector3 },
	length: number,
	aggression: number, -- 0..1, rises through a run
	seer: Player?,
	onCaught: (player: Player) -> (),
}

local STEP = 1 / 15

local options: Options? = nil
local connection: RBXScriptConnection? = nil

local s, side, direction = 0, 0, -1
local mood = "Wait" -- Wait | Patrol | Alert | Hunt | Search | Rest
local moodUntil = 0
local target: Player? = nil
local lastSeen, lastSeenAt = 0, 0
local dragFrom: Party.Spot? = nil
local held = false
local clock = 0
local accumulated = 0

-- Path maths -----------------------------------------------------------------------------

local function pointAt(path: { Vector3 }, distance: number): (Vector3, Vector3)
	local remaining = distance
	for i = 1, #path - 1 do
		local leg = path[i + 1] - path[i]
		local length = leg.Magnitude
		if remaining <= length or i == #path - 1 then
			return path[i] + leg.Unit * remaining, leg.Unit
		end
		remaining -= length
	end
	return path[1], -Vector3.zAxis
end
Housekeeper.pointAt = pointAt

-- Nearest place on the path: distance along it, sideways offset, and how far away it is.
local function project(path: { Vector3 }, position: Vector3): (number, number, number)
	local best, bestS, bestSide = math.huge, 0, 0
	local before = 0
	local flat = Vector3.new(position.X, 0, position.Z)
	for i = 1, #path - 1 do
		local a = Vector3.new(path[i].X, 0, path[i].Z)
		local leg = Vector3.new(path[i + 1].X, 0, path[i + 1].Z) - a
		local length = leg.Magnitude
		local dir = leg.Unit
		local along = math.clamp((flat - a):Dot(dir), 0, length)
		local offset = flat - (a + dir * along)
		if offset.Magnitude < best then
			best = offset.Magnitude
			bestS = before + along
			bestSide = offset:Dot(dir:Cross(Vector3.yAxis))
		end
		before += length
	end
	return bestS, bestSide, best
end
Housekeeper.project = project

local function herPosition(o: Options): (Vector3, Vector3)
	local p, dir = pointAt(o.path, math.clamp(s, 0, o.length))
	if s < 0 then
		p += dir * s -- the chase starts behind the first point
	end
	return p + dir:Cross(Vector3.yAxis) * side, dir
end

local function clearLine(from: Vector3, to: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local ignore = {}
	for _, player in Party.inRun() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, to - from, params) == nil
end

-- Behaviour ------------------------------------------------------------------------------

local function setMood(newMood: string, seconds: number?)
	if mood ~= newMood then
		mood = newMood
		local o = options
		if o and newMood == "Hunt" and target then
			HerEvent:FireClient(target, "Hunted")
		end
	end
	moodUntil = clock + (seconds or 0)
end

local function isHeld(o: Options, eyes: Vector3): boolean
	local seer = o.seer
	if not seer or not seer.Parent or Party.state(seer) ~= "Alive" then
		return false
	end
	local root = Party.root(seer)
	if not root then
		return false
	end
	local to = eyes - root.Position
	local flat = Vector3.new(to.X, 0, to.Z)
	if flat.Magnitude > 75 or flat.Magnitude < 0.1 then
		return false
	end
	local look = root.CFrame.LookVector
	return flat.Unit:Dot(Vector3.new(look.X, 0, look.Z).Unit) > 0.86 and clearLine(root.Position + Vector3.yAxis, eyes)
end

-- The closest player she can see right now, if any.
local function look(o: Options, eyes: Vector3): (Player?, number)
	local best: Player?, bestDistance = nil, Config.HerSight
	for _, player in Party.withState("Alive") do
		local p = Party.position(player)
		if p then
			local _, _, off = project(o.path, p)
			local distance = (p - eyes).Magnitude
			if off < 6.5 and distance < bestDistance and clearLine(eyes, p) then
				best, bestDistance = player, distance
			end
		end
	end
	return best, bestDistance
end

local function approach(value: number, goal: number, amount: number): number
	return if value < goal then math.min(goal, value + amount) else math.max(goal, value - amount)
end

local function catch(o: Options, player: Player)
	HerEvent:FireClient(player, "Caught")
	o.onCaught(player)
	target = nil
	dragFrom = nil
	-- She takes a moment, then turns up somewhere else in the hall.
	setMood("Rest", 5)
	local away = 0
	for _, other in Party.active() do
		local p = Party.position(other)
		if p then
			away = math.max(away, (project(o.path, p)))
		end
	end
	s = if away > o.length / 2 then o.length * 0.12 else o.length * 0.92
	direction = if away > o.length / 2 then 1 else -1
end

local function hallStep(o: Options, dt: number)
	if clock < moodUntil and (mood == "Wait" or mood == "Rest") then
		return
	end
	local position = herPosition(o)
	local eyes = position + Vector3.yAxis * 6
	held = isHeld(o, eyes)
	local pace = if held then Config.HerGazeSlow else 1
	local quick = 0.88 + 0.24 * o.aggression

	local seen = look(o, eyes)
	if seen then
		if mood ~= "Hunt" and mood ~= "Alert" then
			target = seen
			setMood("Alert", 1.1) -- the pause where she notices you
			HerEvent:FireAllClients("Noticed")
		end
		if mood == "Hunt" or target == nil then
			target = seen
		end
	end

	if mood == "Wait" or mood == "Rest" then
		setMood("Patrol")
	elseif mood == "Alert" then
		if clock >= moodUntil then
			setMood("Hunt")
			lastSeenAt = clock
		end
	elseif mood == "Hunt" then
		local prey = target
		local p = prey and Party.position(prey)
		if not prey or not p or Party.state(prey) == "Down" then
			setMood("Search", 2)
			return
		end
		local spot = Party.spotOf(prey)
		if spot and dragFrom == nil and clock - lastSeenAt < 0.9 then
			dragFrom = spot -- she watched you get in
		elseif dragFrom and spot ~= dragFrom then
			dragFrom = nil -- you slipped out before she got there
		end
		if Party.state(prey) == "Alive" and seen == prey then
			lastSeenAt = clock
			lastSeen = project(o.path, p)
		end
		local goal = if dragFrom then dragFrom.s elseif seen == prey then (project(o.path, p)) else lastSeen
		local _, goalSide = project(o.path, p)
		s = approach(s, goal, Config.HerHunt * quick * pace * dt)
		side = approach(side, if dragFrom or seen == prey then math.clamp(goalSide, -3.4, 3.4) else 0, 9 * pace * dt)

		local reach = (Vector3.new(p.X, 0, p.Z) - Vector3.new(position.X, 0, position.Z)).Magnitude
		if dragFrom and math.abs(s - dragFrom.s) < 1.5 then
			catch(o, prey)
		elseif Party.state(prey) == "Alive" and reach < Config.HerReach then
			catch(o, prey)
		elseif not dragFrom and clock - lastSeenAt > 2.2 and math.abs(s - lastSeen) < 1.5 then
			setMood("Search", 3.2)
		end
	elseif mood == "Search" then
		side = approach(side, math.sin(clock * 2) * 2.6, 5 * dt)
		if clock >= moodUntil then
			target, dragFrom = nil, nil
			direction = if math.random() < 0.5 then -1 else 1
			setMood("Patrol")
		end
	else -- Patrol
		s += direction * Config.HerWalk * quick * pace * dt
		side = approach(side, math.sin(clock * 0.7) * 1.2, 2 * dt)
		if s < o.length * 0.08 then
			direction = 1
		elseif s > o.length * 0.95 then
			direction = -1
		end
		-- Walking into her counts, seen or not.
		for _, player in Party.withState("Alive") do
			local p = Party.position(player)
			if p and (Vector3.new(p.X, 0, p.Z) - Vector3.new(position.X, 0, position.Z)).Magnitude < Config.HerReach then
				catch(o, player)
				break
			end
		end
	end
	s = math.clamp(s, 0, o.length)
end

local function chaseStep(o: Options, dt: number)
	if clock < Config.ChaseHeadStart then
		return
	end
	mood = "Hunt"
	local progress = math.clamp(s / o.length, 0, 1)
	local speeds = Config.ChaseSpeed
	s += (speeds[1] + (speeds[2] - speeds[1]) * progress) * dt
	for _, player in Party.withState("Alive") do
		local p = Party.position(player)
		if p then
			local ps, pside = project(o.path, p)
			if ps < s + Config.HerReach then
				side = approach(side, math.clamp(pside, -4.5, 4.5), 30 * dt)
				HerEvent:FireClient(player, "Caught")
				o.onCaught(player)
			end
		end
	end
	s = math.min(s, o.length)
end

local function broadcast(o: Options)
	local position, dir = herPosition(o)
	local facing = if o.mode == "Chase" then dir elseif mood == "Hunt" or mood == "Alert" or mood == "Search" then nil else dir * direction
	local prey = target
	if not facing then
		local p = prey and Party.position(prey)
		facing = if p and (p - position).Magnitude > 0.5 then Vector3.new(p.X - position.X, 0, p.Z - position.Z).Unit else dir * direction
	end
	if facing ~= facing then
		facing = dir -- a zero-length direction normalises to NaN
	end
	local cf = CFrame.lookAlong(position, facing :: Vector3)
	local present = mood ~= "Wait" and mood ~= "Rest"
	for _, player in game:GetService("Players"):GetPlayers() do
		local state = Party.state(player)
		if state == "Lot" then
			continue
		end
		local p = Party.position(player)
		local distance = if p and present then (p - position).Magnitude else 999
		-- The caught can see her too. They just can't do anything about it.
		if o.mode == "Chase" or player == o.seer or state == "Down" or state == "Lost" then
			HerView:FireClient(player, { cf = cf, mood = mood, held = held, d = distance, s = s, present = present })
		else
			HerView:FireClient(player, { d = distance, present = present })
		end
	end
end

function Housekeeper.setSeer(player: Player?)
	if options then
		options.seer = player
	end
end

function Housekeeper.begin(o: Options)
	Housekeeper.stop()
	options = o
	clock, accumulated = 0, 0
	target, dragFrom, held = nil, nil, false
	side, direction = 0, -1
	if o.mode == "Chase" then
		s = -14
		mood, moodUntil = "Wait", 0
	else
		s = o.length * 0.85
		mood, moodUntil = "Wait", 5 - 3 * o.aggression
	end
	connection = RunService.Heartbeat:Connect(function(dt)
		accumulated = math.min(accumulated + dt, STEP * 4)
		while accumulated >= STEP do
			accumulated -= STEP
			local current = options
			if not current then
				return
			end
			clock += STEP
			if current.mode == "Chase" then
				chaseStep(current, STEP)
			else
				hallStep(current, STEP)
			end
			if options then
				broadcast(current)
			end
		end
	end)
end

function Housekeeper.stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if options then
		options = nil
		HerEvent:FireAllClients("Gone")
	end
end

function Housekeeper.debug(): { mood: string, s: number, held: boolean }
	return { mood = mood, s = s, held = held }
end

return Housekeeper
