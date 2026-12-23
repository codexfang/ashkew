--!strict
-- The parking lot of the Starlight Motel: where everybody waits, and the first thing a new
-- player sees. The front door stands at the world origin, and the runs are built behind it.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoomKit = require(ReplicatedStorage.Shared.RoomKit)

local part, mesh = RoomKit.part, RoomKit.mesh
local rgb = Color3.fromRGB
local M = Enum.Material
local V3 = Vector3.new

local LotBuilder = {}

LotBuilder.spawn = CFrame.new(3, 3.2, 62)
LotBuilder.doorstep = CFrame.new(0, 3.2, 7)

local function facade(lot: Instance)
	local brick, trim = rgb(122, 96, 82), rgb(168, 158, 136)
	local HALF, TOP = 72, 21
	-- Cladding around the front door, then the two storeys.
	part({ Name = "FacadeL", Size = V3(HALF - 2.7, TOP, 0.7), Position = V3(-(HALF + 2.7) / 2, TOP / 2, 0.35), Color = brick, Material = M.Brick }, lot)
	part({ Name = "FacadeR", Size = V3(HALF - 2.7, TOP, 0.7), Position = V3((HALF + 2.7) / 2, TOP / 2, 0.35), Color = brick, Material = M.Brick }, lot)
	part({ Name = "FacadeTop", Size = V3(5.4, TOP - 9.4, 0.7), Position = V3(0, (TOP + 9.4) / 2, 0.35), Color = brick, Material = M.Brick }, lot)
	part({ Name = "Walkway", Size = V3(HALF * 2, 0.7, 7), Position = V3(0, 10.9, 4), Color = rgb(104, 100, 94), Material = M.Concrete }, lot)
	part({ Name = "Fascia", Size = V3(HALF * 2, 1.1, 0.3), Position = V3(0, 10.9, 7.6), Color = trim, Material = M.Wood }, lot)
	part({ Name = "Roof", Size = V3(HALF * 2 + 3, 0.7, 10), CFrame = CFrame.new(0, TOP + 0.5, 4) * CFrame.Angles(0.07, 0, 0), Color = rgb(62, 50, 46), Material = M.RoofShingles }, lot)
	part({ Name = "Pavement", Size = V3(HALF * 2, 0.4, 9), Position = V3(0, 0, 4.9), Color = rgb(116, 112, 106), Material = M.Concrete }, lot)
	for i = -8, 8 do
		part({ Name = "Post", Size = V3(0.45, TOP, 0.45), Position = V3(i * 8.8, TOP / 2, 7.4), Color = trim, Material = M.Wood }, lot)
	end
	for _, y in { 12.4, 13.4, 14.4 } do
		part({ Name = "Railing", Size = V3(HALF * 2, 0.14, 0.14), Position = V3(0, y, 7.4), Color = rgb(44, 42, 42), Material = M.Metal }, lot)
	end

	-- Numbered rooms. Hardly any have a light on.
	local lit = { [3] = true, [7] = true, [12] = true, [17] = true }
	local number = 0
	for floor = 0, 1 do
		for i = -4, 4 do
			if floor == 0 and i == 0 then
				continue -- the front office
			end
			number += 1
			local x, y = i * 15, floor * 11.25
			part({ Name = "RoomDoor", Size = V3(3.8, 7.6, 0.3), Position = V3(x - 3.2, y + 3.9, 0.8), Color = rgb(116, 44, 38), Material = M.Wood }, lot)
			local plate = part({ Name = "Plate", Size = V3(0.9, 0.8, 0.08), CFrame = CFrame.new(x - 3.2, y + 6, 1) * CFrame.Angles(0, math.pi, 0), Color = rgb(196, 160, 88), Material = M.Metal }, lot)
			RoomKit.sign(plate, { Text = tostring(number), Font = Enum.Font.Antique, Color = rgb(30, 20, 14) })
			local glow = lit[number]
			local pane = part({ Name = "Pane", Size = V3(4.8, 3.6, 0.14), Position = V3(x + 2.6, y + 5.4, 0.78),
				Color = if glow then rgb(176, 104, 44) else rgb(16, 20, 28), Material = if glow then M.Neon else M.Glass, Reflectance = if glow then 0 else 0.16 }, lot)
			if glow then
				RoomKit.surfaceLight(pane, { Range = 18, Brightness = 1.3, Color = rgb(255, 170, 90), Angle = 100, Face = Enum.NormalId.Back })
			end
			for _, dx in { -2.5, 0, 2.5 } do
				part({ Name = "Mullion", Size = V3(0.18, 3.9, 0.24), Position = V3(x + 2.6 + dx, y + 5.4, 0.86), Color = trim, Material = M.Wood }, lot)
			end
			part({ Name = "Sill", Size = V3(5.4, 0.25, 0.5), Position = V3(x + 2.6, y + 3.45, 0.95), Color = trim, Material = M.Wood }, lot)
			if number == 12 then -- somebody is up. She is gone by the time you walk over.
				for _, piece in {
					part({ Name = "Watcher", Size = V3(1.2, 2.2, 0.05), Position = V3(x + 1.4, y + 4.8, 0.88), Color = Color3.new(0, 0, 0), CanCollide = false }, lot),
					part({ Name = "Watcher", Shape = Enum.PartType.Cylinder, Size = V3(0.05, 0.8, 0.9), CFrame = CFrame.new(x + 1.4, y + 6.25, 0.88) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.new(0, 0, 0), CanCollide = false }, lot),
				} do
					CollectionService:AddTag(piece, "LotWatcher")
				end
			end
		end
	end

	-- Front office: canopy light, sign and the bell that starts a run.
	local canopy = part({ Name = "CanopyLight", Size = V3(3, 0.2, 1.4), Position = V3(0, 10.4, 4.6), Color = rgb(190, 140, 86), Material = M.Neon, CastShadow = false }, lot)
	RoomKit.spotLight(canopy, { Range = 22, Brightness = 2.4, Color = rgb(255, 196, 126), Angle = 120, Face = Enum.NormalId.Bottom, Shadows = true })
	local office = part({ Name = "OfficeSign", Size = V3(5, 1.2, 0.2), CFrame = CFrame.new(0, 9.7, 1.1) * CFrame.Angles(0, math.pi, 0), Color = rgb(20, 16, 18) }, lot)
	RoomKit.sign(office, { Text = "OFFICE", Font = Enum.Font.GothamBlack, Color = rgb(255, 92, 70), LightInfluence = 0 })
	RoomKit.pointLight(office, { Range = 12, Brightness = 1.2, Color = rgb(255, 80, 60) })

	local box = part({ Name = "CallBox", Size = V3(1.5, 2, 0.5), Position = V3(4.4, 4.4, 1), Color = rgb(150, 120, 66), Material = M.Metal }, lot)
	RoomKit.sign(box, { Text = "NIGHT\nBELL", Face = Enum.NormalId.Back, Font = Enum.Font.Antique, Color = rgb(30, 22, 16) })
	local button = part({ Name = "Button", Shape = Enum.PartType.Cylinder, Size = V3(0.14, 0.4, 0.4), CFrame = CFrame.new(4.4, 3.7, 1.3) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(220, 40, 30), Material = M.Neon }, lot)
	RoomKit.pointLight(button, { Range = 6, Brightness = 1, Color = rgb(255, 60, 40) })
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CheckInPrompt"
	prompt.ActionText = "Check in"
	prompt.ObjectText = "Starlight Motel"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = box
