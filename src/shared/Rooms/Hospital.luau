--!strict
-- A patient room in a closed hospital ward. Cold fluorescent light, too quiet.
-- There is no reason for it to be behind a motel door.

local RoomKit = require(script.Parent.Parent.RoomKit)
local Kit = require(script.Parent.Parent.AnomalyKit)
local Props = require(script.Parent.Parent.Props)
local Shell = require(script.Parent.Parent.Shell)

local part, mesh, object = RoomKit.part, RoomKit.mesh, RoomKit.object
local rgb = Color3.fromRGB
local M = Enum.Material
local V3 = Vector3.new

local METAL = rgb(165, 170, 175)
local MONITOR_GREEN = rgb(40, 210, 100)
local SIZE = V3(34, 10.5, 24)
local W, H, D = SIZE.X / 2, SIZE.Y, SIZE.Z / 2

local STYLE: Shell.Style = {
	wall = { Color = rgb(158, 178, 168), Material = M.Plaster }, -- institutional mint
	wainscot = { Color = rgb(122, 146, 138), Material = M.CeramicTiles },
	wainscotHeight = 4,
	trim = { Color = rgb(96, 110, 108), Material = M.SmoothPlastic },
	floor = { Color = rgb(150, 156, 150), Material = M.CeramicTiles },
	ceiling = { Color = rgb(190, 192, 184), Material = M.Plaster },
	grime = 0.9,
}

