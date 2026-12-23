--!strict
-- The Starlight Diner. Open all night, whether or not anybody is in it.

local RoomKit = require(script.Parent.Parent.RoomKit)
local Kit = require(script.Parent.Parent.AnomalyKit)
local Props = require(script.Parent.Parent.Props)
local Shell = require(script.Parent.Parent.Shell)

local part, mesh, object = RoomKit.part, RoomKit.mesh, RoomKit.object
local rgb = Color3.fromRGB
local M = Enum.Material
local V3 = Vector3.new

local SIZE = V3(38, 11, 26)
local W, H, D = SIZE.X / 2, SIZE.Y, SIZE.Z / 2

local STYLE: Shell.Style = {
	wall = { Color = rgb(96, 124, 118), Material = M.Plaster },
	wainscot = { Color = rgb(158, 154, 140), Material = M.CeramicTiles },
	trim = { Color = rgb(140, 146, 148), Material = M.Metal },
	floor = { Color = rgb(134, 126, 116), Material = M.CeramicTiles },
	ceiling = { Color = rgb(168, 162, 146), Material = M.Plaster },
	grime = 0.6,
}

local function build(shell: Instance, objects: Instance)
	Shell.room(shell, SIZE, 0, 14, STYLE)
	for _, x in { -9, 0, 9 } do
		Props.bulb(shell, x, H, -5, 3.2, { Brightness = 0.62, Range = 17, Shadows = x == 0 })
	end
	-- Chequered strip down the middle of the floor.
	for i = 0, 11 do
		for j = 0, 1 do
			if (i + j) % 2 == 0 then
				part({ Name = "Check", Size = V3(2, 0.03, 2), Position = V3(-11 + i * 2, 0.015, 1 + j * 2), Color = rgb(36, 34, 34), Material = M.CeramicTiles, CanCollide = false }, shell)
			end
		end
	end
	part({ Name = "Counter", Size = V3(22, 3.4, 2), Position = V3(-6, 1.7, -7), Color = rgb(150, 34, 32), Material = M.SmoothPlastic }, shell)
	part({ Name = "CounterTop", Size = V3(22.6, 0.22, 2.7), Position = V3(-6, 3.5, -6.9), Color = rgb(196, 190, 176), Material = M.Marble }, shell)
	part({ Name = "CounterTrim", Size = V3(22.7, 0.12, 2.8), Position = V3(-6, 3.34, -6.9), Color = rgb(176, 182, 186), Material = M.Metal, CanCollide = false }, shell)
	part({ Name = "BackBar", Size = V3(20, 3.2, 1.4), Position = V3(-7, 1.6, -D + 0.7), Color = rgb(120, 126, 126), Material = M.Metal }, shell)

	object("Stools", objects, function(m)
		for i = 0, 5 do
			mesh("DinerStool", { Name = "Stool", CFrame = CFrame.new(-14.5 + i * 3.2, 0, -4.4) }, m)
		end
	end)

	object("Booth", objects, function(m)
		mesh("DinerBooth", { Name = "Bench", CFrame = Props.west(W - 1.3, 0, 5) }, m)
		mesh("DinerBooth", { Name = "Bench", CFrame = Props.east(W - 8.6, 0, 5) }, m)
		part({ Name = "Sitter", Size = V3(1, 2.4, 1.5), Position = V3(W - 1.9, 3.1, 5), Color = rgb(14, 13, 15), Material = M.Plaster, Transparency = 1, CanCollide = false }, m)
		part({ Name = "Sitter", Shape = Enum.PartType.Ball, Size = V3(1, 1, 1), Position = V3(W - 2.1, 4.85, 5), Color = rgb(208, 198, 182), Transparency = 1, CanCollide = false }, m)
	end)

	object("Table", objects, function(m)
		mesh("DinerTable", { Name = "Top", CFrame = CFrame.new(W - 5, 0, 5) * CFrame.Angles(0, math.pi / 2, 0) }, m)
		for _, z in { 4, 6 } do
			part({ Name = "Plate", Shape = Enum.PartType.Cylinder, Size = V3(0.06, 1, 1), CFrame = CFrame.new(W - 5, 3.02, z) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(226, 222, 210), CanCollide = false }, m)
		end
		part({ Name = "Sauce", Shape = Enum.PartType.Cylinder, Size = V3(0.7, 0.24, 0.24), CFrame = CFrame.new(W - 5, 3.35, 5) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(150, 20, 18), CanCollide = false }, m)
	end)

	object("Jukebox", objects, function(m)
		local cf = Props.east(-W + 1.2, 0, 3.5)
		mesh("Jukebox", { Name = "Cabinet", CFrame = cf }, m)
		local arch = part({ Name = "Glow", Size = V3(2.3, 1.3, 0.06), CFrame = cf * CFrame.new(0, 3.9, -1.13), Color = rgb(255, 150, 60), Material = M.Neon, CanCollide = false }, m)
		RoomKit.pointLight(arch, { Range = 15, Brightness = 1.4, Color = rgb(255, 140, 60) }, "Light")
	end)

	object("Coffee", objects, function(m)
		mesh("CoffeeMachine", { Name = "Machine", CFrame = Props.south(-10, 3.2, -D + 0.9), CanCollide = false }, m)
	end, "Coffee Machine")

	object("Menu", objects, function(m)
		local board = part({ Name = "Board", Size = V3(7, 3.2, 0.12), CFrame = Props.south(-3.4, 7.4, -D + 0.08), Color = rgb(22, 26, 24), CanCollide = false }, m)
		RoomKit.sign(board, { Text = "TODAY\nCoffee . . . . . 25c\nPie . . . . . . . 40c\nEggs . . . . . . 55c", Color = rgb(226, 220, 200), LightInfluence = 0.6 })
	end, "Menu Board")

	object("NeonSign", objects, function(m)
		local plate = part({ Name = "Plate", Size = V3(4.4, 1.7, 0.12), CFrame = Props.south(6.4, 7.8, -D + 0.08), Color = rgb(16, 14, 18), CanCollide = false }, m)
		RoomKit.sign(plate, { Text = "EAT", Font = Enum.Font.GothamBlack, Color = rgb(90, 220, 255), LightInfluence = 0 })
		RoomKit.pointLight(plate, { Range = 13, Brightness = 1.3, Color = rgb(80, 200, 255) }, "Light")
	end, "Neon Sign")

	object("Clock", objects, function(m)
		Props.clock(m, Props.east(-W + 0.2, 8.4, -5), 9.25)
	end)

	object("Fan", objects, function(m)
		mesh("CeilingFan", { Name = "Fan", CFrame = CFrame.new(-4, H - 1.5, 6), CanCollide = false }, m)
	end, "Ceiling Fan")

	object("Window", objects, function(m)
		Props.window(m, Props.north(-11, 5.6, D - 0.04), rgb(140, 40, 36))
	end)
