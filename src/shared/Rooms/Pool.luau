--!strict
-- The indoor pool. Closed since the summer; the water has gone black.

local RoomKit = require(script.Parent.Parent.RoomKit)
local Kit = require(script.Parent.Parent.AnomalyKit)
local Props = require(script.Parent.Parent.Props)
local Shell = require(script.Parent.Parent.Shell)

local part, mesh, object = RoomKit.part, RoomKit.mesh, RoomKit.object
local rgb = Color3.fromRGB
local M = Enum.Material
local V3 = Vector3.new

local SIZE = V3(42, 13, 34)
local W, H, D = SIZE.X / 2, SIZE.Y, SIZE.Z / 2
local PX, PZ = 11, 9 -- half-size of the pool

local STYLE: Shell.Style = {
	wall = { Color = rgb(108, 142, 146), Material = M.CeramicTiles },
	trim = { Color = rgb(68, 94, 100), Material = M.CeramicTiles },
	floor = { Color = rgb(158, 164, 156), Material = M.CeramicTiles },
	ceiling = { Color = rgb(120, 126, 120), Material = M.Concrete },
	grime = 1,
}

local function build(shell: Instance, objects: Instance)
	Shell.room(shell, SIZE, -15.5, 15.5, STYLE)
	-- The room is raised on a low kerb around the water, so the pool needs no hole in the floor.
	for _, e in { { V3(PX * 2 + 2, 0.7, 1), V3(0, 0.35, PZ + 0.5) }, { V3(PX * 2 + 2, 0.7, 1), V3(0, 0.35, -PZ - 0.5) }, { V3(1, 0.7, PZ * 2), V3(PX + 0.5, 0.35, 0) }, { V3(1, 0.7, PZ * 2), V3(-PX - 0.5, 0.35, 0) } } do
		part({ Name = "Kerb", Size = e[1], Position = e[2], Color = rgb(176, 184, 178), Material = M.CeramicTiles }, shell)
	end
	part({ Name = "PoolBase", Size = V3(PX * 2, 0.1, PZ * 2), Position = V3(0, 0.05, 0), Color = rgb(6, 14, 16), Material = M.CeramicTiles }, shell)
	for _, x in { -13, 13 } do
		Props.tube(shell, CFrame.new(x, H, 0) * CFrame.Angles(0, math.pi / 2, 0), { Color = rgb(170, 226, 226), Brightness = 0.6, Range = 26, Shadows = x < 0 })
	end

	object("Water", objects, function(m)
		local surface = part({ Name = "Surface", Size = V3(PX * 2, 0.12, PZ * 2), Position = V3(0, 0.42, 0), Color = rgb(8, 34, 38), Material = M.Glass, Transparency = 0.08, Reflectance = 0.22 }, m)
		RoomKit.pointLight(surface, { Range = 20, Brightness = 0.7, Color = rgb(60, 190, 190) }, "Glow")
	end, "Pool Water")

	object("Ladder", objects, function(m)
		mesh("PoolLadder", { Name = "Ladder", CFrame = Props.west(PX - 0.2, 0.7, -3), CanCollide = false }, m)
	end, "Pool Ladder")

	object("LifeRing", objects, function(m)
		mesh("LifeRing", { Name = "Ring", CFrame = Props.south(-4, 6, -D + 0.4), CanCollide = false }, m)
	end, "Life Ring")

	object("Rules", objects, function(m)
		local board = part({ Name = "Board", Size = V3(5.4, 4.2, 0.1), CFrame = Props.south(3.4, 6.4, -D + 0.07), Color = rgb(214, 214, 202), CanCollide = false }, m)
		RoomKit.sign(board, { Text = "POOL RULES\nNO RUNNING\nNO DIVING\nNO GLASS", Font = Enum.Font.GothamBold, Color = rgb(28, 62, 88) })
	end, "Pool Rules")

	object("Lounger", objects, function(m)
		mesh("Lounger", { Name = "Lounger", CFrame = CFrame.new(-16.6, 0, -4) * CFrame.Angles(0, 0.14, 0) }, m)
		mesh("BodyUnderSheet", { Name = "Sunbather", CFrame = CFrame.new(-16.6, 1.12, -4.8) * CFrame.Angles(0, 0.14, 0) * CFrame.new(0, 0, 0.4), Color = rgb(200, 206, 200), Transparency = 1, CanCollide = false }, m)
	end)
	mesh("Lounger", { CFrame = CFrame.new(-12.9 - 0.9, 0, -13.6) * CFrame.Angles(0, 1.5, 0) }, shell)

	object("Ball", objects, function(m)
		part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V3(1.7, 1.7, 1.7), Position = V3(-3.4, 1.1, 2.6), Color = rgb(196, 48, 38), CanCollide = false }, m)
		part({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = V3(0.5, 1.74, 1.74), CFrame = CFrame.new(-3.4, 1.1, 2.6) * CFrame.Angles(0, 0.5, 0.4), Color = rgb(230, 224, 206), CanCollide = false }, m)
	end, "Beach Ball")

	object("Clock", objects, function(m)
		Props.clock(m, Props.west(W - 0.2, 9, 4), 6)
	end)

	object("Lamp", objects, function(m)
		local cf = Props.east(-W + 0.1, 8, 8)
		mesh("Sconce", { Name = "Bracket", CFrame = cf, CanCollide = false }, m)
		mesh("SconceGlass", { Name = "Shade", CFrame = cf * CFrame.new(0, 0.2, -0.6), Material = M.Neon, Color = rgb(255, 210, 140), CanCollide = false }, m)
		local bulb = part({ Name = "Bulb", Size = V3(0.2, 0.2, 0.2), CFrame = cf * CFrame.new(0, 0.6, -0.6), Transparency = 1, CanCollide = false }, m)
		RoomKit.pointLight(bulb, { Range = 20, Brightness = 1.3, Color = rgb(255, 196, 120) }, "Glow")
	end, "Wall Lamp")

	object("Drain", objects, function(m)
		part({ Name = "Grate", Size = V3(3, 0.06, 3), Position = V3(16.8, 0.04, 7), Color = rgb(56, 60, 60), Material = M.DiamondPlate, CanCollide = false }, m)
		for i = 0, 5 do
			part({ Name = "Hair", Shape = Enum.PartType.Cylinder, Size = V3(1.6 + i * 0.5, 0.12, 0.12), CFrame = CFrame.new(16.8, 0.1, 7) * CFrame.Angles(0, i * 1.05, 0) * CFrame.new(0.9 + i * 0.25, 0, 0), Color = rgb(10, 9, 10), Material = M.Plaster, Transparency = 1, CanCollide = false }, m)
		end
	end)

	object("Changing", objects, function(m)
		part({ Name = "Screen", Size = V3(4.6, 7, 0.16), CFrame = CFrame.new(15.8, 3.6, -7) * CFrame.Angles(0, -0.5, 0), Color = rgb(170, 160, 132), Material = M.Plaster }, m)
		for i = 0, 1 do
			part({ Name = "Foot", Size = V3(0.35, 0.3, 0.9), CFrame = CFrame.new(15.8, 0.15, -7) * CFrame.Angles(0, -0.5, 0) * CFrame.new(-0.4 + i * 0.8, 0, 0.5), Color = rgb(206, 196, 180), Transparency = 1, CanCollide = false }, m)
		end
	end, "Changing Screen")
