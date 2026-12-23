--!strict
-- The boiler room, under everything. Whatever keeps the motel warm lives here.

local RoomKit = require(script.Parent.Parent.RoomKit)
local Kit = require(script.Parent.Parent.AnomalyKit)
local Props = require(script.Parent.Parent.Props)
local Shell = require(script.Parent.Parent.Shell)

local part, mesh, object = RoomKit.part, RoomKit.mesh, RoomKit.object
local rgb = Color3.fromRGB
local M = Enum.Material
local V3 = Vector3.new

local SIZE = V3(34, 12.5, 28)
local W, H, D = SIZE.X / 2, SIZE.Y, SIZE.Z / 2

local STYLE: Shell.Style = {
	wall = { Color = rgb(112, 74, 60), Material = M.Brick },
	trim = { Color = rgb(58, 52, 48), Material = M.Concrete },
	floor = { Color = rgb(88, 84, 80), Material = M.Concrete },
	ceiling = { Color = rgb(70, 66, 62), Material = M.Concrete },
	grime = 0.8,
}

local function build(shell: Instance, objects: Instance)
	Shell.room(shell, SIZE, 8, -11, STYLE)
	Props.bulb(shell, 7, H, 4, 3.4, { Color = rgb(255, 170, 90), Brightness = 0.85 })
	Props.bulb(shell, -10, H, -8, 3.4, { Color = rgb(255, 170, 90), Brightness = 0.6, Shadows = false })
	mesh("PipeRun", { CFrame = Props.south(8, 10.6, -D + 0.6), CanCollide = false }, shell)
	mesh("PipeRun", { CFrame = Props.west(W - 0.6, 10.2, 2), CanCollide = false }, shell)
	for _, c in { V3(14, 1.2, 11.6), V3(14.4, 3.4, 11.8), V3(11.4, 1.2, 12.2) } do
		part({ Name = "Crate", Size = V3(2.4, 2.4 - (c.Y - 1.2) * 0.3, 2.4), CFrame = CFrame.new(c) * CFrame.Angles(0, c.X * 0.7, 0), Color = rgb(126, 94, 62), Material = M.WoodPlanks }, shell)
	end

	object("Boiler", objects, function(m)
		mesh("Boiler", { Name = "Tank", CFrame = Props.south(1, 0, -D + 3.6) }, m)
	end)

	object("Furnace", objects, function(m)
		local cf = Props.east(-W, 0, 3)
		part({ Name = "Body", Size = V3(6, 6, 2.6), CFrame = cf * CFrame.new(0, 3, -1.3), Color = rgb(48, 44, 42), Material = M.CorrodedMetal }, m)
		local fire = part({ Name = "Fire", Size = V3(3, 1.7, 0.1), CFrame = cf * CFrame.new(0, 2.2, -2.64), Color = rgb(255, 110, 30), Material = M.Neon, CanCollide = false }, m)
		RoomKit.pointLight(fire, { Range = 20, Brightness = 2, Color = rgb(255, 120, 40), Shadows = true }, "Glow")
		for i = -3, 3 do
			part({ Name = "Bar", Size = V3(0.12, 1.9, 0.12), CFrame = cf * CFrame.new(i * 0.45, 2.2, -2.75), Color = rgb(24, 22, 22), Material = M.Metal, CanCollide = false }, m)
		end
	end)

	object("Valve", objects, function(m)
		mesh("ValveWheel", { Name = "Wheel", CFrame = Props.west(W - 1, 4.4, -3), CanCollide = false }, m)
		part({ Name = "Pipe", Shape = Enum.PartType.Cylinder, Size = V3(9.4, 0.6, 0.6), CFrame = CFrame.new(W - 0.5, 4.7, -3) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(112, 82, 66), Material = M.CorrodedMetal, CanCollide = false }, m)
	end)

	object("Gauge", objects, function(m)
		local cf = Props.south(6.4, 5.8, -D + 0.4)
		part({ Name = "Dial", Shape = Enum.PartType.Cylinder, Size = V3(0.05, 1.36, 1.36), CFrame = cf * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(228, 222, 204), CanCollide = false }, m)
		mesh("GaugeBody", { Name = "Rim", CFrame = cf * CFrame.new(0, 0, -0.02), CanCollide = false }, m)
		part({ Name = "Red", Size = V3(0.5, 0.12, 0.03), CFrame = cf * CFrame.new(-0.42, 0.2, -0.05) * CFrame.Angles(0, 0, 1), Color = rgb(190, 30, 24), CanCollide = false }, m)
		part({ Name = "Needle", Size = V3(0.06, 0.6, 0.03), CFrame = cf * CFrame.Angles(0, 0, math.rad(-60)) * CFrame.new(0, 0.24, -0.08), Color = rgb(20, 18, 18), CanCollide = false }, m)
	end, "Pressure Gauge")

	object("Statue", objects, function(m)
		mesh("SheetFigure", { Name = "Sheet", CFrame = CFrame.new(-13.6, 0, 10.6) * CFrame.Angles(0, math.rad(-140), 0), CanCollide = false }, m)
	end, "Covered Statue")

	object("Toolboard", objects, function(m)
		part({ Name = "Board", Size = V3(6, 3.6, 0.12), CFrame = Props.west(W - 0.08, 6.6, 7), Color = rgb(120, 92, 62), Material = M.WoodPlanks, CanCollide = false }, m)
		local cf = Props.west(W - 0.2, 6.6, 7)
		for i = 0, 4 do
			local x = -2.2 + i * 1.1
			part({ Name = "Tool", Size = V3(0.14, 1.6, 0.14), CFrame = cf * CFrame.new(x, 0, 0), Color = rgb(96, 60, 40), Material = M.Wood, CanCollide = false }, m)
			part({ Name = "Tool", Size = V3(0.7, 0.35, 0.2), CFrame = cf * CFrame.new(x, 0.9, 0), Color = rgb(150, 154, 156), Material = M.Metal, CanCollide = false }, m)
		end
	end, "Tool Board")

	object("Warning", objects, function(m)
		local board = part({ Name = "Board", Size = V3(3.4, 2.4, 0.08), CFrame = Props.south(-4.6, 6.4, -D + 0.06), Color = rgb(214, 170, 40), Material = M.Metal, CanCollide = false }, m)
		RoomKit.sign(board, { Text = "DANGER\nHIGH\nPRESSURE", Font = Enum.Font.GothamBlack, Color = rgb(24, 20, 16) })
	end, "Warning Sign")

	object("Chair", objects, function(m)
		mesh("Chair", { Name = "Seat", CFrame = CFrame.new(-8.6, 0, 9) * CFrame.Angles(0, math.rad(-60), 0) }, m)
	end)

	object("Bucket", objects, function(m)
		part({ Name = "Bucket", Shape = Enum.PartType.Cylinder, Size = V3(1.5, 1.3, 1.3), CFrame = CFrame.new(3.6, 0.75, 6.4) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(126, 132, 134), Material = M.Metal, CanCollide = false }, m)
		part({ Name = "Liquid", Shape = Enum.PartType.Cylinder, Size = V3(0.06, 1.16, 1.16), CFrame = CFrame.new(3.6, 1.5, 6.4) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(40, 52, 54), Material = M.Glass, CanCollide = false }, m)
		part({ Name = "Spill", Shape = Enum.PartType.Cylinder, Size = V3(0.04, 3, 3), CFrame = CFrame.new(3.6, 0.03, 6.4) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(60, 6, 6), Material = M.Glass, Transparency = 1, CanCollide = false }, m)
	end)