local function build(shell: Instance, objects: Instance)
	Shell.room(shell, SIZE, 11, 4, STYLE)
	Props.tube(shell, CFrame.new(-8, H, 0), { Brightness = 0.75 })
	Props.tube(shell, CFrame.new(8, H, 0), { Brightness = 0.55 })

	object("Bed", objects, function(m)
		local cf = Props.south(-11.5, 0, -7.6)
		mesh("HospitalBed", { Name = "Base", CFrame = cf }, m)
		mesh("HospitalMattress", { Name = "Mattress", CFrame = cf * CFrame.new(0, 1.82, 0) }, m)
		mesh("Pillow", { Name = "Pillow", CFrame = cf * CFrame.new(0, 2.32, 2.7), CanCollide = false }, m)
		for _, side in { -1, 1 } do
			local name = if side < 0 then "RailLeft" else "RailRight"
			for _, y in { 2.5, 2.95 } do
				part({ Name = name, Shape = Enum.PartType.Cylinder, Size = V3(3.4, 0.1, 0.1), CFrame = cf * CFrame.new(side * 1.72, y, 0.4) * CFrame.Angles(0, math.pi / 2, 0), Color = METAL, Material = M.Metal, CanCollide = false }, m)
			end
			for _, z in { -1.2, 0.4, 2 } do
				part({ Name = name, Size = V3(0.09, 1.2, 0.09), CFrame = cf * CFrame.new(side * 1.72, 2.4, z), Color = METAL, Material = M.Metal, CanCollide = false }, m)
			end
		end
		-- A body-shaped lump under the sheet. Invisible unless an anomaly reveals it.
		mesh("BodyUnderSheet", { Name = "Lump", CFrame = cf * CFrame.new(0, 2.05, 0), Transparency = 1, CanCollide = false }, m)
	end)

	object("IVStand", objects, function(m)
		local cf = CFrame.new(-8.2, 0, -10.2)
		mesh("IVStand", { Name = "Stand", CFrame = cf, CanCollide = false }, m)
		part({ Name = "Bag", Size = V3(0.62, 1.05, 0.2), CFrame = cf * CFrame.new(0.5, 6.1, 0), Color = rgb(226, 226, 196), Material = M.Glass, Transparency = 0.2, CanCollide = false }, m)
		part({ Name = "Line", Size = V3(0.04, 3.4, 0.04), CFrame = cf * CFrame.new(0.42, 3.9, 0) * CFrame.Angles(0, 0, 0.06), Color = rgb(220, 220, 200), Transparency = 0.3, CanCollide = false }, m)
	end, "IV Stand")

	object("Monitor", objects, function(m)
		local cf = Props.east(-15.3, 0, -9.6)
		part({ Name = "Cart", Size = V3(1.7, 3, 1.5), CFrame = cf * CFrame.new(0, 1.5, 0), Color = rgb(134, 142, 142), Material = M.Metal }, m)
		part({ Name = "Body", Size = V3(2, 1.6, 1.1), CFrame = cf * CFrame.new(0, 3.8, 0), Color = rgb(196, 192, 176) }, m)
		local display = part({ Name = "Display", Size = V3(1.6, 1.15, 0.06), CFrame = cf * CFrame.new(0, 3.86, -0.56), Color = rgb(8, 30, 16), CanCollide = false }, m)
		RoomKit.sign(display, { Text = "_/\\_ 72", Font = Enum.Font.Code, Color = MONITOR_GREEN, LightInfluence = 0 })
		RoomKit.pointLight(display, { Range = 8, Brightness = 1.1, Color = MONITOR_GREEN }, "Glow")
	end, "Heart Monitor")

	object("Curtain", objects, function(m)
		-- Built first so the cloth is the pivot. Bunched against the north wall by default.
		for i = 0, 7 do
			part({ Name = "Cloth", Size = V3(0.16 + 0.16 * (i % 2), 7.6, 0.4), Position = V3(-6 + 0.1 * (i % 2), 5.2, -D + 0.6 + i * 0.36), Color = rgb(116, 150, 158), Material = M.Plaster, CanCollide = false }, m)
		end
		part({ Name = "Rail", Size = V3(0.14, 0.14, 13), Position = V3(-6, 9.1, -D + 6.5), Color = METAL, Material = M.Metal, CanCollide = false }, m)
	end)

	object("Wheelchair", objects, function(m)
		mesh("Wheelchair", { Name = "Chair", CFrame = CFrame.new(-1, 0, 7.4) * CFrame.Angles(0, math.rad(20), 0) }, m)
	end)

	object("Cabinet", objects, function(m)
		local cf = Props.west(W, 6, -6)
		part({ Name = "Body", Size = V3(4, 3.4, 1.1), CFrame = cf * CFrame.new(0, 0, -0.55), Color = rgb(206, 208, 202), Material = M.Metal }, m)
		part({ Name = "Inside", Size = V3(3.6, 3, 0.05), CFrame = cf * CFrame.new(0, 0, -1.11), Color = rgb(20, 20, 22), CanCollide = false }, m)
		part({ Name = "CabinetDoor", Size = V3(3.9, 3.3, 0.12), CFrame = cf * CFrame.new(0, 0, -1.2), Color = rgb(222, 224, 218), Material = M.Metal, CanCollide = false }, m)
		part({ Name = "CrossV", Size = V3(0.4, 1.4, 0.05), CFrame = cf * CFrame.new(0, 0.2, -1.28), Color = rgb(178, 28, 24), CanCollide = false }, m)
		part({ Name = "CrossH", Size = V3(1.4, 0.4, 0.05), CFrame = cf * CFrame.new(0, 0.2, -1.28), Color = rgb(178, 28, 24), CanCollide = false }, m)
	end, "Medicine Cabinet")

	object("Door", objects, function(m)
		local cf = Props.east(-W, 0, 4)
		part({ Name = "Panel", Size = V3(4, 8, 0.24), CFrame = cf * CFrame.new(0, 4, -0.28), Color = rgb(122, 140, 144), Material = M.Metal }, m)
		part({ Name = "Window", Size = V3(1.1, 1.7, 0.08), CFrame = cf * CFrame.new(0.8, 5.8, -0.42), Color = rgb(150, 182, 190), Material = M.Glass, Transparency = 0.35, CanCollide = false }, m)
		part({ Name = "Hand", Size = V3(0.5, 0.62, 0.04), CFrame = cf * CFrame.new(0.85, 5.6, -0.47), Color = rgb(60, 12, 12), Transparency = 1, CanCollide = false }, m)
		part({ Name = "Kick", Size = V3(3.8, 1.2, 0.05), CFrame = cf * CFrame.new(0, 0.8, -0.42), Color = METAL, Material = M.Metal, CanCollide = false }, m)
		mesh("DoorKnob", { Name = "Knob", CFrame = cf * CFrame.new(1.5, 3.7, -0.4) * CFrame.Angles(0, math.pi, 0), Color = METAL, CanCollide = false }, m)
	end, "Ward Door")

	object("ExitSign", objects, function(m)
		local box = part({ Name = "Box", Size = V3(2.6, 1, 0.3), CFrame = Props.south(4, 9.3, -D + 0.16), Color = rgb(30, 30, 30), CanCollide = false }, m)
		local glow = part({ Name = "Face", Size = V3(2.4, 0.8, 0.05), CFrame = Props.south(4, 9.3, -D + 0.33), Color = rgb(190, 30, 26), Material = M.Neon, CanCollide = false }, m)
		RoomKit.sign(glow, { Text = "EXIT", Font = Enum.Font.GothamBlack, Color = rgb(255, 236, 226), LightInfluence = 0 })
		RoomKit.pointLight(glow, { Range = 9, Brightness = 1, Color = rgb(255, 40, 40) }, "Glow")
		box.CastShadow = false
	end, "Exit Sign")

	object("Chart", objects, function(m)
		local board = part({ Name = "Board", Size = V3(2.4, 3.2, 0.06), CFrame = Props.west(W - 0.04, 5.6, 3), Color = rgb(226, 220, 200), CanCollide = false }, m)
		RoomKit.sign(board, { Text = "WARD C\n\nPatients: 0\nDischarged: 0\nVisitors: 0", Color = rgb(36, 34, 34) })
	end, "Ward Chart")
