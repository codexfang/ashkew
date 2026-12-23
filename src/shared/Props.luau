--!strict
-- Small sets of parts that several rooms share: light fittings, pictures, clocks, windows.

local RoomKit = require(script.Parent.RoomKit)

local part, mesh = RoomKit.part, RoomKit.mesh
local rgb = Color3.fromRGB
local M = Enum.Material

local Props = {}

-- Compass helpers: a CFrame at (x, y, z) whose front (-Z) faces the given way.
function Props.north(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end
function Props.south(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.pi, 0)
end
function Props.west(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0)
end
function Props.east(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, -math.pi / 2, 0)
end

export type CeilingProps = { Color: Color3?, Brightness: number?, Range: number?, Shadows: boolean? }

-- Frosted glass dome. Named CeilingLight so the atmosphere can make it flicker.
function Props.dome(shell: Instance, x: number, y: number, z: number, props: CeilingProps?)
	local p: CeilingProps = props or {}
	local color = p.Color or rgb(255, 214, 160)
	part({ Name = "DomePlate", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 2.1, 2.1), CFrame = CFrame.new(x, y - 0.08, z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = rgb(150, 120, 66), Material = M.Metal, CanCollide = false }, shell)
	local glass = part({ Name = "CeilingLight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.34, 1.7, 1.7), CFrame = CFrame.new(x, y - 0.32, z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color:Lerp(Color3.new(0, 0, 0), 0.28), Material = M.Neon, CanCollide = false, CastShadow = false }, shell)
	RoomKit.pointLight(glass, { Range = p.Range or 26, Brightness = (p.Brightness or 0.8) * 0.8, Color = color, Shadows = p.Shadows ~= false })
end

-- Fluorescent batten.
function Props.tube(shell: Instance, cf: CFrame, props: CeilingProps?)
	local p: CeilingProps = props or {}
	local color = p.Color or rgb(206, 232, 236)
	part({ Name = "TubeCase", Size = Vector3.new(5.4, 0.22, 0.9), CFrame = cf * CFrame.new(0, -0.11, 0), Color = rgb(196, 198, 192), Material = M.Metal, CanCollide = false }, shell)
	for _, z in { -0.2, 0.2 } do
		local glass = part({ Name = "CeilingLight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 0.17, 0.17), CFrame = cf * CFrame.new(0, -0.3, z),
			Color = color:Lerp(Color3.new(0, 0, 0), 0.28), Material = M.Neon, CanCollide = false, CastShadow = false }, shell)
		if z > 0 then
			RoomKit.pointLight(glass, { Range = p.Range or 24, Brightness = p.Brightness or 0.75, Color = color, Shadows = p.Shadows ~= false })
		end
	end
end

-- Bare bulb on a flex.
function Props.bulb(parent: Instance, x: number, top: number, z: number, drop: number, props: CeilingProps?, name: string?)
	local p: CeilingProps = props or {}
	local color = p.Color or rgb(255, 190, 110)
	local glass = part({ Name = name or "CeilingLight", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Position = Vector3.new(x, top - drop, z),
		Color = color:Lerp(Color3.new(0, 0, 0), 0.28), Material = M.Neon, CanCollide = false, CastShadow = false }, parent)
	RoomKit.pointLight(glass, { Range = p.Range or 20, Brightness = p.Brightness or 0.9, Color = color, Shadows = p.Shadows ~= false }, "Glow")
	part({ Name = "Socket", Size = Vector3.new(0.24, 0.34, 0.24), Position = Vector3.new(x, top - drop + 0.36, z), Color = rgb(24, 22, 22), CanCollide = false }, parent)
	part({ Name = "Flex", Size = Vector3.new(0.05, drop - 0.45, 0.05), Position = Vector3.new(x, top - (drop - 0.45) / 2, z), Color = rgb(18, 18, 18), CanCollide = false }, parent)
end

-- A framed night landscape. The parts are named so anomalies can reach into the scene:
-- "Figure" is normally invisible, "House" has one lit window.
function Props.painting(m: Model, cf: CFrame)
	local function layer(name: string, size: Vector3, at: Vector3, color: Color3, props: { [string]: any }?)
		local p: any = { Name = name, Size = size, CFrame = cf * CFrame.new(at), Color = color, CanCollide = false, CastShadow = false }
		for k, v in props or {} do
			p[k] = v
		end
		part(p, m)
	end
	mesh("PictureFrame", { Name = "Frame", CFrame = cf, CanCollide = false }, m)
	layer("Canvas", Vector3.new(4, 2.8, 0.06), Vector3.new(0, 0, 0.08), rgb(44, 58, 84))
	layer("Moon", Vector3.new(0.05, 0.5, 0.5), Vector3.new(1.2, 0.8, 0.03), rgb(236, 230, 200), { Shape = Enum.PartType.Cylinder, CFrame = cf * CFrame.new(1.2, 0.8, 0.03) * CFrame.Angles(0, math.pi / 2, 0) })
	layer("Hills", Vector3.new(4, 1.1, 0.05), Vector3.new(0, -0.85, 0.02), rgb(30, 42, 38))
	layer("Field", Vector3.new(4, 0.6, 0.05), Vector3.new(0, -1.1, -0.01), rgb(62, 66, 40))
	layer("House", Vector3.new(0.8, 0.5, 0.05), Vector3.new(-1, -0.3, -0.02), rgb(22, 20, 24))
	layer("Window", Vector3.new(0.12, 0.14, 0.05), Vector3.new(-1.1, -0.28, -0.05), rgb(255, 206, 110), { Material = M.Neon })
	layer("Figure", Vector3.new(0.12, 0.44, 0.05), Vector3.new(0.35, -0.72, -0.06), rgb(8, 8, 10), { Transparency = 1 })
	layer("FigureHead", Vector3.new(0.05, 0.12, 0.12), Vector3.new(0.35, -0.46, -0.06), rgb(214, 204, 190), { Transparency = 1 })
end

-- Wall clock; the hands are parts so they can turn. `hour` may be fractional.
function Props.clock(m: Model, cf: CFrame, hour: number)
	part({ Name = "Face", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 1.95, 1.95), CFrame = cf * CFrame.new(0, 0, -0.03) * CFrame.Angles(0, math.pi / 2, 0),
		Color = rgb(226, 216, 190), CanCollide = false }, m)
	mesh("ClockBody", { Name = "Rim", CFrame = cf, CanCollide = false }, m)
	for i = 0, 11 do
		local a = math.rad(i * 30)
		part({ Name = "Tick", Size = Vector3.new(if i % 3 == 0 then 0.09 else 0.05, 0.2, 0.03), CFrame = cf * CFrame.Angles(0, 0, -a) * CFrame.new(0, 0.78, -0.07),
			Color = rgb(30, 24, 20), CanCollide = false, CastShadow = false }, m)
	end
	local function hand(name: string, length: number, width: number, degrees: number, z: number)
		part({ Name = name, Size = Vector3.new(width, length, 0.03), CFrame = cf * CFrame.Angles(0, 0, math.rad(degrees)) * CFrame.new(0, length / 2 - 0.08, z),
			Color = rgb(18, 16, 16), CanCollide = false, CastShadow = false }, m)
	end
	-- Seen from the front, +X is to the viewer's left, so positive angles run clockwise.
	hand("HourHand", 0.5, 0.09, hour % 12 * 30, -0.09)
	hand("MinuteHand", 0.76, 0.06, hour % 1 * 360, -0.12)
end

-- Rain-streaked window with curtains. "Watcher" is a figure outside, normally invisible.
function Props.window(m: Model, cf: CFrame, curtain: Color3)
	part({ Name = "Pane", Size = Vector3.new(5, 4, 0.08), CFrame = cf * CFrame.new(0, 0, -0.02), Color = rgb(34, 48, 70), Material = M.Glass, Transparency = 0.1, Reflectance = 0.12 }, m)
	local glow = part({ Name = "Night", Size = Vector3.new(4.9, 3.9, 0.04), CFrame = cf * CFrame.new(0, 0, 0.04), Color = rgb(40, 58, 92), Material = M.Neon, Transparency = 0.55, CanCollide = false }, m)
	RoomKit.surfaceLight(glow, { Range = 12, Brightness = 0.7, Color = rgb(110, 146, 220), Angle = 100, Face = Enum.NormalId.Front }, "Moonlight")
	for _, x in { -2.5, 0, 2.5 } do
		part({ Name = "Frame", Size = Vector3.new(0.2, 4.2, 0.2), CFrame = cf * CFrame.new(x, 0, -0.08), Color = rgb(196, 188, 170), Material = M.Wood, CanCollide = false }, m)
	end
	for _, y in { -2, 0.3, 2 } do
		part({ Name = "Frame", Size = Vector3.new(5.2, 0.2, 0.2), CFrame = cf * CFrame.new(0, y, -0.08), Color = rgb(196, 188, 170), Material = M.Wood, CanCollide = false }, m)
	end
	part({ Name = "Rod", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7.6, 0.14, 0.14), CFrame = cf * CFrame.new(0, 2.5, -0.4), Color = rgb(150, 120, 66), Material = M.Metal, CanCollide = false }, m)
	for side = -1, 1, 2 do
		for i = 0, 4 do
			part({ Name = if side < 0 then "CurtainL" else "CurtainR", Size = Vector3.new(0.34, 5.2, 0.16 + 0.12 * (i % 2)),
				CFrame = cf * CFrame.new(side * (2.4 + i * 0.3), -0.15, -0.38 - 0.06 * (i % 2)), Color = curtain, Material = M.Plaster, CanCollide = false }, m)
		end
	end
	part({ Name = "Watcher", Size = Vector3.new(1.3, 2.4, 0.04), CFrame = cf * CFrame.new(-1.2, -0.8, -0.07), Color = rgb(6, 6, 8), Transparency = 1, CanCollide = false, CastShadow = false }, m)
	part({ Name = "Watcher", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = cf * CFrame.new(-1.2, 0.75, 0.38), Color = rgb(206, 196, 182), Transparency = 1, CanCollide = false, CastShadow = false }, m)
end

-- Low flat clutter that makes a floor look lived on.
function Props.rug(shell: Instance, cf: CFrame, size: Vector2, color: Color3, border: Color3)
	part({ Name = "Rug", Size = Vector3.new(size.X, 0.08, size.Y), CFrame = cf * CFrame.new(0, 0.04, 0), Color = border, Material = M.Carpet, CanCollide = false }, shell)
	part({ Name = "RugInner", Size = Vector3.new(size.X - 1, 0.1, size.Y - 1), CFrame = cf * CFrame.new(0, 0.05, 0), Color = color, Material = M.Carpet, CanCollide = false }, shell)
end

return Props
