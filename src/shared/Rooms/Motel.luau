--!strict
-- Room 6 of the Starlight Motel. Room 9 is this same room, built on the ceiling.

local RoomKit = require(script.Parent.Parent.RoomKit)
local Kit = require(script.Parent.Parent.AnomalyKit)
local Props = require(script.Parent.Parent.Props)
local Shell = require(script.Parent.Parent.Shell)

local part, mesh, object = RoomKit.part, RoomKit.mesh, RoomKit.object
local rgb = Color3.fromRGB
local M = Enum.Material
local V3 = Vector3.new

local SIZE = V3(30, 10.5, 24)
local W, H, D = SIZE.X / 2, SIZE.Y, SIZE.Z / 2

local STYLE: Shell.Style = {
	wall = { Color = rgb(116, 122, 92), Material = M.Plaster }, -- faded motel green
	wainscot = { Color = rgb(92, 62, 42), Material = M.Wood },
	trim = { Color = rgb(70, 46, 32), Material = M.Wood },
	floor = { Color = rgb(104, 58, 46), Material = M.Carpet },
	ceiling = { Color = rgb(170, 162, 140), Material = M.Plaster },
	grime = 0.7,
}

-- Everything except the walls, so Room 9 can hang the same furniture from its ceiling.
local function furnish(shell: Instance, objects: Instance)
	Props.dome(shell, 1, H, 0, { Brightness = 0.55, Range = 24 })
	Props.rug(shell, CFrame.new(1, 0, 1), Vector2.new(11, 8), rgb(94, 30, 30), rgb(146, 112, 66))
	mesh("Radiator", { CFrame = Props.west(W - 0.5, 0, 5), CanCollide = true }, shell)
	mesh("Armchair", { CFrame = CFrame.new(-12.2, 0, 9.2) * CFrame.Angles(0, math.rad(-140), 0) }, shell)

	object("Bed", objects, function(m)
		local cf = Props.south(-8, 0, -D + 3.95)
		mesh("BedMattress", { Name = "Mattress", CFrame = cf }, m)
		mesh("BedFrame", { Name = "Base", CFrame = cf }, m)
		for _, x in { -1.25, 1.25 } do
			mesh("Pillow", { Name = "Pillow", CFrame = cf * CFrame.new(x, 2.3, 2.6) * CFrame.Angles(math.rad(-14), x * 0.1, 0), CanCollide = false }, m)
		end
		-- The shape of someone under the blanket. Invisible unless an anomaly reveals it.
		mesh("BodyUnderSheet", { Name = "Sleeper", CFrame = cf * CFrame.new(0.9, 2.12, -0.2), Color = rgb(168, 108, 84), Transparency = 1, CanCollide = false }, m)
	end)

	object("Nightstand", objects, function(m)
		mesh("Nightstand", { Name = "Body", CFrame = Props.south(-3.9, 0, -D + 1.1) }, m)
	end)

	object("Lamp", objects, function(m)
		local cf = CFrame.new(-3.6, 2.2, -D + 1.1)
		local shade = mesh("LampShade", { Name = "Shade", CFrame = cf * CFrame.new(0, 2.3, 0), CanCollide = false }, m)
		mesh("LampBase", { Name = "Stem", CFrame = cf, CanCollide = false }, m)
		local bulb = part({ Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, CFrame = cf * CFrame.new(0, 2.25, 0), Color = rgb(255, 214, 150), Material = M.Neon, CanCollide = false, CastShadow = false }, m)
		RoomKit.pointLight(bulb, { Range = 17, Brightness = 1.7, Color = rgb(255, 190, 120), Shadows = false }, "Glow")
		shade.CastShadow = false
	end)

	object("Telephone", objects, function(m)
		mesh("Telephone", { Name = "Phone", CFrame = Props.south(-4.6, 2.2, -D + 0.95) * CFrame.Angles(0, 0.3, 0), CanCollide = false }, m)
	end)

	object("Painting", objects, function(m)
		Props.painting(m, Props.south(2.2, 6.4, -D + 0.2))
	end)

	object("Clock", objects, function(m)
		Props.clock(m, Props.west(W - 0.2, 7.4, -1), 3.1)
	end)

	object("Door", objects, function(m)
		local cf = Props.east(-W, 0, 3.4)
		mesh("DoorPanel", { Name = "Panel", CFrame = cf * CFrame.new(0, 3.95, -0.3) }, m)
		mesh("DoorKnob", { Name = "Knob", CFrame = cf * CFrame.new(1.5, 3.7, -0.42) * CFrame.Angles(0, math.pi, 0), CanCollide = false }, m)
	end, "Bathroom Door")
	-- What the bathroom door hides: nothing at all.
	local doorway = Props.east(-W, 0, 3.4)
	part({ Name = "Void", Size = V3(4, 8, 0.06), CFrame = doorway * CFrame.new(0, 4, -0.04), Color = Color3.new(0, 0, 0), CanCollide = false }, shell)
	for _, side in { -1, 1 } do
		part({ Name = "Jamb", Size = V3(0.35, 8.15, 0.6), CFrame = doorway * CFrame.new(side * 2.12, 4.07, -0.25), Color = STYLE.trim.Color, Material = M.Wood }, shell)
	end
	part({ Name = "Header", Size = V3(4.8, 0.4, 0.64), CFrame = doorway * CFrame.new(0, 8.2, -0.27), Color = STYLE.trim.Color, Material = M.Wood }, shell)

	object("Chair", objects, function(m)
		mesh("Chair", { Name = "Seat", CFrame = CFrame.new(11.2, 0, -5.6) * CFrame.Angles(0, math.rad(115), 0) }, m)
	end)

	object("Television", objects, function(m)
		local cf = Props.north(-2.5, 3.1, D - 1.2)
		local screen = part({ Name = "Screen", Size = V3(1.7, 1.45, 0.06), CFrame = cf * CFrame.new(-0.32, 1.02, -0.56), Color = rgb(70, 92, 104), Material = M.Neon, CanCollide = false }, m)
		RoomKit.surfaceLight(screen, { Range = 14, Brightness = 1.2, Color = rgb(150, 190, 215), Angle = 110, Face = Enum.NormalId.Front }, "Glow")
		RoomKit.sign(screen, { Text = "NO SIGNAL", Font = Enum.Font.Code, Color = rgb(210, 225, 230), LightInfluence = 0 })
		mesh("Television", { Name = "Set", CFrame = cf, CanCollide = false }, m)
	end)
	mesh("Dresser", { CFrame = Props.north(-2.5, 0, D - 1) }, shell)

	object("Window", objects, function(m)
		Props.window(m, Props.north(-9.2, 5.4, D - 0.04), rgb(120, 84, 50))
	end)

	object("Suitcase", objects, function(m)
		mesh("Suitcase", { Name = "Case", CFrame = CFrame.new(-1.6, 0, -4.4) * CFrame.Angles(0, math.rad(24), 0) }, m)
	end)