end

local function neonSign(lot: Instance)
	local cf = CFrame.new(-34, 0, 40) * CFrame.Angles(0, math.pi + 0.62, 0) -- front faces whoever is getting out of a car
	for _, x in { -5.5, 5.5 } do
		part({ Name = "Pole", Size = V3(0.8, 30, 0.8), CFrame = cf * CFrame.new(x, 15, 0), Color = rgb(70, 72, 74), Material = M.CorrodedMetal }, lot)
	end
	local function board(y: number, w: number, h: number, text: string, color: Color3, font: Enum.Font, name: string)
		part({ Name = "SignBack", Size = V3(w + 0.8, h + 0.8, 0.8), CFrame = cf * CFrame.new(0, y, 0.2), Color = rgb(132, 34, 34), Material = M.Metal }, lot)
		local face = part({ Name = name, Size = V3(w, h, 0.2), CFrame = cf * CFrame.new(0, y, -0.28), Color = rgb(14, 14, 24) }, lot)
		RoomKit.sign(face, { Text = text, Font = font, Color = color, LightInfluence = 0 })
		RoomKit.surfaceLight(face, { Range = 34, Brightness = 2.2, Color = color, Angle = 130, Face = Enum.NormalId.Front })
		CollectionService:AddTag(face, "NeonSign")
	end
	board(26, 18, 5, "STARLIGHT", rgb(96, 214, 255), Enum.Font.GothamBlack, "NeonName")
	board(20, 12, 4, "MOTEL", rgb(255, 72, 96), Enum.Font.GothamBlack, "NeonMotel")
	board(15.6, 10, 2.4, "VACANCY", rgb(120, 255, 150), Enum.Font.GothamBold, "NeonVacancy")
	-- A bent star of tubing on top.
	for k = 0, 4 do
		for _, flip in { -1, 1 } do
			local a = math.rad(90 + k * 72)
			local tip = Vector3.new(math.cos(a), math.sin(a), 0) * 3.4
			local b = a + math.rad(36 * flip)
			local dent = Vector3.new(math.cos(b), math.sin(b), 0) * 1.4
			local mid = (tip + dent) / 2
			local d = dent - tip
			part({ Name = "StarTube", Shape = Enum.PartType.Cylinder, Size = V3(d.Magnitude, 0.22, 0.22), CFrame = cf * CFrame.new(mid + V3(0, 32.4, -0.2)) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)),
				Color = rgb(255, 226, 120), Material = M.Neon, CastShadow = false }, lot)
		end
	end