end

local anomalies: { RoomKit.Anomaly } = {
	{ id = "PoolRising", objectId = "Water", description = "The water is rising", apply = Kit.move(V3(0, 0.3, 0), V3(0, 2.2, 0), { "Surface" }) },
	{ id = "PoolRed", objectId = "Water", description = "The water is turning red", apply = Kit.all(Kit.tint(rgb(90, 6, 6), { 0.4, 1 }, { "Surface" }), Kit.light({ Color = rgb(255, 30, 24) })) },
	{ id = "PoolLadderClimb", objectId = "Ladder", description = "The ladder is rising out of the water", apply = Kit.move(V3(0, 0.5, 0), V3(0, 4.6, 0)) },
	{ id = "PoolLadderGone", objectId = "Ladder", description = "The ladder is disappearing", apply = Kit.fade({ 0.35, 1 }) },
	{ id = "PoolRingBlack", objectId = "LifeRing", description = "The life ring has turned black", apply = Kit.tint(rgb(12, 12, 14), { 0.45, 1 }) },
	{ id = "PoolRingHuge", objectId = "LifeRing", description = "The life ring is growing", apply = Kit.scale({ 1.2, 2.5 }) },
	{ id = "PoolRules", objectId = "Rules", description = "The pool rules have changed",
		apply = Kit.text({ "POOL RULES\nNO RUNNING\nNO DIVING\nNO GUESTS", "POOL RULES\nNO RUNNING\nNO LEAVING\nNO GUESTS", "POOL RULES\nNO BREATHING\nNO LEAVING\nNO GUESTS", "NO\nNO\nNO\nNO" }, rgb(170, 16, 12)) },
	{ id = "PoolSunbather", objectId = "Lounger", description = "Someone is lying on the lounger", apply = Kit.reveal({ 0.3, 1 }, { "Sunbather" }) },
	{ id = "PoolLoungerTurn", objectId = "Lounger", description = "The lounger is turning to face you", apply = Kit.turn(V3(0, 1, 0), { 18, 110 }) },
	{ id = "PoolBallSinks", objectId = "Ball", description = "The beach ball is being pulled under", apply = Kit.move(V3(0, -0.3, 0), V3(0, -1.9, 0)) },
	{ id = "PoolBallDrifts", objectId = "Ball", description = "The beach ball is drifting toward the edge", apply = Kit.move(V3(1, 0, 0.6), V3(11, 0, 5)) },
	{ id = "PoolClock", objectId = "Clock", description = "The clock shows the wrong time",
		apply = Kit.all(Kit.turn(V3(1, 0, 0), { 40, 300 }, V3(20.8, 9, 4), { "HourHand" }), Kit.turn(V3(1, 0, 0), { 90, 1100 }, V3(20.8, 9, 4), { "MinuteHand" })) },
	{ id = "PoolLampGreen", objectId = "Lamp", description = "The wall lamp has turned green", apply = Kit.all(Kit.tint(rgb(40, 255, 90), { 0.4, 1 }, { "Shade" }), Kit.light({ Color = rgb(40, 255, 90), Brightness = { 1, 2 } })) },
	{ id = "PoolHair", objectId = "Drain", description = "Hair is coming out of the drain", apply = Kit.all(Kit.reveal({ 0.7, 1 }, { "Hair" }), Kit.scale({ 0.6, 2.4 }, V3(16.8, 0.1, 7), { "Hair" })) },
	{ id = "PoolFeet", objectId = "Changing", description = "There are feet behind the changing screen", apply = Kit.all(Kit.reveal({ 0.35, 1 }, { "Foot" }), Kit.move(V3(0, 0.2, 0), V3(0, 1.8, 0), { "Screen" })) },
}

local Pool: RoomKit.RoomDef = {
	id = "Pool",
	displayName = "POOL",
	subtitle = "No lifeguard on duty",
	size = SIZE,
	entryX = -15.5,
	exitX = 15.5,
	mood = { Ambient = rgb(16, 24, 26), FogColor = rgb(14, 26, 28), Density = 0.3, Tint = rgb(214, 246, 246) },
	build = build,
	anomalies = anomalies,
	note = { title = "Swim club sign-in", at = V3(-14.6, 0.1, 6),
		text = "In: 6\nOut: 6\n\nIn: 6\nOut: 6\n\nIn: 6\nOut: 7\n\nWhoever is last out please make sure the 7th one goes back in." },
}

return Pool
