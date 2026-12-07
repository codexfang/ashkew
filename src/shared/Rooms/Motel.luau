--!strict
-- Room: a dim roadside motel room at night.

local RoomKit = require(script.Parent.Parent.RoomKit)

local part = RoomKit.part
local object = RoomKit.object
local forEachPart = RoomKit.forEachPart

local function build(shell: Folder, objects: Folder)
	local wall = Color3.fromRGB(92, 104, 88) -- faded motel green
	local wood = Color3.fromRGB(80, 60, 45)

	part({ Name = "Floor", Size = Vector3.new(32, 1, 24), Position = Vector3.new(0, -0.5, 0),
		Color = Color3.fromRGB(70, 55, 45), Material = Enum.Material.WoodPlanks }, shell)
	part({ Name = "Ceiling", Size = Vector3.new(34, 1, 26), Position = Vector3.new(0, 12.5, 0),
		Color = Color3.fromRGB(180, 175, 160) }, shell)
	part({ Name = "WallNorth", Size = Vector3.new(34, 12, 1), Position = Vector3.new(0, 6, -12.5), Color = wall }, shell)
	part({ Name = "WallSouth", Size = Vector3.new(34, 12, 1), Position = Vector3.new(0, 6, 12.5), Color = wall }, shell)
	part({ Name = "WallWest", Size = Vector3.new(1, 12, 24), Position = Vector3.new(-16.5, 6, 0), Color = wall }, shell)
	part({ Name = "WallEast", Size = Vector3.new(1, 12, 24), Position = Vector3.new(16.5, 6, 0), Color = wall }, shell)
	part({ Name = "Rug", Size = Vector3.new(10, 0.1, 7), Position = Vector3.new(2, 0.05, 2),
		Color = Color3.fromRGB(110, 30, 35), Material = Enum.Material.Fabric, CanCollide = false }, shell)

	local fixture = part({ Name = "CeilingLight", Size = Vector3.new(2, 0.3, 2), Position = Vector3.new(0, 11.85, 0),
		Color = Color3.fromRGB(255, 235, 190), Material = Enum.Material.Neon }, shell)
	RoomKit.pointLight(fixture, { Range = 30, Brightness = 0.6, Color = Color3.fromRGB(255, 225, 170), Shadows = true })

	object("Bed", objects, function(m)
		part({ Name = "Base", Size = Vector3.new(7, 1.5, 10), Position = Vector3.new(-10, 0.75, -6.5),
			Color = wood, Material = Enum.Material.Wood }, m)
		part({ Name = "Mattress", Size = Vector3.new(7, 1, 10), Position = Vector3.new(-10, 2, -6.5),
			Color = Color3.fromRGB(200, 195, 180), Material = Enum.Material.Fabric }, m)
		part({ Name = "Pillow", Size = Vector3.new(5, 0.6, 2), Position = Vector3.new(-10, 2.8, -10.5),
			Color = Color3.fromRGB(235, 232, 220), Material = Enum.Material.Fabric }, m)
		part({ Name = "Headboard", Size = Vector3.new(7, 4, 0.6), Position = Vector3.new(-10, 2, -11.7),
			Color = Color3.fromRGB(70, 50, 38), Material = Enum.Material.Wood }, m)
	end)

	object("Nightstand", objects, function(m)
		part({ Name = "Body", Size = Vector3.new(3, 2.5, 3), Position = Vector3.new(-4.5, 1.25, -10),
			Color = wood, Material = Enum.Material.Wood }, m)
	end)

	object("Lamp", objects, function(m)
		local shade = part({ Name = "Shade", Size = Vector3.new(1.6, 1.2, 1.6), Position = Vector3.new(-4.5, 5, -10),
			Color = Color3.fromRGB(240, 220, 170), Material = Enum.Material.Fabric }, m)
		part({ Name = "Stem", Size = Vector3.new(0.3, 2, 0.3), Position = Vector3.new(-4.5, 3.5, -10),
			Color = Color3.fromRGB(60, 60, 60), Material = Enum.Material.Metal }, m)
		RoomKit.pointLight(shade, { Range = 14, Brightness = 1.5, Color = Color3.fromRGB(255, 200, 130) }, "Glow")
	end)

	object("Painting", objects, function(m)
		part({ Name = "Frame", Size = Vector3.new(6, 4, 0.3), Position = Vector3.new(4, 7, -11.85),
			Color = Color3.fromRGB(150, 115, 50), Material = Enum.Material.Wood }, m)
		part({ Name = "Canvas", Size = Vector3.new(5.2, 3.2, 0.1), Position = Vector3.new(4, 7, -11.65),
			Color = Color3.fromRGB(60, 90, 120) }, m)
	end)

	object("Clock", objects, function(m)
		part({ Name = "Face", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3, 3),
			Position = Vector3.new(15.85, 8, 0), Color = Color3.fromRGB(235, 230, 215) }, m)
		part({ Name = "HourHand", Size = Vector3.new(0.1, 0.9, 0.15), Position = Vector3.new(15.65, 8.4, 0),
			Color = Color3.fromRGB(20, 20, 20) }, m)
		part({ Name = "MinuteHand", Size = Vector3.new(0.1, 0.15, 1.2), Position = Vector3.new(15.65, 8, 0.55),
			Color = Color3.fromRGB(20, 20, 20) }, m)
	end)

	object("Door", objects, function(m)
		part({ Name = "Panel", Size = Vector3.new(5, 9, 0.4), Position = Vector3.new(8, 4.5, 11.8),
			Color = Color3.fromRGB(110, 80, 55), Material = Enum.Material.Wood }, m)
		part({ Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5),
			Position = Vector3.new(6, 4.5, 11.5), Color = Color3.fromRGB(200, 170, 80), Material = Enum.Material.Metal }, m)
	end)

	object("Chair", objects, function(m)
		part({ Name = "Seat", Size = Vector3.new(3, 0.4, 3), Position = Vector3.new(11, 2, -4),
			Color = Color3.fromRGB(90, 70, 50), Material = Enum.Material.Wood }, m)
		part({ Name = "Back", Size = Vector3.new(3, 3, 0.4), Position = Vector3.new(11, 3.7, -5.3),
			Color = Color3.fromRGB(90, 70, 50), Material = Enum.Material.Wood }, m)
		for i, offset in { Vector3.new(-1.2, 0, -1.2), Vector3.new(1.2, 0, -1.2), Vector3.new(-1.2, 0, 1.2), Vector3.new(1.2, 0, 1.2) } do
			part({ Name = "Leg" .. i, Size = Vector3.new(0.3, 1.8, 0.3), Position = Vector3.new(11, 0.9, -4) + offset,
				Color = Color3.fromRGB(70, 55, 40), Material = Enum.Material.Wood }, m)
		end
	end)
