-- usage: lune run play <seed> <players> <skill 0..1> <mesh|plain> [events]
local E = require("./engine")
local R = require("@lune/roblox")
local process = require("@lune/process")
local seed, count, skill, mode, extra = tonumber(process.args[1]), tonumber(process.args[2]), tonumber(process.args[3]), process.args[4], process.args[5]
E.seed, E.meshMode = seed, mode
math.randomseed(seed)
local V3, CF = R.Vector3, R.CFrame
local RS = E.services.ReplicatedStorage
local Party = E.require(E.server.Party)
local Hall = E.require(E.server.HallBuilder)
local Level = E.require(E.server.LevelBuilder)
local Round = E.require(E.server.RoundService)
local Her = E.require(E.server.Housekeeper)
local Anomalies = E.require(RS.Shared.Anomalies)
local level
local build = Level.build
Level.build = function(...) level = build(...); return level end

-- What each client was told, for the privacy check.
local leaks, views = 0, {}
E.onFire = function(name, player, ...)
	if name == "HerView" then
		local data = ...
		local seer = RS:GetAttribute("Seer")
		local st = Party.state(player)
		if data.cf and RS:GetAttribute("Phase") == "Crossing" and player.UserId ~= seer and st ~= "Down" and st ~= "Lost" then leaks += 1 end
	elseif name == "PerceptionAssigned" then
		local _, view = ...; views[player] = view
	end
end

local players = {}
E.localPlayer = E.join("Ava", 101); E.services.Players._p.LocalPlayer = E.localPlayer; table.insert(players, E.localPlayer)
E.localPlayer._p.CameraMode = "x"
if extra ~= "server" then E.run(E.client.Main) end
for i = 2, count do table.insert(players, E.join(({ "", "Ben", "Cal", "Dee" })[i], 100 + i)) end
E.run(E.server.Main)
E.step(9)
E.input.InputBegan:Fire({ KeyCode = E.Enum.KeyCode.Return, UserInputType = E.Enum.UserInputType.Keyboard }, false)
E.step(3)
assert(RS:GetAttribute("Phase") == "Lobby", "not in lobby: " .. tostring(RS:GetAttribute("Phase")))

local log, lastPhase, phaseAt = {}, "", 0
local brain, moods, stats = {}, {}, { caught = 0, hid = 0, helped = 0, votes = 0, dragged = 0 }
local function root(p) return p._p.Character and p._p.Character:FindFirstChild("HumanoidRootPart") end
local function walk(p, goal, speed, dt)
	local r = root(p); if not r then return true end
	local at = r.CFrame.Position
	local d = V3.new(goal.X - at.X, 0, goal.Z - at.Z)
	if d.Magnitude < speed * dt then return true end
	local pos = at + d.Unit * speed * dt
	r._p.CFrame = CF.lookAlong(V3.new(pos.X, 3, pos.Z), d.Unit)
	r._p.AssemblyLinearVelocity = d.Unit * speed
	return false
