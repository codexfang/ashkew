--!strict
-- The front desk: the first room of every run, where the team learns the rules.

local RoomKit = require(script.Parent.Parent.RoomKit)
local Kit = require(script.Parent.Parent.AnomalyKit)
local Props = require(script.Parent.Parent.Props)
local Shell = require(script.Parent.Parent.Shell)

local part, mesh, object = RoomKit.part, RoomKit.mesh, RoomKit.object
local rgb = Color3.fromRGB
local M = Enum.Material
local V3 = Vector3.new

local SIZE = V3(36, 11.5, 28)
local W, H, D = SIZE.X / 2, SIZE.Y, SIZE.Z / 2

local STYLE: Shell.Style = {
	wall = { Color = rgb(138, 92, 66), Material = M.Plaster },
	wainscot = { Color = rgb(84, 54, 36), Material = M.Wood },
	trim = { Color = rgb(58, 38, 26), Material = M.Wood },
	floor = { Color = rgb(120, 104, 86), Material = M.CeramicTiles },
	ceiling = { Color = rgb(176, 164, 138), Material = M.Plaster },
	grime = 0.5,
}

local function build(shell: Instance, objects: Instance)
	Shell.room(shell, SIZE, 0, 12, STYLE)
	Props.dome(shell, -7, H, -4, { Brightness = 0.7, Range = 24 })
	Props.dome(shell, 8, H, 4, { Brightness = 0.6, Range = 24, Shadows = false })
	Props.rug(shell, CFrame.new(0, 0, 6), Vector2.new(8, 13), rgb(104, 34, 30), rgb(150, 116, 68))
	mesh("FrontDesk", { CFrame = Props.south(-7.5, 0, -5.5) }, shell)
	mesh("CeilingFan", { CFrame = CFrame.new(1, H - 1.5, 1), CanCollide = false }, shell)
	mesh("Radiator", { CFrame = Props.west(W - 0.5, 0, -4) }, shell)
	part({ Name = "Shelf", Size = V3(10, 0.2, 1), Position = V3(-7.5, 3.2, -D + 0.5), Color = rgb(70, 46, 32), Material = M.Wood }, shell)

	object("Bell", objects, function(m)
		mesh("DeskBell", { Name = "Bell", CFrame = CFrame.new(-4.4, 3.53, -5.3), CanCollide = false }, m)
	end, "Desk Bell")

	object("KeyRack", objects, function(m)
		mesh("KeyRack", { Name = "Rack", CFrame = Props.south(-7.5, 6.2, -D + 0.35), CanCollide = false }, m)
	end, "Key Rack")

	object("Telephone", objects, function(m)
		mesh("Telephone", { Name = "Phone", CFrame = Props.south(-10.4, 3.53, -5.2) * CFrame.Angles(0, -0.3, 0), CanCollide = false }, m)
	end)

	object("Sign", objects, function(m)
		local board = part({ Name = "Board", Size = V3(6.4, 1.7, 0.16), CFrame = Props.south(-7.5, 9.6, -D + 0.12), Color = rgb(28, 22, 20), Material = M.Wood, CanCollide = false }, m)
		RoomKit.sign(board, { Text = "WELCOME", Font = Enum.Font.Antique, Color = rgb(236, 196, 116), LightInfluence = 0.3 })
	end, "Welcome Sign")

	object("Armchair", objects, function(m)
		mesh("Armchair", { Name = "Seat", CFrame = CFrame.new(13.6, 0, 9.4) * CFrame.Angles(0, math.rad(48), 0) }, m)
	end)

	object("Plant", objects, function(m)
		mesh("DeadPlant", { Name = "Plant", CFrame = CFrame.new(15.6, 0, 2.6) }, m)
	end)

	object("Clock", objects, function(m)
		Props.clock(m, Props.west(W - 0.2, 8, 5.4), 11.9)
	end)

	object("Painting", objects, function(m)
		Props.painting(m, Props.east(-W + 0.2, 6.6, 4))
	end)

	object("Suitcase", objects, function(m)
		mesh("Suitcase", { Name = "Case", CFrame = CFrame.new(-13.4, 0, 10.2) * CFrame.Angles(0, math.rad(70), 0) }, m)
	end)

	object("Doll", objects, function(m)
		mesh("PorcelainDoll", { Name = "Doll", CFrame = Props.south(-13.8, 0, -1.4) * CFrame.new(0, 0.05, 0), CanCollide = false }, m)
		part({ Name = "Stool", Size = V3(1.6, 0.1, 1.6), Position = V3(-13.8, 0.02, -1.4), Color = rgb(70, 46, 32), Material = M.Wood, CanCollide = false }, m)
	end)