end

local function build(shell: Instance, objects: Instance)
	Shell.room(shell, SIZE, 9, 9, STYLE)
	furnish(shell, objects)
end

local anomalies: { RoomKit.Anomaly } = {
	{ id = "CrookedPainting", objectId = "Painting", description = "The painting is crooked", apply = Kit.turn(V3(0, 0, 1), { 6, 48 }) },
	{ id = "PaintingFigure", objectId = "Painting", description = "Someone is standing in the painting, and getting closer",
		apply = Kit.all(Kit.reveal({ 0.75, 1 }, { "Figure", "FigureHead" }), Kit.scale({ 0.9, 3.4 }, V3(1.85, 5.35, -11.85), { "Figure", "FigureHead" })) },
	{ id = "PaintingDark", objectId = "Painting", description = "The painting has gone dark",
		apply = Kit.tint(Color3.new(0, 0, 0), { 0.45, 1 }, { "Canvas", "Moon", "Hills", "Field", "Window" }) },
	{ id = "FadingDoor", objectId = "Door", description = "The bathroom door is fading away", apply = Kit.fade({ 0.25, 1 }) },
	{ id = "DoorAjar", objectId = "Door", description = "The bathroom door is open", apply = Kit.turn(V3(0, 1, 0), { -14, -88 }, V3(-14.7, 0, 5.3)) },
	{ id = "RedLamp", objectId = "Lamp", description = "The lamp glows red",
		apply = Kit.all(Kit.tint(rgb(200, 15, 15), { 0.35, 1 }, { "Shade", "Bulb" }), Kit.light({ Color = rgb(255, 20, 20), Brightness = { 1, 3 } })) },
	{ id = "LampDimming", objectId = "Lamp", description = "The lamp is dimming",
		apply = Kit.all(Kit.tint(rgb(52, 48, 42), { 0.35, 1 }, { "Shade", "Bulb" }), Kit.light({ Brightness = { 0.6, 0 } })) },
	{ id = "ClockMoved", objectId = "Clock", description = "The clock is sliding down the wall", apply = Kit.move(V3(0, -0.5, 0), V3(0, -5.6, 2)) },
	{ id = "ClockWrongTime", objectId = "Clock", description = "The clock shows the wrong time",
		apply = Kit.all(Kit.turn(V3(1, 0, 0), { 40, 300 }, V3(14.8, 7.4, -1), { "HourHand" }), Kit.turn(V3(1, 0, 0), { 80, 1000 }, V3(14.8, 7.4, -1), { "MinuteHand" })) },
	{ id = "ChairTurned", objectId = "Chair", description = "The chair is turning toward the wall", apply = Kit.turn(V3(0, 1, 0), { 35, 180 }) },
	{ id = "ChairFloating", objectId = "Chair", description = "The chair is floating", apply = Kit.move(V3(0, 0.4, 0), V3(0, 4.6, 0)) },
	{ id = "BedSinking", objectId = "Bed", description = "The bed is sinking into the floor", apply = Kit.move(V3(0, -0.35, 0), V3(0, -2.6, 0)) },
	{ id = "BedOccupied", objectId = "Bed", description = "Someone is asleep in the bed", apply = Kit.reveal({ 0.35, 1 }, { "Sleeper" }) },
	{ id = "NightstandCreeping", objectId = "Nightstand", description = "The nightstand is creeping away from the bed", apply = Kit.move(V3(0.5, 0, 0.5), V3(3.4, 0, 3.6)) },
	{ id = "TvWatching", objectId = "Television", description = "The television is talking to you",
		apply = Kit.all(Kit.text({ "NO SIGNAL", "NO SIGNAL?", "I SEE YOU", "TURN AROUND" }, rgb(255, 40, 40)), Kit.light({ Color = rgb(255, 40, 40) })) },
	{ id = "TvOff", objectId = "Television", description = "The television is dying",
		apply = Kit.all(Kit.tint(rgb(8, 10, 10), { 0.4, 1 }, { "Screen" }), Kit.light({ Brightness = { 0.6, 0 } }), Kit.text({ "NO SIGNAL", "" })) },
	{ id = "WindowWatcher", objectId = "Window", description = "Someone is standing outside the window", apply = Kit.reveal({ 0.3, 1 }, { "Watcher" }) },
	{ id = "CurtainsClosing", objectId = "Window", description = "The curtains are closing",
		apply = Kit.all(Kit.move(V3(0.5, 0, 0), V3(1.7, 0, 0), { "CurtainL" }), Kit.move(V3(-0.5, 0, 0), V3(-1.7, 0, 0), { "CurtainR" })) },
	{ id = "SuitcaseGrowing", objectId = "Suitcase", description = "The suitcase is swelling", apply = Kit.scale({ 1.12, 1.9 }, V3(-1.6, 0, -4.4)) },
	{ id = "PhoneBlack", objectId = "Telephone", description = "The telephone has turned black", apply = Kit.tint(rgb(16, 14, 16), { 0.4, 1 }) },
}

local Motel: RoomKit.RoomDef = {
	id = "Motel",
	displayName = "ROOM 6",
	subtitle = "Starlight Motel",
	size = SIZE,
	entryX = 9,
	exitX = 9,
	mood = { Ambient = rgb(20, 19, 18), FogColor = rgb(24, 20, 16), Density = 0.24, Tint = rgb(255, 240, 220) },
	build = build,
	furnish = furnish,
	anomalies = anomalies,
	note = { title = "Guest book, Room 6", at = V3(-1.2, 3.12, 10.6),
		text = "Nov 3. Asked my wife if she moved the chair.\n\nShe said what chair.\n\nI said the one in the corner.\n\nShe said there has never been a chair in the corner, and could I please stop staring at it." },
}

return Motel