end

local anomalies: { RoomKit.Anomaly } = {
	{ id = "DinerStoolsTall", objectId = "Stools", description = "The stools are getting taller", apply = Kit.stretch(V3(0, 1, 0), { 1.15, 2.1 }, V3(0, 0, 0)) },
	{ id = "DinerStoolsTurn", objectId = "Stools", description = "The stools are leaning toward the counter", apply = Kit.turn(V3(1, 0, 0), { -5, -34 }, V3(0, 0, -4.4)) },
	{ id = "DinerSitter", objectId = "Booth", description = "Someone is sitting in the booth", apply = Kit.reveal({ 0.3, 1 }, { "Sitter" }) },
	{ id = "DinerBoothBlack", objectId = "Booth", description = "The booth is rotting black", apply = Kit.tint(rgb(20, 18, 14), { 0.4, 1 }, { "Bench" }) },
	{ id = "DinerPlatesFloat", objectId = "Table", description = "The plates are floating", apply = Kit.move(V3(0, 0.35, 0), V3(0, 4.4, 0), { "Plate", "Sauce" }) },
	{ id = "DinerTableSinks", objectId = "Table", description = "The table is sinking into the floor", apply = Kit.move(V3(0, -0.3, 0), V3(0, -2.6, 0)) },
	{ id = "DinerJukeboxRed", objectId = "Jukebox", description = "The jukebox has turned red", apply = Kit.all(Kit.tint(rgb(255, 10, 10), { 0.4, 1 }, { "Glow" }), Kit.light({ Color = rgb(255, 10, 10), Brightness = { 1, 2.6 } })) },
	{ id = "DinerJukeboxCloser", objectId = "Jukebox", description = "The jukebox is moving toward the door", apply = Kit.move(V3(1, 0, 0.5), V3(8, 0, 4)) },
	{ id = "DinerCoffeeUp", objectId = "Coffee", description = "The coffee machine is upside down", apply = Kit.turn(V3(0, 0, 1), { 14, 180 }, V3(-10, 4.4, -12.1)) },
	{ id = "DinerMenu", objectId = "Menu", description = "The menu has changed",
		apply = Kit.text({ "TODAY\nCoffee . . . . . 25c\nPie . . . . . . . 40c\nFingers . . . . . 55c", "TODAY\nCoffee . . . . . 25c\nTeeth . . . . . . 40c\nFingers . . . . . 55c", "TODAY\nHair . . . . . . . free\nTeeth . . . . . . free\nFingers . . . . . free", "TODAY\nYou\nYou\nYou" }, rgb(240, 70, 50)) },
	{ id = "DinerNeon", objectId = "NeonSign", description = "The neon sign says something else", apply = Kit.all(Kit.text({ "EAT", "EATE", "EATEN", "THREAT" }), Kit.light({ Color = rgb(255, 50, 50) })) },
	{ id = "DinerNeonOff", objectId = "NeonSign", description = "The neon sign is going out", apply = Kit.all(Kit.light({ Brightness = { 0.5, 0 } }), Kit.text({ "EAT", "E T", "" })) },
	{ id = "DinerClock", objectId = "Clock", description = "The clock is melting down the wall", apply = Kit.all(Kit.stretch(V3(0, 1, 0), { 1.15, 2.3 }, V3(0, 9.4, 0)), Kit.move(V3(0, 0, 0), V3(0, -1.4, 0))) },
	{ id = "DinerFanLow", objectId = "Fan", description = "The ceiling fan is coming down", apply = Kit.move(V3(0, -0.5, 0), V3(0, -5, 0)) },
	{ id = "DinerWatcher", objectId = "Window", description = "Someone is looking in through the window", apply = Kit.reveal({ 0.3, 1 }, { "Watcher" }) },
}

local Diner: RoomKit.RoomDef = {
	id = "Diner",
	displayName = "STARLIGHT DINER",
	subtitle = "Please seat yourself",
	size = SIZE,
	entryX = 0,
	exitX = 14,
	mood = { Ambient = rgb(22, 21, 22), FogColor = rgb(24, 20, 20), Density = 0.22, Tint = rgb(255, 236, 218) },
	build = build,
	anomalies = anomalies,
	note = { title = "Order pad", at = V3(-1.5, 3.66, -6.4),
		text = "Table 1: two coffees\nTable 2: pie\nTable 3: she just sits there\nTable 3: still there\nTable 3: asked what she wants. She said \"clean plates\"\nTable 3: she means us" },
}

return Diner