end

local anomalies: { RoomKit.Anomaly } = {
	{ id = "LobbyBellGrows", objectId = "Bell", description = "The desk bell is growing", apply = Kit.scale({ 1.5, 5 }, V3(-4.4, 3.53, -5.3)) },
	{ id = "LobbyBellFloats", objectId = "Bell", description = "The desk bell is floating", apply = Kit.move(V3(0, 0.35, 0), V3(0, 4, 0)) },
	{ id = "LobbyKeysTilt", objectId = "KeyRack", description = "The key rack is hanging crooked", apply = Kit.turn(V3(0, 0, 1), { 12, 40 }) },
	{ id = "LobbyKeysBurnt", objectId = "KeyRack", description = "The key rack is burnt black", apply = Kit.tint(rgb(12, 10, 10), { 0.4, 1 }) },
	{ id = "LobbyPhoneCreeps", objectId = "Telephone", description = "The telephone is sliding along the desk", apply = Kit.move(V3(0.9, 0, 0), V3(5, 0, 0)) },
	{ id = "LobbyPhoneBlack", objectId = "Telephone", description = "The telephone has turned black", apply = Kit.tint(rgb(14, 12, 14), { 0.4, 1 }) },
	{ id = "LobbySignLeave", objectId = "Sign", description = "The welcome sign says something else",
		apply = Kit.text({ "WELCOME", "WE COME", "WE CAME", "WE CAME IN" }, rgb(255, 30, 24)) },
	{ id = "LobbyChairTurned", objectId = "Armchair", description = "The armchair is turning to the wall", apply = Kit.turn(V3(0, 1, 0), { 30, 180 }) },
	{ id = "LobbyChairCloser", objectId = "Armchair", description = "The armchair is coming closer", apply = Kit.move(V3(-1, 0, -0.6), V3(-8, 0, -4)) },
	{ id = "LobbyPlantAlive", objectId = "Plant", description = "The dead plant is alive again", apply = Kit.all(Kit.tint(rgb(60, 190, 70), { 0.35, 1 }), Kit.scale({ 1.05, 1.5 }, V3(15.6, 0, 2.6))) },
	{ id = "LobbyClockTime", objectId = "Clock", description = "The clock is running backwards",
		apply = Kit.all(Kit.turn(V3(1, 0, 0), { -30, -260 }, V3(17.8, 8, 5.4), { "HourHand" }), Kit.turn(V3(1, 0, 0), { -90, -1100 }, V3(17.8, 8, 5.4), { "MinuteHand" })) },
	{ id = "LobbyClockGrows", objectId = "Clock", description = "The clock is getting bigger", apply = Kit.scale({ 1.2, 2.6 }) },
	{ id = "LobbyPaintingFigure", objectId = "Painting", description = "Someone is standing in the painting",
		apply = Kit.all(Kit.reveal({ 0.75, 1 }, { "Figure", "FigureHead" }), Kit.scale({ 0.9, 3.2 }, V3(-17.9, 5.55, 4.35), { "Figure", "FigureHead" })) },
	{ id = "LobbyPaintingTilt", objectId = "Painting", description = "The painting is crooked", apply = Kit.turn(V3(1, 0, 0), { 7, 45 }) },
	{ id = "LobbySuitcaseGone", objectId = "Suitcase", description = "The suitcase is disappearing", apply = Kit.fade({ 0.3, 1 }) },
	{ id = "LobbyDollTurns", objectId = "Doll", description = "The doll is turning its back on you", apply = Kit.turn(V3(0, 1, 0), { 30, 180 }, nil, { "Doll" }) },
	{ id = "LobbyDollGrows", objectId = "Doll", description = "The doll is growing", apply = Kit.scale({ 1.2, 2.9 }, V3(-13.8, 0, -1.4), { "Doll" }) },
}

local Lobby: RoomKit.RoomDef = {
	id = "Lobby",
	displayName = "FRONT DESK",
	subtitle = "Please ring for service",
	size = SIZE,
	entryX = 0,
	exitX = 12,
	mood = { Ambient = rgb(24, 21, 18), FogColor = rgb(28, 22, 16), Density = 0.2, Tint = rgb(255, 238, 214) },
	build = build,
	anomalies = anomalies,
	note = { title = "Taped to the desk", at = V3(-7.4, 3.55, -4.9),
		text = "NIGHT STAFF, PLEASE READ\n\n1. Guests will not agree about what the rooms look like. This is normal.\n2. Things that are a little wrong can be left alone.\n3. If something keeps getting worse, that one is real. Report it.\n4. Do not look for Housekeeping. If you can see her, keep looking." },
}

return Lobby