end

local anomalies: { RoomKit.Anomaly } = {
	{ id = "HospitalFlatline", objectId = "Monitor", description = "The heart monitor is flatlining red",
		apply = Kit.all(Kit.text({ "_/\\_ 72", "_/\\_ 31", "_____ 4", "_____ 0" }, rgb(255, 30, 30)), Kit.light({ Color = rgb(230, 25, 25), Brightness = { 1, 3 } })) },
	{ id = "HospitalMonitorOff", objectId = "Monitor", description = "The heart monitor has gone dark", apply = Kit.all(Kit.text({ "_/\\_ 72", "" }), Kit.light({ Brightness = { 0.5, 0 } })) },
	{ id = "HospitalBloodBag", objectId = "IVStand", description = "The IV bag is filling with something dark", apply = Kit.tint(rgb(92, 8, 8), { 0.4, 1 }, { "Bag", "Line" }) },
	{ id = "HospitalIVLeaning", objectId = "IVStand", description = "The IV stand is leaning", apply = Kit.turn(V3(0, 0, 1), { 6, 36 }, V3(-8.2, 0, -10.2)) },
	{ id = "HospitalCurtainDrawn", objectId = "Curtain", description = "The curtain has been pulled across", apply = Kit.stretch(V3(0, 0, 1), { 1.7, 4 }, V3(-6, 5, -12), { "Cloth" }) },
	{ id = "HospitalBedOccupied", objectId = "Bed", description = "Someone is lying in the bed", apply = Kit.reveal({ 0.35, 1 }, { "Lump" }) },
	{ id = "HospitalRailsDown", objectId = "Bed", description = "The bed rails are down", apply = Kit.move(V3(0, -0.4, 0), V3(0, -1.7, 0), { "RailLeft", "RailRight" }) },
	{ id = "HospitalWheelchairMoved", objectId = "Wheelchair", description = "The wheelchair is rolling toward the bed", apply = Kit.move(V3(-1.6, 0, -1.4), V3(-8, 0, -9)) },
	{ id = "HospitalWheelchairTurned", objectId = "Wheelchair", description = "The wheelchair is turning around", apply = Kit.turn(V3(0, 1, 0), { 35, 180 }) },
	{ id = "HospitalCabinetOpen", objectId = "Cabinet", description = "The medicine cabinet is open", apply = Kit.turn(V3(0, 1, 0), { 20, 108 }, V3(15.8, 6, -4.05), { "CabinetDoor", "CrossV", "CrossH" }) },
	{ id = "HospitalWindowDark", objectId = "Door", description = "Something is pressed against the door window",
		apply = Kit.all(Kit.tint(rgb(8, 8, 10), { 0.5, 1 }, { "Window" }), Kit.reveal({ 0.3, 1 }, { "Hand" })) },
	{ id = "HospitalExitSignOff", objectId = "ExitSign", description = "The exit sign has gone out", apply = Kit.all(Kit.tint(rgb(24, 8, 8), { 0.45, 1 }, { "Face" }), Kit.light({ Brightness = { 0.6, 0 } })) },
	{ id = "HospitalNoExit", objectId = "ExitSign", description = "The exit sign no longer says exit", apply = Kit.text({ "EXIT", "EXI", "NO EXIT", "STAY" }) },
	{ id = "HospitalChartCount", objectId = "Chart", description = "The ward chart is counting you",
		apply = Kit.text({ "WARD C\n\nPatients: 1\nDischarged: 0\nVisitors: 0", "WARD C\n\nPatients: 4\nDischarged: 0\nVisitors: 0", "WARD C\n\nPatients: YOU\nDischarged: 0\nVisitors: 0", "WARD C\n\nPatients: YOU\nDischarged: NEVER\nVisitors: HER" }, rgb(130, 10, 10)) },
}

local Hospital: RoomKit.RoomDef = {
	id = "Hospital",
	displayName = "WARD C",
	subtitle = "St. Aldric's Hospital",
	size = SIZE,
	entryX = 11,
	exitX = 4,
	mood = { Ambient = rgb(20, 25, 27), FogColor = rgb(18, 24, 26), Density = 0.24, Tint = rgb(226, 246, 244) },
	build = build,
	anomalies = anomalies,
	note = { title = "Admission form", at = V3(9, 0.1, -8),
		text = "Patient states she is a housekeeper at a motel on Route 9.\n\nPatient states she cannot stop cleaning.\n\nPatient states the guests keep changing the rooms, and she has to put them back.\n\nWe have no motel on Route 9." },
}

return Hospital
