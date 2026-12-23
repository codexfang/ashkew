--!strict
-- The motel laundry. White tiles, warm machines, too many sheets for too few guests.

local RoomKit = require(script.Parent.Parent.RoomKit)
local Kit = require(script.Parent.Parent.AnomalyKit)
local Props = require(script.Parent.Parent.Props)
local Shell = require(script.Parent.Parent.Shell)

local part, mesh, object = RoomKit.part, RoomKit.mesh, RoomKit.object
local rgb = Color3.fromRGB
local M = Enum.Material
local V3 = Vector3.new

local SIZE = V3(34, 10.5, 26)
local W, H, D = SIZE.X / 2, SIZE.Y, SIZE.Z / 2

local STYLE: Shell.Style = {
	wall = { Color = rgb(150, 156, 142), Material = M.Plaster },
	wainscot = { Color = rgb(176, 180, 170), Material = M.CeramicTiles },
	wainscotHeight = 5,
	trim = { Color = rgb(92, 98, 92), Material = M.SmoothPlastic },
	floor = { Color = rgb(122, 128, 122), Material = M.CeramicTiles },
	ceiling = { Color = rgb(160, 160, 148), Material = M.Plaster },
	grime = 1,
}

local function build(shell: Instance, objects: Instance)
	Shell.room(shell, SIZE, -10, 8, STYLE)
	Props.tube(shell, CFrame.new(-7, H, 1), { Color = rgb(226, 236, 206), Brightness = 0.6 })
	Props.bulb(shell, 10, H, 4, 2.4, { Brightness = 0.8 })
	mesh("PipeRun", { CFrame = Props.east(-W + 0.6, 9.2, -4), CanCollide = false }, shell)
	part({ Name = "Drain", Shape = Enum.PartType.Cylinder, Size = V3(0.06, 1.6, 1.6), CFrame = CFrame.new(1, 0.02, 1) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(120, 124, 122), Material = M.DiamondPlate, CanCollide = false }, shell)
	for i = 0, 1 do
		mesh("Washer", { CFrame = Props.south(-15 + i * 2.8, 0, -D + 1.4) }, shell)
	end

	object("Washer", objects, function(m)
		local cf = Props.south(-9.2, 0, -D + 1.4)
		mesh("Washer", { Name = "Body", CFrame = cf }, m)
		part({ Name = "Glass", Shape = Enum.PartType.Cylinder, Size = V3(0.12, 1.55, 1.55), CFrame = cf * CFrame.new(0, 1.55, -1.33) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(24, 30, 36), Material = M.Glass, Transparency = 0.15, CanCollide = false }, m)
		part({ Name = "Face", Shape = Enum.PartType.Ball, Size = V3(0.95, 0.95, 0.95), CFrame = cf * CFrame.new(0, 1.55, -1.12), Color = rgb(208, 198, 184), Transparency = 1, CanCollide = false, CastShadow = false }, m)
		for _, x in { -0.2, 0.2 } do
			part({ Name = "Face", Shape = Enum.PartType.Ball, Size = V3(0.2, 0.2, 0.2), CFrame = cf * CFrame.new(x, 1.68, -1.52), Color = rgb(10, 6, 6), Transparency = 1, CanCollide = false, CastShadow = false }, m)
		end
	end, "Washing Machine")

	object("Dryer", objects, function(m)
		local cf = Props.south(-4.4, 0, -D + 1.4)
		mesh("Washer", { Name = "Body", CFrame = cf, Color = rgb(226, 214, 188) }, m)
		local window = part({ Name = "Window", Shape = Enum.PartType.Cylinder, Size = V3(0.12, 1.55, 1.55), CFrame = cf * CFrame.new(0, 1.55, -1.33) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(120, 62, 22), Material = M.Neon, CanCollide = false }, m)
		RoomKit.pointLight(window, { Range = 7, Brightness = 0.6, Color = rgb(255, 150, 70) }, "Glow")
	end)

	object("Sheets", objects, function(m)
		mesh("HangingSheet", { Name = "Sheet", CFrame = CFrame.new(3.4, 7.6, -1.5) * CFrame.Angles(0, 0.12, 0), CanCollide = false }, m)
		part({ Name = "Rope", Shape = Enum.PartType.Cylinder, Size = V3(15, 0.07, 0.07), CFrame = CFrame.new(6.4, 7.66, -1.8) * CFrame.Angles(0, 0.12, 0), Color = rgb(150, 136, 104), Material = M.Plaster, CanCollide = false }, m)
		-- Something standing in the sheet. Normally there isn't.
		mesh("SheetFigure", { Name = "Figure", CFrame = CFrame.new(3.4, 0, -1.4) * CFrame.Angles(0, math.pi, 0), Transparency = 1, CanCollide = false }, m)
	end, "Hanging Sheet")
	mesh("HangingSheet", { CFrame = CFrame.new(10.4, 7.6, -2.4) * CFrame.Angles(0, 0.12, 0), Color = rgb(226, 214, 196), CanCollide = false }, shell)

	object("Cart", objects, function(m)
		mesh("LaundryCart", { Name = "Cart", CFrame = CFrame.new(-11.4, 0, 3.6) * CFrame.Angles(0, 0.5, 0) }, m)
	end, "Laundry Cart")

	object("Doll", objects, function(m)
		mesh("PorcelainDoll", { Name = "Doll", CFrame = Props.south(-14.8, 3.4, -D + 1.5), CanCollide = false }, m)
	end)

	object("Poster", objects, function(m)
		local board = part({ Name = "Board", Size = V3(3.6, 4.4, 0.06), CFrame = Props.west(W - 0.05, 6.4, -3), Color = rgb(206, 190, 146), CanCollide = false }, m)
		RoomKit.sign(board, { Text = "A CLEAN ROOM\nIS A\nHAPPY ROOM", Font = Enum.Font.Antique, Color = rgb(134, 34, 24) })
	end)

	object("Clock", objects, function(m)
		Props.clock(m, Props.south(1.2, 8, -D + 0.2), 4.2)
	end)

	object("Shelf", objects, function(m)
		part({ Name = "Plank", Size = V3(1.2, 0.18, 6), Position = V3(W - 0.6, 4.4, 6), Color = rgb(104, 74, 52), Material = M.Wood, CanCollide = false }, m)
		for i, c in { rgb(180, 60, 40), rgb(60, 100, 140), rgb(200, 170, 70), rgb(180, 60, 40), rgb(220, 214, 200) } do
			part({ Name = "Box" .. i, Size = V3(0.7, 1.3, 0.9), Position = V3(W - 0.7, 5.14, 3.4 + i * 1.02), Color = c, Material = M.Cardboard, CanCollide = false }, m)
		end
	end, "Detergent Shelf")

	object("Chair", objects, function(m)
		mesh("Chair", { Name = "Seat", CFrame = CFrame.new(12.4, 0, 9.4) * CFrame.Angles(0, math.rad(30), 0) }, m)
	end)