end

local anomalies: { RoomKit.Anomaly } = {
	{ id = "BoilerSwelling", objectId = "Boiler", description = "The boiler is swelling", apply = Kit.scale({ 1.08, 1.34 }, V3(1, 0, -10.4)) },
	{ id = "BoilerRedHot", objectId = "Boiler", description = "The boiler is glowing red", apply = Kit.tint(rgb(255, 40, 14), { 0.3, 0.95 }) },
	{ id = "FurnaceBlue", objectId = "Furnace", description = "The furnace is burning blue", apply = Kit.all(Kit.tint(rgb(40, 110, 255), { 0.45, 1 }, { "Fire" }), Kit.light({ Color = rgb(50, 120, 255) })) },
	{ id = "FurnaceOut", objectId = "Furnace", description = "The furnace is going out", apply = Kit.all(Kit.tint(rgb(20, 8, 4), { 0.4, 1 }, { "Fire" }), Kit.light({ Brightness = { 0.5, 0 } })) },
	{ id = "ValveTurning", objectId = "Valve", description = "The valve is turning by itself", apply = Kit.turn(V3(1, 0, 0), { 25, 700 }, V3(16, 4.4, -3), { "Wheel" }) },
	{ id = "ValveBlack", objectId = "Valve", description = "The valve wheel has turned black", apply = Kit.tint(rgb(10, 10, 10), { 0.45, 1 }, { "Wheel" }) },
	{ id = "GaugeRising", objectId = "Gauge", description = "The pressure gauge is in the red", apply = Kit.turn(V3(0, 0, 1), { -40, -150 }, V3(6.4, 5.8, -13.6), { "Needle" }) },
	{ id = "GaugeBloody", objectId = "Gauge", description = "The gauge face is filling with red", apply = Kit.tint(rgb(130, 8, 8), { 0.35, 1 }, { "Dial" }) },
	{ id = "StatueCloser", objectId = "Statue", description = "The covered statue is getting closer", apply = Kit.move(V3(1.2, 0, -0.8), V3(11, 0, -7)) },
	{ id = "StatueTaller", objectId = "Statue", description = "The covered statue is growing taller", apply = Kit.stretch(V3(0, 1, 0), { 1.1, 1.9 }, V3(0, 0, 0)) },
	{ id = "ToolsFloat", objectId = "Toolboard", description = "The tools are pointing at you", apply = Kit.move(V3(-0.6, 0, 0), V3(-6, -1.2, 0), { "Tool" }) },
	{ id = "WarningChanged", objectId = "Warning", description = "The warning sign has changed", apply = Kit.text({ "DANGER\nHIGHER\nPRESSURE", "DANGER\nBEHIND\nYOU", "SHE\nIS BEHIND\nYOU", "RUN" }, rgb(150, 0, 0)) },
	{ id = "BoilerChair", objectId = "Chair", description = "The chair is hanging in the air", apply = Kit.move(V3(0, 0.5, 0), V3(0, 6, 0)) },
	{ id = "BucketSpill", objectId = "Bucket", description = "Something red is spreading from the bucket", apply = Kit.all(Kit.reveal({ 0.6, 1 }, { "Spill" }), Kit.scale({ 0.7, 3.4 }, V3(3.6, 0.03, 6.4), { "Spill" })) },
}

local Boiler: RoomKit.RoomDef = {
	id = "Boiler",
	displayName = "BOILER ROOM",
	subtitle = "Sublevel 1",
	size = SIZE,
	entryX = 8,
	exitX = -11,
	mood = { Ambient = rgb(24, 16, 12), FogColor = rgb(34, 18, 10), Density = 0.34, Tint = rgb(255, 224, 196) },
	build = build,
	anomalies = anomalies,
	note = { title = "Maintenance ticket #0006", at = V3(-7, 0.1, 6),
		text = "Guest in 6 says the heating is breathing.\n\nChecked boiler. Boiler is fine.\n\nChecked the thing behind the boiler.\n\nClosing ticket. Please do not reopen this ticket. Please do not reopen it." },
}

return Boiler