end

local anomalies: { RoomKit.Anomaly } = {
	{
		id = "CrookedPainting",
		objectId = "Painting",
		description = "The painting is crooked",
		apply = function(model, intensity)
			local degrees = 8 + 40 * intensity
			model:PivotTo(model:GetPivot() * CFrame.Angles(0, 0, math.rad(degrees)))
		end,
	},
	{
		id = "PaintingDark",
		objectId = "Painting",
		description = "The painting has gone dark",
		apply = function(model, intensity)
			local canvas = model:FindFirstChild("Canvas") :: BasePart?
			if canvas then
				canvas.Color = canvas.Color:Lerp(Color3.new(0, 0, 0), 0.45 + 0.55 * intensity)
			end
		end,
	},
	{
		id = "FadingDoor",
		objectId = "Door",
		description = "The door is fading away",
		apply = function(model, intensity)
			local fade = math.clamp(0.25 + 0.75 * intensity, 0, 1)
			forEachPart(model, function(p)
				p.Transparency = fade
				p.CanCollide = fade < 0.9
			end)
		end,
	},
	{
		id = "DoorAjar",
		objectId = "Door",
		description = "The door is open",
		apply = function(model, intensity)
			-- Swing inward around the hinge on the panel's right edge (panel is 5 wide).
			local hinge = model:GetPivot() * CFrame.new(2.5, 0, 0)
			local degrees = 20 + 70 * intensity
			local swing = hinge * CFrame.Angles(0, -math.rad(degrees), 0) * hinge:Inverse()
			model:PivotTo(swing * model:GetPivot())
		end,
	},
	{
		id = "RedLamp",
		objectId = "Lamp",
		description = "The lamp glows red",
		apply = function(model, intensity)
			local shade = model:FindFirstChild("Shade") :: BasePart?
			if not shade then
				return
			end
			shade.Color = shade.Color:Lerp(Color3.fromRGB(200, 15, 15), 0.4 + 0.6 * intensity)
			local glow = shade:FindFirstChild("Glow") :: PointLight?
			if glow then
				glow.Color = glow.Color:Lerp(Color3.fromRGB(255, 20, 20), 0.4 + 0.6 * intensity)
				glow.Brightness = 1.5 + 4.5 * intensity
			end
		end,
	},
	{
		id = "LampDimming",
		objectId = "Lamp",
		description = "The lamp is dimming",
		apply = function(model, intensity)
			local shade = model:FindFirstChild("Shade") :: BasePart?
			if not shade then
				return
			end
			local dim = 0.4 + 0.6 * intensity
			shade.Color = shade.Color:Lerp(Color3.fromRGB(70, 65, 55), dim)
			local glow = shade:FindFirstChild("Glow") :: PointLight?
			if glow then
				glow.Brightness = glow.Brightness * (1 - dim)
			end
		end,
	},
	{
		id = "ClockMoved",
		objectId = "Clock",
		description = "The clock is on the wrong wall",
		apply = function(model, intensity)
			-- Mirror it onto the west wall, still facing into the room, then let it slide down.
			local y = 8 - 5.5 * intensity
			model:PivotTo(CFrame.new(-15.85, y, 0) * CFrame.Angles(0, math.pi, 0))
		end,
	},
	{
		id = "ClockWrongTime",
		objectId = "Clock",
		description = "The clock shows the wrong time",
		apply = function(model, intensity)
			-- Spin both hands around the face's centre (the model's pivot).
			local center = model:GetPivot()
			local degrees = 60 + 240 * intensity
			local spin = center * CFrame.Angles(math.rad(degrees), 0, 0) * center:Inverse()
			for _, name in { "HourHand", "MinuteHand" } do
				local hand = model:FindFirstChild(name) :: BasePart?
				if hand then
					hand.CFrame = spin * hand.CFrame
				end
			end
		end,
	},
	{
		id = "ChairTurned",
		objectId = "Chair",
		description = "The chair is turning toward the wall",
		apply = function(model, intensity)
			local degrees = 50 + 130 * intensity
			model:PivotTo(model:GetPivot() * CFrame.Angles(0, math.rad(degrees), 0))
		end,
	},
	{
		id = "ChairFloating",
		objectId = "Chair",
		description = "The chair is floating",
		apply = function(model, intensity)
			model:PivotTo(model:GetPivot() + Vector3.new(0, 0.6 + 3.4 * intensity, 0))
		end,
	},
	{
		id = "BedSinking",
		objectId = "Bed",
		description = "The bed is sinking into the floor",
		apply = function(model, intensity)
			model:PivotTo(model:GetPivot() - Vector3.new(0, 0.5 + 2.5 * intensity, 0))
		end,
	},
	{
		id = "NightstandCreeping",
		objectId = "Nightstand",
		description = "The nightstand has moved away from the bed",
		apply = function(model, intensity)
			model:PivotTo(model:GetPivot() + Vector3.new(1 + 6 * intensity, 0, 1 + 4 * intensity))
		end,
	},
}

local Motel: RoomKit.RoomDef = {
	id = "Motel",
	displayName = "Room 6, Starlight Motel",
	spawnPosition = Vector3.new(0, 0.05, 5),
	mood = {
		ClockTime = 0,
		Brightness = 0.5,
		Ambient = Color3.fromRGB(25, 25, 30),
		OutdoorAmbient = Color3.fromRGB(10, 10, 15),
		FogColor = Color3.fromRGB(10, 10, 12),
		FogEnd = 200,
	},
	build = build,
	anomalies = anomalies,
}

return Motel