end

local BOXES = { "Box1", "Box2", "Box3", "Box4", "Box5" }

local anomalies: { RoomKit.Anomaly } = {
	{ id = "LaundryFace", objectId = "Washer", description = "There is a face in the washing machine", apply = Kit.reveal({ 0.25, 1 }, { "Face" }) },
	{ id = "LaundryWasherOut", objectId = "Washer", description = "The washing machine is walking out of the line", apply = Kit.move(V3(0, 0, 0.7), V3(1.4, 0, 6)) },
	{ id = "LaundryDryerRed", objectId = "Dryer", description = "The dryer is glowing red hot", apply = Kit.all(Kit.tint(rgb(255, 20, 10), { 0.4, 1 }, { "Window" }), Kit.light({ Color = rgb(255, 20, 10), Brightness = { 1.4, 6 }, Range = { 1.1, 2 } })) },
	{ id = "LaundryDryerOff", objectId = "Dryer", description = "The dryer has gone cold", apply = Kit.all(Kit.tint(rgb(8, 8, 8), { 0.5, 1 }, { "Window" }), Kit.light({ Brightness = { 0.4, 0 } })) },
	{ id = "LaundryFigure", objectId = "Sheets", description = "Something is standing under the sheet", apply = Kit.all(Kit.reveal({ 0.3, 1 }, { "Figure" }), Kit.fade({ 0, 0.9 }, { "Sheet" })) },
	{ id = "LaundrySheetStained", objectId = "Sheets", description = "The hanging sheet is turning red", apply = Kit.tint(rgb(110, 14, 12), { 0.35, 1 }, { "Sheet" }) },
	{ id = "LaundryCartRolls", objectId = "Cart", description = "The laundry cart is rolling on its own", apply = Kit.move(V3(1.2, 0, 0.3), V3(9, 0, 3)) },
	{ id = "LaundryCartTips", objectId = "Cart", description = "The laundry cart is tipping over", apply = Kit.turn(V3(0, 0, 1), { 5, 52 }, V3(-9.8, 0, 3.6)) },
	{ id = "LaundryDollMoves", objectId = "Doll", description = "The doll is crawling along the machines", apply = Kit.move(V3(1, 0, 0), V3(9.6, 0, 0)) },
	{ id = "LaundryDollGrows", objectId = "Doll", description = "The doll is growing", apply = Kit.scale({ 1.2, 2.6 }, V3(-14.8, 3.4, -11.5)) },
	{ id = "LaundryPoster", objectId = "Poster", description = "The poster has changed its mind",
		apply = Kit.text({ "A CLEAN ROOM\nIS AN\nEMPTY ROOM", "A CLEAN ROOM\nIS AN\nEMPTY ROOM", "AN EMPTY ROOM\nIS A\nCLEAN ROOM", "YOU ARE\nTHE\nMESS" }) },
	{ id = "LaundryClockSpin", objectId = "Clock", description = "The clock shows the wrong time",
		apply = Kit.all(Kit.turn(V3(0, 0, 1), { 40, 300 }, V3(1.2, 8, -12.8), { "HourHand" }), Kit.turn(V3(0, 0, 1), { 80, 1000 }, V3(1.2, 8, -12.8), { "MinuteHand" })) },
	{ id = "LaundryBoxesGrey", objectId = "Shelf", description = "The detergent boxes are losing their colour", apply = Kit.tint(rgb(84, 84, 82), { 0.45, 1 }, BOXES) },
	{ id = "LaundryBoxesFloat", objectId = "Shelf", description = "The detergent boxes are floating off the shelf", apply = Kit.move(V3(0, 0.5, 0), V3(-1, 3.4, 0), BOXES) },
	{ id = "LaundryChair", objectId = "Chair", description = "The chair is climbing the wall", apply = Kit.all(Kit.move(V3(0.3, 0.4, 0), V3(1.4, 4.6, 0)), Kit.turn(V3(0, 0, 1), { 6, 80 })) },
}

local Laundry: RoomKit.RoomDef = {
	id = "Laundry",
	displayName = "LAUNDRY",
	subtitle = "Staff only",
	size = SIZE,
	entryX = -10,
	exitX = 8,
	mood = { Ambient = rgb(20, 23, 21), FogColor = rgb(24, 26, 22), Density = 0.26, Tint = rgb(240, 248, 230) },
	build = build,
	anomalies = anomalies,
	note = { title = "Laundry log", at = V3(5, 0.1, 9),
		text = "Mon: 14 sheets out, 14 back.\nTue: 14 out, 14 back.\nWed: 14 out, 15 back.\nThu: 14 out, 15 back. One of them is standing up.\nFri: I'm not counting any more." },
}

return Laundry
