--!strict
-- Walls, floors, trim and doorways, shared by rooms and corridors. Built at real-room
-- proportions (a player is about 5 studs tall): doors are 4 x 8, ceilings around 10.5.

local RoomKit = require(script.Parent.RoomKit)

local part = RoomKit.part

local Shell = {}

Shell.DOOR_WIDTH = 4
Shell.DOOR_HEIGHT = 8

export type Surface = { Color: Color3, Material: Enum.Material }
export type Style = {
	wall: Surface,
	wainscot: Surface?, -- lower panelling; leave out for a plain wall
	wainscotHeight: number?,
	trim: Surface,
	floor: Surface,
	ceiling: Surface,
	grime: number?, -- 0..1: how water-stained the place is
}

export type Opening = { at: number, width: number?, height: number? }

local function lighten(c: Color3, k: number): Color3
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

-- Builds a wall. `cf` sits on the floor at one end, X runs along the wall and -Z points
-- into the room. Openings are cut full depth, with a lintel above.
function Shell.wall(parent: Instance, cf: CFrame, length: number, height: number, style: Style, openings: { Opening }?)
	local spans: { { number } } = {}
	local cursor = 0
	local sorted: { Opening } = if openings then table.clone(openings) else {}
	table.sort(sorted, function(a: Opening, b: Opening)
		return a.at < b.at
	end)
	for _, o in sorted do
		local w, h = o.width or Shell.DOOR_WIDTH, o.height or Shell.DOOR_HEIGHT
		local left = o.at - w / 2
		if left > cursor + 0.05 then
			table.insert(spans, { cursor, left })
		end
		-- Lintel and the frame around the opening.
		part({ Name = "Lintel", Size = Vector3.new(w, height - h, 1), CFrame = cf * CFrame.new(o.at, (height + h) / 2, 0.5),
			Color = style.wall.Color, Material = style.wall.Material }, parent)
		for _, side in { -1, 1 } do
			part({ Name = "Jamb", Size = Vector3.new(0.35, h + 0.18, 1.3), CFrame = cf * CFrame.new(o.at + side * (w / 2 + 0.05), (h + 0.18) / 2, 0.5),
				Color = style.trim.Color, Material = style.trim.Material }, parent)
		end
		part({ Name = "Header", Size = Vector3.new(w + 0.8, 0.4, 1.36), CFrame = cf * CFrame.new(o.at, h + 0.2, 0.5),
			Color = style.trim.Color, Material = style.trim.Material }, parent)
		cursor = o.at + w / 2
	end
	if length > cursor + 0.05 then
		table.insert(spans, { cursor, length })
	end

	local wh = style.wainscotHeight or 3.4
	for _, span in spans do
		local w, mid = span[2] - span[1], (span[1] + span[2]) / 2
		part({ Name = "Wall", Size = Vector3.new(w, height, 1), CFrame = cf * CFrame.new(mid, height / 2, 0.5),
			Color = style.wall.Color, Material = style.wall.Material }, parent)
		if style.wainscot then
			part({ Name = "Wainscot", Size = Vector3.new(w, wh, 0.14), CFrame = cf * CFrame.new(mid, wh / 2, -0.07),
				Color = style.wainscot.Color, Material = style.wainscot.Material, CanCollide = false }, parent)
			part({ Name = "Rail", Size = Vector3.new(w, 0.2, 0.26), CFrame = cf * CFrame.new(mid, wh + 0.08, -0.13),
				Color = style.trim.Color, Material = style.trim.Material, CanCollide = false }, parent)
		end
		part({ Name = "Skirting", Size = Vector3.new(w, 0.55, 0.24), CFrame = cf * CFrame.new(mid, 0.275, -0.12),
			Color = style.trim.Color, Material = style.trim.Material, CanCollide = false }, parent)
		part({ Name = "Cornice", Size = Vector3.new(w, 0.32, 0.3), CFrame = cf * CFrame.new(mid, height - 0.16, -0.15),
			Color = style.trim.Color, Material = style.trim.Material, CanCollide = false }, parent)
	end
end

-- Old water damage: soft blotches made from Roblox's built-in smoke texture.
function Shell.stain(on: BasePart, face: Enum.NormalId, color: Color3?, transparency: number?)
	local decal = Instance.new("Decal")
	decal.Name = "Stain"
	decal.Texture = "rbxasset://textures/particles/smoke_main.dds"
	decal.Color3 = color or Color3.fromRGB(58, 40, 22)
	decal.Transparency = transparency or 0.35
	decal.Face = face
	decal.Parent = on
