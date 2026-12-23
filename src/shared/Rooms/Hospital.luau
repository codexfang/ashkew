--!strict
-- Room: a patient room in a closed hospital ward. Cold fluorescent light, too quiet.

local RoomKit = require(script.Parent.Parent.RoomKit)

local part = RoomKit.part
local object = RoomKit.object

local METAL = Color3.fromRGB(165, 170, 175)
local MONITOR_GREEN = Color3.fromRGB(40, 210, 100)

local function build(shell: Folder, objects: Folder)
	local wall = Color3.fromRGB(172, 192, 182) -- institutional mint

	part({ Name = "Floor", Size = Vector3.new(36, 1, 24), Position = Vector3.new(0, -0.5, 0),
		Color = Color3.fromRGB(185, 190, 185), Material = Enum.Material.Marble }, shell)
	part({ Name = "Ceiling", Size = Vector3.new(38, 1, 26), Position = Vector3.new(0, 12.5, 0),
		Color = Color3.fromRGB(215, 215, 210) }, shell)
	part({ Name = "WallNorth", Size = Vector3.new(38, 12, 1), Position = Vector3.new(0, 6, -12.5), Color = wall }, shell)
	part({ Name = "WallSouth", Size = Vector3.new(38, 12, 1), Position = Vector3.new(0, 6, 12.5), Color = wall }, shell)
	part({ Name = "WallWest", Size = Vector3.new(1, 12, 24), Position = Vector3.new(-18.5, 6, 0), Color = wall }, shell)
	part({ Name = "WallEast", Size = Vector3.new(1, 12, 24), Position = Vector3.new(18.5, 6, 0), Color = wall }, shell)

	-- Two long fluorescent tubes. Both are named CeilingLight so the atmosphere flickers both.
	for _, x in { -8, 8 } do
		local tube = part({ Name = "CeilingLight", Size = Vector3.new(6, 0.3, 1.5), Position = Vector3.new(x, 11.85, 0),
			Color = Color3.fromRGB(220, 240, 255), Material = Enum.Material.Neon }, shell)
		RoomKit.pointLight(tube, { Range = 24, Brightness = 0.7, Color = Color3.fromRGB(200, 225, 255), Shadows = true })
	end

	object("Bed", objects, function(m)
		part({ Name = "Base", Size = Vector3.new(5, 0.5, 10), Position = Vector3.new(-12, 2, -5), Color = METAL,
			Material = Enum.Material.Metal }, m)
		part({ Name = "Mattress", Size = Vector3.new(5, 0.8, 10), Position = Vector3.new(-12, 2.65, -5),
			Color = Color3.fromRGB(215, 225, 235), Material = Enum.Material.Fabric }, m)
		part({ Name = "Pillow", Size = Vector3.new(3.5, 0.5, 1.6), Position = Vector3.new(-12, 3.3, -9),
			Color = Color3.fromRGB(240, 242, 245), Material = Enum.Material.Fabric }, m)
		part({ Name = "Headboard", Size = Vector3.new(5, 3, 0.4), Position = Vector3.new(-12, 3, -10.2), Color = METAL,
			Material = Enum.Material.Metal }, m)
		part({ Name = "RailLeft", Size = Vector3.new(0.2, 0.8, 6), Position = Vector3.new(-14.6, 3.3, -5), Color = METAL,
			Material = Enum.Material.Metal }, m)
		part({ Name = "RailRight", Size = Vector3.new(0.2, 0.8, 6), Position = Vector3.new(-9.4, 3.3, -5), Color = METAL,
			Material = Enum.Material.Metal }, m)
		for i, offset in { Vector3.new(-2.2, 0, -4.6), Vector3.new(2.2, 0, -4.6), Vector3.new(-2.2, 0, 4.6), Vector3.new(2.2, 0, 4.6) } do
			part({ Name = "Leg" .. i, Size = Vector3.new(0.3, 1.75, 0.3), Position = Vector3.new(-12, 0.875, -5) + offset,
				Color = METAL, Material = Enum.Material.Metal }, m)
		end
		-- A body-shaped lump under the sheet. Invisible unless an anomaly reveals it.
		part({ Name = "Lump", Size = Vector3.new(2, 1, 6), Position = Vector3.new(-12, 3.5, -4.5),
			Color = Color3.fromRGB(215, 225, 235), Material = Enum.Material.Fabric, Transparency = 1, CanCollide = false }, m)
	end)

	object("IVStand", objects, function(m)
		part({ Name = "Base", Size = Vector3.new(2, 0.2, 2), Position = Vector3.new(-8, 0.1, -9), Color = METAL,
			Material = Enum.Material.Metal }, m)
		part({ Name = "Pole", Size = Vector3.new(0.2, 7, 0.2), Position = Vector3.new(-8, 3.6, -9), Color = METAL,
			Material = Enum.Material.Metal }, m)
		part({ Name = "Hook", Size = Vector3.new(1.2, 0.1, 0.1), Position = Vector3.new(-8, 7.1, -9), Color = METAL,
			Material = Enum.Material.Metal }, m)
		part({ Name = "Bag", Size = Vector3.new(0.8, 1.2, 0.3), Position = Vector3.new(-8, 6.4, -9),
			Color = Color3.fromRGB(235, 235, 200), Material = Enum.Material.Glass, Transparency = 0.3 }, m)
	end)

	object("Monitor", objects, function(m)
		part({ Name = "Cart", Size = Vector3.new(2, 3, 2), Position = Vector3.new(-16, 1.5, 2), Color = Color3.fromRGB(120, 125, 130),
			Material = Enum.Material.Metal }, m)
		part({ Name = "Body", Size = Vector3.new(1.2, 1.6, 2.2), Position = Vector3.new(-16, 3.8, 2), Color = Color3.fromRGB(50, 52, 55) }, m)
		local display = part({ Name = "Display", Size = Vector3.new(0.05, 1.2, 1.8), Position = Vector3.new(-15.37, 3.8, 2),
			Color = MONITOR_GREEN, Material = Enum.Material.Neon }, m)
		RoomKit.pointLight(display, { Range = 6, Brightness = 0.8, Color = MONITOR_GREEN }, "Glow")
	end)

	object("Curtain", objects, function(m)
		-- Built first so the cloth is the pivot. Bunched against the north wall by default.
		part({ Name = "Cloth", Size = Vector3.new(0.3, 9, 4), Position = Vector3.new(-6, 6.5, -10),
			Color = Color3.fromRGB(150, 180, 200), Material = Enum.Material.Fabric }, m)
		part({ Name = "Rail", Size = Vector3.new(0.2, 0.2, 11), Position = Vector3.new(-6, 11.3, -6.5), Color = METAL,
			Material = Enum.Material.Metal }, m)
	end)

	object("Wheelchair", objects, function(m)
		part({ Name = "Seat", Size = Vector3.new(2.6, 0.3, 2.6), Position = Vector3.new(10, 2, 6),
			Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Fabric }, m)
		part({ Name = "Back", Size = Vector3.new(2.6, 2.6, 0.3), Position = Vector3.new(10, 3.3, 7.2),
			Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Fabric }, m)
		for _, x in { 8.55, 11.45 } do
			part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3, 3), Position = Vector3.new(x, 1.5, 6.2),
				Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Rubber }, m)
		end
		for _, x in { 8.9, 11.1 } do
			part({ Name = "Caster", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Position = Vector3.new(x, 0.3, 4.9),
				Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Rubber }, m)
		end
	end)

	object("Cabinet", objects, function(m)
		part({ Name = "Body", Size = Vector3.new(1.2, 4, 5), Position = Vector3.new(17.4, 6, -6), Color = Color3.fromRGB(235, 235, 232) }, m)
		part({ Name = "CabinetDoor", Size = Vector3.new(0.1, 3.8, 4.8), Position = Vector3.new(16.75, 6, -6),
			Color = Color3.fromRGB(245, 245, 242) }, m)
		part({ Name = "CrossV", Size = Vector3.new(0.1, 1.6, 0.5), Position = Vector3.new(16.68, 6.4, -6),
			Color = Color3.fromRGB(200, 30, 30) }, m)
		part({ Name = "CrossH", Size = Vector3.new(0.1, 0.5, 1.6), Position = Vector3.new(16.68, 6.4, -6),
			Color = Color3.fromRGB(200, 30, 30) }, m)
	end)

	object("Door", objects, function(m)
		part({ Name = "Panel", Size = Vector3.new(5, 9, 0.4), Position = Vector3.new(-4, 4.5, 11.8),
			Color = Color3.fromRGB(150, 160, 165) }, m)
		part({ Name = "Window", Size = Vector3.new(1.5, 2, 0.1), Position = Vector3.new(-4, 6.5, 11.55),
			Color = Color3.fromRGB(160, 190, 200), Material = Enum.Material.Glass, Transparency = 0.5 }, m)
		part({ Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Position = Vector3.new(-6, 4.5, 11.5),
			Color = METAL, Material = Enum.Material.Metal }, m)
	end)

	object("ExitSign", objects, function(m)
		part({ Name = "Box", Size = Vector3.new(2.4, 0.8, 0.3), Position = Vector3.new(-4, 10.2, 11.85), Color = Color3.fromRGB(30, 30, 30) }, m)
		local glow = part({ Name = "Face", Size = Vector3.new(2, 0.5, 0.05), Position = Vector3.new(-4, 10.2, 11.68),
			Color = Color3.fromRGB(255, 40, 40), Material = Enum.Material.Neon }, m)
		RoomKit.pointLight(glow, { Range = 8, Brightness = 0.8, Color = Color3.fromRGB(255, 40, 40) }, "Glow")
	end)