end
local function think(p, i, dt)
	local phase, state = RS:GetAttribute("Phase"), Party.state(p)
	local b = brain[p] or { delay = 0 }; brain[p] = b
	if b.phase ~= phase .. tostring(RS:GetAttribute("Stage")) then b.phase = phase .. tostring(RS:GetAttribute("Stage")); b.leg = 1; b.delay = E.now + 0.5 + i * 0.6; b.voteAt = E.now + 12 + math.random() * 25; b.voted = false; b.stage = nil end
	if phase == "Crossing" and level then
		local n = RS:GetAttribute("Stage") -- the room we are leaving
		local room, hall = level.rooms[n + 1], level.halls[n]
		if state == "Hidden" then
			if E.now > b.hideUntil then Party.unhide(p) end
			return
		elseif state ~= "Alive" or E.now < b.delay then return end
		if not room then walk(p, level.finale.path[1] + V3.new(0, 0, -14), 11, dt); return end
		-- help someone up
		for _, q in players do
			if q ~= p and Party.state(q) == "Down" and root(q) and (root(q).CFrame.Position - root(p).CFrame.Position).Magnitude < 9 then
				b.help = (b.help or 0) + dt
				if b.help > 2.2 then b.help = 0; stats.helped += 1; root(q).HelpPrompt.Triggered:Fire(p) end
				return
			end
		end
		local her = Her.debug()
		moods[her.mood] = (moods[her.mood] or 0) + dt
		if her.held then moods.held = (moods.held or 0) + dt end
		if hall and her.mood == "Hunt" and math.random() < skill * dt * 2 then
			local r = root(p).CFrame.Position
			for _, spot in hall.spots do
				if (spot.exit.Position - r).Magnitude < 14 then
					Party.hide(p, spot)
					if Party.state(p) == "Hidden" then stats.hid += 1; b.hideUntil = E.now + 5 + math.random() * 4; return end
				end
			end
		end
		local speed = if her.mood == "Hunt" then 19 else 11
		local goal
		if hall and b.leg <= #hall.path then goal = hall.path[b.leg] else goal = (room.spawn * CF.new((i - 2) * 2, 0, -5)).Position end
		if walk(p, goal, speed, dt) and hall and b.leg <= #hall.path then b.leg += 1 end
	elseif phase == "Stage" and state == "Alive" then
		local stage = Round.getCurrentStage()
		if stage and b.stage ~= stage then b.stage = stage; b.voted = false; b.voteAt = E.now + 10 + math.random() * 25 end
		if stage and not b.voted and E.now > b.voteAt then
			b.voted = true; stats.votes += 1
			local pool = Anomalies.forRoom(stage.roomId)
			local id = if math.random() < skill then Anomalies.byId[stage.realId].objectId else pool[math.random(1, #pool)].objectId
			RS.Remotes.CastVote.OnServerEvent:Fire(p, id)
		end
		if i == 1 and math.random() < dt * 0.3 then RS.Remotes.Callout.OnServerEvent:Fire(p, math.random(1, 5), "Clock") end
	elseif phase == "Chase" and state == "Alive" then
		walk(p, root(p).CFrame.Position + V3.new(0, 0, -30), 15.5 + 4.5 * skill, dt)
	end
end

local outcome
local began = E.now
if extra == "exploit" then -- junk from a hostile client must never break the server
	for _, r in RS.Remotes:GetChildren() do for _, junk in { 1, "x", {}, true, 0/0, E.workspace } do pcall(function() r.OnServerEvent:Fire(players[1], junk, junk) end) end end
end
E.workspace.Lot:FindFirstChild("CheckInPrompt", true).Triggered:Fire(players[1])
local left, late, closest = false, false, 999
while E.now - began < 2400 do
	E.step(1/30, function(dt)
		for i, p in players do if p.Parent then think(p, i, dt) end end
	end)
	local phase = RS:GetAttribute("Phase")
	if phase ~= lastPhase then
		table.insert(log, string.format("%s@%d", phase, E.now - began)); lastPhase = phase
	end
	if extra == "leave" and not left and phase == "Stage" and RS:GetAttribute("Stage") == 3 then
		left = true; local h = Round.getCurrentStage().holder; if h ~= E.localPlayer or count > 1 then print("holder leaves:", h.Name); if h == E.localPlayer then h = players[2] end; E.leave(h) end
	end
	if extra == "late" and not late and RS:GetAttribute("Stage") == 2 and phase == "Stage" then late = true; table.insert(players, E.join("Eve", 199)) end
	if extra == "reset" and phase == "Stage" and RS:GetAttribute("Stage") == 2 and not left then left = true; E.character(players[1]); E.step(1); print("after reset", Party.state(players[1]), root(players[1]).CFrame.Position) end
	if extra == "allleave" and phase == "Crossing" and RS:GetAttribute("Stage") == 2 and not left then left = true; for _, p in players do E.leave(p) end end
	if phase == "Escaped" or phase == "Folded" then outcome = phase; break end
	if extra == "allleave" and left and phase == "Lobby" then outcome = "Abandoned"; break end
end
local seconds = math.floor(E.now - began)
E.step(20)
local rooms = {}
for _, r in level.rooms do table.insert(rooms, r.def.id) end
local bad = 0; for _ in E.errors do bad += 1 end
print(string.format("RESULT seed=%d n=%d skill=%.1f %s -> %s in %d:%02d stage %s notes meter=%.0f errors=%d leaks=%d warnings=%d hid=%d helped=%d back=%s", seed, count, skill, mode, tostring(outcome), seconds // 60, seconds % 60, tostring(RS:GetAttribute("Stage")), RS:GetAttribute("Meter"), bad, leaks, E.warnings or 0, stats.hid, stats.helped, RS:GetAttribute("Phase")))
if extra == "v" then print(table.concat(log, " ")); local m = {}; for k, v in moods do table.insert(m, string.format("%s=%.0fs", k, v)) end; print(table.concat(m, " ")) end
if extra == "late" then print("late joiner is", Party.state(players[#players])) end