end

local function car(lot: Instance, cf: CFrame, color: Color3, headlights: boolean)
	mesh("SedanBody", { CFrame = cf, Color = color }, lot)
	for _, w in { { -2.7, -4.9, math.pi }, { 2.7, -4.9, 0 }, { -2.7, 4.8, math.pi }, { 2.7, 4.8, 0 } } do
		mesh("CarWheel", { CFrame = cf * CFrame.new(w[1], 1.18, w[2]) * CFrame.Angles(0, w[3], 0) }, lot)
	end
	part({ Name = "Cabin", Size = V3(4.7, 1.5, 6.6), CFrame = cf * CFrame.new(0, 3.75, 1.2), Color = rgb(10, 12, 16), Material = M.Glass, Transparency = 0.25, Reflectance = 0.1 }, lot)
	for _, x in { -2.28, 2.28 } do
		local lamp = part({ Name = "Headlight", Shape = Enum.PartType.Cylinder, Size = V3(0.1, 0.72, 0.72), CFrame = cf * CFrame.new(x, 2.15, -8.24) * CFrame.Angles(0, math.pi / 2, 0),
			Color = if headlights then rgb(255, 240, 206) else rgb(90, 88, 80), Material = if headlights then M.Neon else M.Glass }, lot)
		if headlights then
			local source = part({ Name = "Beam", Size = V3(0.2, 0.2, 0.2), CFrame = cf * CFrame.new(x, 2.15, -8.4), Transparency = 1, CanCollide = false, CastShadow = false }, lot)
			RoomKit.spotLight(source, { Range = 60, Brightness = 3.2, Color = rgb(255, 232, 190), Angle = 58, Face = Enum.NormalId.Front, Shadows = true })
			lamp.CastShadow = false
		end
		part({ Name = "Taillight", Size = V3(1, 0.5, 0.1), CFrame = cf * CFrame.new(x, 2.1, 8.22), Color = rgb(180, 20, 16), Material = if headlights then M.Neon else M.SmoothPlastic }, lot)
	end
end