end

local function findPart(model: Model, name: string): BasePart?
	return model:FindFirstChild(name) :: BasePart?
end

local anomalies: { RoomKit.Anomaly } = {
	{
		id = "HospitalFlatline",
		objectId = "Monitor",
		description = "The heart monitor is flatlining red",
		apply = function(model, intensity)
			local display = findPart(model, "Display")
			if not display then
				return
			end
			local red = Color3.fromRGB(230, 25, 25)
			display.Color = display.Color:Lerp(red, 0.4 + 0.6 * intensity)
			local glow = display:FindFirstChild("Glow") :: PointLight?
			if glow then
				glow.Color = glow.Color:Lerp(red, 0.4 + 0.6 * intensity)
				glow.Brightness = 0.8 + 2.5 * intensity
			end
		end,
	},
	{
		id = "HospitalMonitorOff",
		objectId = "Monitor",
		description = "The heart monitor has gone dark",
		apply = function(model, intensity)
			local display = findPart(model, "Display")
			if not display then
				return
			end
			local dark = 0.45 + 0.55 * intensity
			display.Color = display.Color:Lerp(Color3.fromRGB(10, 20, 12), dark)
			local glow = display:FindFirstChild("Glow") :: PointLight?
			if glow then
				glow.Brightness = glow.Brightness * (1 - dark)
			end
		end,
	},
	{
		id = "HospitalBloodBag",
		objectId = "IVStand",
		description = "The IV bag is filling with blood",
		apply = function(model, intensity)
			local bag = findPart(model, "Bag")
			if bag then
				bag.Color = bag.Color:Lerp(Color3.fromRGB(120, 8, 8), 0.4 + 0.6 * intensity)
				bag.Transparency = 0.3 * (1 - intensity)
			end
		end,
	},
	{
		id = "HospitalIVLeaning",
		objectId = "IVStand",
		description = "The IV stand is leaning",
		apply = function(model, intensity)
			-- Pivot is the base on the floor, so it tips over from the bottom.
			model:PivotTo(model:GetPivot() * CFrame.Angles(0, 0, math.rad(8 + 27 * intensity)))
		end,
	},
	{
		id = "HospitalCurtainDrawn",
		objectId = "Curtain",
		description = "The curtain has been pulled across",
		apply = function(model, intensity)
			local cloth = findPart(model, "Cloth")
			if not cloth then
				return
			end
			-- Stretch from the north wall toward the room, keeping the wall end fixed.
			local length = 6 + 5 * intensity
			cloth.Size = Vector3.new(cloth.Size.X, cloth.Size.Y, length)
			cloth.Position = Vector3.new(cloth.Position.X, cloth.Position.Y, -12 + length / 2)
		end,
	},
	{
		id = "HospitalBedOccupied",
		objectId = "Bed",
		description = "Someone is lying in the bed",
		apply = function(model, intensity)
			local lump = findPart(model, "Lump")
			if lump then
				lump.Transparency = 0.6 * (1 - intensity)
			end
		end,
	},
	{
		id = "HospitalRailsDown",
		objectId = "Bed",
		description = "The bed rails are down",
		apply = function(model, intensity)
			local drop = 0.4 + 1.2 * intensity
			for _, name in { "RailLeft", "RailRight" } do
				local rail = findPart(model, name)
				if rail then
					rail.Position -= Vector3.new(0, drop, 0)
				end
			end
		end,
	},
	{
		id = "HospitalWheelchairMoved",
		objectId = "Wheelchair",
		description = "The wheelchair has rolled toward the bed",
		apply = function(model, intensity)
			model:PivotTo(model:GetPivot() + Vector3.new(-3 - 9 * intensity, 0, -2 - 4 * intensity))
		end,
	},
	{
		id = "HospitalWheelchairTurned",
		objectId = "Wheelchair",
		description = "The wheelchair is turning around",
		apply = function(model, intensity)
			model:PivotTo(model:GetPivot() * CFrame.Angles(0, math.rad(45 + 135 * intensity), 0))
		end,
	},
	{
		id = "HospitalCabinetOpen",
		objectId = "Cabinet",
		description = "The medicine cabinet is open",
		apply = function(model, intensity)
			-- Swing the door (and its red cross) out into the room around its south edge.
			local hinge = CFrame.new(16.75, 6, -3.6)
			local swing = hinge * CFrame.Angles(0, math.rad(25 + 80 * intensity), 0) * hinge:Inverse()
			for _, name in { "CabinetDoor", "CrossV", "CrossH" } do
				local p = findPart(model, name)
				if p then
					p.CFrame = swing * p.CFrame
				end
			end
		end,
	},
	{
		id = "HospitalWindowDark",
		objectId = "Door",
		description = "Something is pressed against the door window",
		apply = function(model, intensity)
			local window = findPart(model, "Window")
			if window then
				window.Color = window.Color:Lerp(Color3.fromRGB(8, 8, 10), 0.5 + 0.5 * intensity)
				window.Transparency = 0.5 * (1 - intensity)
			end
		end,
	},
	{
		id = "HospitalExitSignOff",
		objectId = "ExitSign",
		description = "The exit sign has gone out",
		apply = function(model, intensity)
			local face = findPart(model, "Face")
			if not face then
				return
			end
			local off = 0.45 + 0.55 * intensity
			face.Color = face.Color:Lerp(Color3.fromRGB(40, 12, 12), off)
			local glow = face:FindFirstChild("Glow") :: PointLight?
			if glow then
				glow.Brightness = glow.Brightness * (1 - off)
			end
		end,
	},
}

local Hospital: RoomKit.RoomDef = {
	id = "Hospital",
	displayName = "Ward C, St. Aldric's Hospital",
	spawnPosition = Vector3.new(4, 0.05, 4),
	mood = {
		ClockTime = 2,
		Brightness = 0.4,
		Ambient = Color3.fromRGB(25, 30, 35),
		OutdoorAmbient = Color3.fromRGB(8, 10, 14),
		FogColor = Color3.fromRGB(12, 14, 16),
		FogEnd = 200,
	},
	build = build,
	anomalies = anomalies,
}

return Hospital