end

local function stainPanel(parent: Instance, cf: CFrame, size: Vector2, strength: number)
	local p = part({ Name = "StainPanel", Size = Vector3.new(size.X, size.Y, 0.05), CFrame = cf, Transparency = 1,
		CanCollide = false, CastShadow = false }, parent)
	Shell.stain(p, Enum.NormalId.Front, nil, 1 - strength)
end

-- A whole rectangular room centred on the origin, open at the entry (south) and exit (north).
function Shell.room(parent: Instance, size: Vector3, entryX: number?, exitX: number?, style: Style)
	local w, h, d = size.X, size.Y, size.Z
	part({ Name = "Floor", Size = Vector3.new(w + 2, 1, d + 2), Position = Vector3.new(0, -0.5, 0),
		Color = style.floor.Color, Material = style.floor.Material }, parent)
	part({ Name = "Ceiling", Size = Vector3.new(w + 2, 1, d + 2), Position = Vector3.new(0, h + 0.5, 0),
		Color = style.ceiling.Color, Material = style.ceiling.Material }, parent)

	Shell.wall(parent, CFrame.new(-w / 2, 0, d / 2), w, h, style, if entryX then { { at = entryX + w / 2 } } else nil)
	Shell.wall(parent, CFrame.new(w / 2, 0, -d / 2) * CFrame.Angles(0, math.pi, 0), w, h, style, if exitX then { { at = w / 2 - exitX } } else nil)
	Shell.wall(parent, CFrame.new(w / 2, 0, d / 2) * CFrame.Angles(0, math.pi / 2, 0), d, h, style)
	Shell.wall(parent, CFrame.new(-w / 2, 0, -d / 2) * CFrame.Angles(0, -math.pi / 2, 0), d, h, style)

	local grime = style.grime or 0
	if grime > 0 then
		-- Hand-placed fractions rather than random ones, so a room always looks the same.
		for _, s in { { -0.31, 0.22, 9 }, { 0.27, -0.3, 7 }, { 0.05, 0.36, 5 } } do
			stainPanel(parent, CFrame.new(s[1] * w, h - 0.03, s[2] * d) * CFrame.Angles(-math.pi / 2, 0, 0), Vector2.new(s[3], s[3] * 0.8), grime * 0.8)
		end
		stainPanel(parent, CFrame.new(-w / 2 + 0.05, h - 2.6, d * 0.2) * CFrame.Angles(0, -math.pi / 2, 0), Vector2.new(7, 5), grime * 0.7)
		stainPanel(parent, CFrame.new(w * 0.36, h - 2.2, -d / 2 + 0.05) * CFrame.Angles(0, math.pi, 0), Vector2.new(6, 4.4), grime * 0.7)
	end
end

-- A closed, purely decorative door set against a wall, with black nothing behind it.
-- `cf` sits on the floor at the middle of the door, -Z pointing into the room.
function Shell.falseDoor(parent: Instance, cf: CFrame, color: Color3?, number: string?)
	local trim = lighten(color or Color3.fromRGB(110, 80, 58), 0.7)
	for _, side in { -1, 1 } do
		part({ Name = "Jamb", Size = Vector3.new(0.35, 8.15, 0.4), CFrame = cf * CFrame.new(side * 2.1, 4.07, -0.15), Color = trim, Material = Enum.Material.Wood }, parent)
	end
	part({ Name = "Header", Size = Vector3.new(4.8, 0.4, 0.44), CFrame = cf * CFrame.new(0, 8.2, -0.17), Color = trim, Material = Enum.Material.Wood }, parent)
	RoomKit.mesh("DoorPanel", { CFrame = cf * CFrame.new(0, 3.95, -0.16), Color = color }, parent)
	RoomKit.mesh("DoorKnob", { CFrame = cf * CFrame.new(-1.5, 3.7, -0.27) * CFrame.Angles(0, math.pi, 0), CanCollide = false }, parent)
	if number then
		local plate = part({ Name = "Number", Size = Vector3.new(0.8, 0.6, 0.06), CFrame = cf * CFrame.new(0, 6.0, -0.4),
			Color = Color3.fromRGB(190, 155, 84), Material = Enum.Material.Metal, CanCollide = false }, parent)
		RoomKit.sign(plate, { Text = number, Font = Enum.Font.Antique, Color = Color3.fromRGB(32, 22, 14) })
	end
end

return Shell