local function grounds(lot: Instance)
	part({ Name = "Asphalt", Size = V3(190, 1, 110), Position = V3(0, -0.65, 55), Color = rgb(44, 45, 50), Material = M.Asphalt }, lot)
	part({ Name = "Verge", Size = V3(420, 1, 420), Position = V3(0, -1.1, 0), Color = rgb(46, 52, 38), Material = M.LeafyGrass }, lot)
	part({ Name = "Road", Size = V3(420, 0.2, 26), Position = V3(0, -0.5, 122), Color = rgb(34, 35, 38), Material = M.Asphalt }, lot)
	for i = -10, 10 do
		part({ Name = "Dash", Size = V3(7, 0.05, 0.5), Position = V3(i * 18, -0.38, 122), Color = rgb(190, 170, 80), CanCollide = false }, lot)
	end
	for i = -5, 5 do
		if math.abs(i) > 0 then
			part({ Name = "BayLine", Size = V3(0.35, 0.03, 17), Position = V3(i * 10.5, -0.13, 23), Color = rgb(176, 172, 160), CanCollide = false }, lot)
			part({ Name = "Kerbstone", Size = V3(6, 0.5, 0.8), Position = V3(i * 10.5 + 5.2 * math.sign(-i), 0, 13), Color = rgb(134, 130, 122), Material = M.Concrete }, lot)
		end
	end
	-- Standing water: flat, dark and shiny.
	for _, p in { { -8, 40, 15, 9 }, { 12, 30, 9, 6 }, { -24, 62, 13, 8 }, { 26, 70, 18, 10 }, { 2, 80, 12, 8 }, { -44, 26, 10, 8 } } do
		part({ Name = "Puddle", Shape = Enum.PartType.Cylinder, Size = V3(0.03, p[3], p[4]), CFrame = CFrame.new(p[1], -0.13, p[2]) * CFrame.Angles(0, p[1], 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(18, 22, 30), Material = M.Glass, Reflectance = 0.3, CanCollide = false }, lot)
	end

	car(lot, CFrame.new(12.5, -0.15, 52) * CFrame.Angles(0, 0.16, 0), rgb(150, 160, 156), true)
	car(lot, CFrame.new(-26.5, -0.15, 24), rgb(150, 84, 66), false)
	car(lot, CFrame.new(47, -0.15, 24) * CFrame.Angles(0, math.pi, 0), rgb(96, 100, 118), false)

	mesh("IceMachine", { CFrame = CFrame.new(9, 0.2, 2.2) * CFrame.Angles(0, math.pi, 0) }, lot)
	local vending = part({ Name = "Vending", Size = V3(3.4, 6.4, 2.6), Position = V3(-8.6, 3.4, 2.2), Color = rgb(128, 26, 30), Material = M.Metal }, lot)
	local glass = part({ Name = "VendingFace", Size = V3(2.9, 4.6, 0.1), CFrame = CFrame.new(-8.6, 4, 3.55) * CFrame.Angles(0, math.pi, 0), Color = rgb(110, 146, 166), Material = M.Neon }, lot)
	RoomKit.sign(glass, { Text = "COLD\nDRINKS", Font = Enum.Font.GothamBlack, Color = rgb(160, 24, 30), LightInfluence = 0 })
	RoomKit.surfaceLight(vending, { Range = 18, Brightness = 2, Color = rgb(170, 214, 245), Angle = 120, Face = Enum.NormalId.Back })

	for _, x in { -62, 60 } do
		part({ Name = "LampPost", Size = V3(0.6, 24, 0.6), Position = V3(x, 12, 58), Color = rgb(60, 62, 64), Material = M.Metal }, lot)
		part({ Name = "LampArm", Size = V3(7, 0.4, 0.4), Position = V3(x - math.sign(x) * 3.2, 23.8, 58), Color = rgb(60, 62, 64), Material = M.Metal }, lot)
		local head = part({ Name = "StreetLight", Size = V3(2.4, 0.3, 1.1), Position = V3(x - math.sign(x) * 6.4, 23.5, 58), Color = rgb(255, 190, 110), Material = M.Neon, CastShadow = false }, lot)
		RoomKit.spotLight(head, { Range = 50, Brightness = 3, Color = rgb(255, 172, 90), Angle = 105, Face = Enum.NormalId.Bottom, Shadows = true })
	end

	local trees = { { -86, 30 }, { -92, 58 }, { -84, 84 }, { 88, 26 }, { 82, 52 }, { 94, 78 }, { -58, 142 }, { -20, 146 }, { 16, 141 }, { 50, 148 }, { 84, 140 }, { -100, 128 } }
	for i, t in trees do
		mesh("DeadTree", { CFrame = CFrame.new(t[1], -0.6, t[2]) * CFrame.Angles(0, i * 2.1, 0), Scale = Vector3.one * (1 + (i % 4) * 0.22), CanCollide = false }, lot)
	end

	-- Keep everybody in the lot.
	for _, w in { { V3(1, 40, 130), V3(-74, 18, 60) }, { V3(1, 40, 130), V3(74, 18, 60) }, { V3(150, 40, 1), V3(0, 18, 106) } } do
		part({ Name = "Boundary", Size = w[1], Position = w[2], Transparency = 1, CastShadow = false }, lot)
	end
end

function LotBuilder.build()
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") or child.Name == "Baseplate" or child.Name == "Lot" then
			child:Destroy()
		end
	end
	RoomKit.setOrigin(CFrame.identity)
	local lot = Instance.new("Folder")
	lot.Name = "Lot"
	facade(lot)
	neonSign(lot)
	grounds(lot)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LotSpawn"
	spawn.Anchored = true
	spawn.Size = V3(8, 0.2, 8)
	spawn.CFrame = LotBuilder.spawn * CFrame.new(0, -3.3, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = lot
	lot.Parent = workspace
end

function LotBuilder.checkInPrompt(): ProximityPrompt?
	local lot = workspace:FindFirstChild("Lot")
	local prompt = lot and lot:FindFirstChild("CheckInPrompt", true)
	return if prompt and prompt:IsA("ProximityPrompt") then prompt else nil
end

return LotBuilder
