--!strict
-- The motel hallways that join the rooms, and the long one at the end.
--
-- A hall is a path of right-angled points. Everything the Housekeeper needs (the path, the
-- hiding places) is returned alongside the parts.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoomKit = require(ReplicatedStorage.Shared.RoomKit)
local Shell = require(ReplicatedStorage.Shared.Shell)

local part, mesh = RoomKit.part, RoomKit.mesh
local rgb = Color3.fromRGB
local M = Enum.Material

local HallBuilder = {}

HallBuilder.WIDTH = 10
HallBuilder.HEIGHT = 10.5

export type HideSpot = { inside: CFrame, exit: CFrame, model: Model, s: number }
export type Hall = {
	folder: Folder,
	path: { Vector3 },
	length: number,
	spots: { HideSpot },
}

local HW = HallBuilder.WIDTH / 2
local UP = Vector3.yAxis

local function style(decay: number): Shell.Style
	local function age(c: Color3): Color3
		return c:Lerp(rgb(34, 26, 22), decay * 0.55)
	end
	return {
		wall = { Color = age(rgb(150, 116, 70)), Material = M.Plaster },
		wainscot = { Color = age(rgb(88, 56, 38)), Material = M.Wood },
		trim = { Color = age(rgb(62, 40, 28)), Material = M.Wood },
		floor = { Color = age(rgb(112, 36, 34)), Material = M.Carpet },
		ceiling = { Color = age(rgb(164, 150, 120)), Material = M.Plaster },
	}
end

local function pathLength(path: { Vector3 }): number
	local total = 0
	for i = 2, #path do
		total += (path[i] - path[i - 1]).Magnitude
	end
	return total
end

-- A wall sconce with its glass and light. Lights remember how far along the hall they are,
-- so clients can darken the ones near her.
local function sconce(parent: Instance, cf: CFrame, s: number, lit: boolean, shadows: boolean, power: number?)
	mesh("Sconce", { CFrame = cf, CanCollide = false }, parent)
	local glass = mesh("SconceGlass", { Name = "HallLight", CFrame = cf * CFrame.new(0, 0.2, -0.6), CanCollide = false,
		Material = if lit then M.Neon else M.Glass, Color = if lit then rgb(206, 142, 78) else rgb(70, 62, 50) }, parent)
	if lit then
		local bulb = part({ Name = "Bulb", Size = Vector3.one * 0.2, CFrame = cf * CFrame.new(0, 0.7, -0.7), Transparency = 1, CanCollide = false, CastShadow = false }, parent)
		bulb.CanQuery = false
		RoomKit.pointLight(bulb, { Range = 18, Brightness = power or 1.15, Color = rgb(255, 176, 104), Shadows = shadows }, "Glow")
		bulb:SetAttribute("S", s)
		CollectionService:AddTag(bulb, "HallLight")
		glass.CastShadow = false
	end
end

local function hidingPlace(parent: Instance, cf: CFrame, s: number): HideSpot
	local model = Instance.new("Model")
	model.Name = "HideSpot"
	mesh("Wardrobe", { CFrame = cf * CFrame.new(0, 0, -1.1) }, model)
	local handle = part({ Name = "Handle", Size = Vector3.new(3, 5, 0.4), CFrame = cf * CFrame.new(0, 3.6, -2.4), Transparency = 1, CanCollide = false, CastShadow = false }, model)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HidePrompt"
	prompt.ActionText = "Hide"
	prompt.ObjectText = "Wardrobe"
	prompt.HoldDuration = 0.15
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = handle
	model.Parent = parent
	local world = RoomKit.getOrigin() * cf
	return { inside = world * CFrame.new(0, 3, -1.2), exit = world * CFrame.new(0, 3.2, -4.4), model = model, s = s }
end

-- `decay` runs 0..1 over a run: more dead lights, more tilt, and door numbers stop making sense.
function HallBuilder.hall(parent: Instance, path: { Vector3 }, decay: number, rng: Random): Hall
	RoomKit.setOrigin(CFrame.identity)
	local folder = Instance.new("Folder")
	folder.Name = "Hall"
	local look = style(decay)
	local spots: { HideSpot } = {}
	local s0 = 0
	local number = rng:NextInteger(1, 4)

	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		local dir = (b - a).Unit
		local right = dir:Cross(UP)
		local length = (b - a).Magnitude
		local before = if i > 1 then (a - path[i - 1]).Unit else nil
		local after = if i < #path - 1 then (path[i + 2] - b).Unit else nil

		local floorStart = if before then HW else 0
		local floorEnd = length + (if after then HW else 0)
		local mid = a + dir * (floorStart + floorEnd) / 2
		local size = Vector3.new(HallBuilder.WIDTH + 2, 1, floorEnd - floorStart)
		local facing = CFrame.lookAlong(mid, dir)
		part({ Name = "Floor", Size = size, CFrame = facing * CFrame.new(0, -0.5, 0), Color = look.floor.Color, Material = look.floor.Material }, folder)
		part({ Name = "Ceiling", Size = size, CFrame = facing * CFrame.new(0, HallBuilder.HEIGHT + 0.5, 0), Color = look.ceiling.Color, Material = look.ceiling.Material }, folder)
		for _, x in { -3.6, 3.6 } do -- carpet border
			part({ Name = "Border", Size = Vector3.new(0.35, 0.04, size.Z), CFrame = facing * CFrame.new(x, 0.02, 0), Color = rgb(164, 126, 66):Lerp(rgb(40, 30, 24), decay * 0.5), Material = M.Carpet, CanCollide = false }, folder)
		end

		for _, side in { -1, 1 } do
			-- Inner corners stop short; outer corners run on to close the bend.
			local from, to = 0, length
			if before then
				from = if before:Dot(right) * side > 0 then HW else -HW
				from = -from
			end
			if after then
				to = length + (if after:Dot(right) * side > 0 then -HW else HW)
			end
			local wallLength = to - from
			local start = if side > 0 then a + dir * from + right * HW else a + dir * to - right * HW
			local along = if side > 0 then dir else -dir
			local cf = CFrame.fromMatrix(start, along, UP, along:Cross(UP))
			Shell.wall(folder, cf, wallLength, HallBuilder.HEIGHT, look)

			-- Dress the wall: doors, lights and wardrobes at an even rhythm.
			local slots = math.max(1, math.floor((length - 12) / 8))
			for k = 1, slots do
				local along01 = (k - 0.5) / slots
				local d = 6 + along01 * (length - 12) -- distance along the segment
				if d < from + 3 or d > to - 3 then
					continue
				end
				local at = CFrame.fromMatrix(a + dir * d + right * side * HW, along, UP, along:Cross(UP))
				local s = s0 + d
				local kind = (k + (if side > 0 then 0 else 2)) % 4
				if kind == 1 then
					local text = if rng:NextNumber() < decay then (if rng:NextNumber() < 0.5 then "6" else "9") else tostring(number)
					number += 1
					local tilt = CFrame.Angles(0, 0, math.rad(rng:NextNumber(-1, 1) * 7 * math.max(0, decay - 0.35)))
					Shell.falseDoor(folder, at * tilt, look.wainscot and rgb(206, 170, 146) or nil, text)
				elseif kind == 2 then
					local lit = rng:NextNumber() > decay * 0.45
					sconce(folder, at * CFrame.new(0, 6.3, 0), s, lit, k % 2 == 0)
				elseif kind == 3 and length > 26 then
					table.insert(spots, hidingPlace(folder, at, s))
				elseif kind == 0 then
					sconce(folder, at * CFrame.new(0, 6.3, 0), s, rng:NextNumber() > decay * 0.45, false)
				end
			end
		end
		s0 += length
	end

	folder.Parent = parent
	return { folder = folder, path = path, length = pathLength(path), spots = spots }
end

export type Finale = { folder: Folder, path: { Vector3 }, length: number, exit: CFrame, spots: { HideSpot } }

-- The last hallway: dead straight, very long, built in slices that fold up behind you.
function HallBuilder.finale(parent: Instance, start: Vector3, slices: number, rng: Random): Finale
	RoomKit.setOrigin(CFrame.identity)
	local SLICE = 20
	local folder = Instance.new("Folder")
	folder.Name = "Finale"
	local look = style(0.45)
	local HWF = 6

	for i = 0, slices - 1 do
		local model = Instance.new("Model")
		model.Name = "Slice"
		model:SetAttribute("S", i * SLICE + SLICE / 2)
		local centre = start + Vector3.new(0, 0, -(i + 0.5) * SLICE)
		local base = part({ Name = "Floor", Size = Vector3.new(HWF * 2 + 2, 1, SLICE), Position = centre - UP * 0.5, Color = look.floor.Color, Material = look.floor.Material }, model)
		model.PrimaryPart = base
		part({ Name = "Ceiling", Size = Vector3.new(HWF * 2 + 2, 1, SLICE), Position = centre + UP * 11, Color = look.ceiling.Color, Material = look.ceiling.Material }, model)
		for _, side in { -1, 1 } do
			local along = Vector3.new(0, 0, -side)
			local origin = centre + Vector3.new(side * HWF, 0, side * SLICE / 2)
			local cf = CFrame.fromMatrix(origin, along, UP, along:Cross(UP))
			Shell.wall(model, cf, SLICE, 10.5, look)
			if (i + (side + 1) / 2) % 2 == 0 then
				Shell.falseDoor(model, cf * CFrame.new(SLICE / 2, 0, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-9, 9))), rgb(170, 130, 110), if rng:NextNumber() < 0.5 then "6" else "9")
			else
				sconce(model, cf * CFrame.new(SLICE / 2, 6.4, 0), i * SLICE + SLICE / 2, true, false, 1.9)
			end
		end

		-- Something in the way on every other slice, always with a clear side to run past.
		if i >= 2 and i < slices - 2 and i % 2 == 0 then
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			local pick = rng:NextInteger(1, 4)
			local at = CFrame.new(centre + Vector3.new(side * 2.6, 0, rng:NextNumber(-5, 5)))
			if pick == 1 then
				mesh("LaundryCart", { CFrame = at * CFrame.Angles(0, 1.4, 0) }, model)
			elseif pick == 2 then
				mesh("Wardrobe", { CFrame = at * CFrame.new(-side * 0.4, 1.1, 0) * CFrame.Angles(0, side * math.pi / 2 + 0.2, 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -3.7, 0) }, model)
			elseif pick == 3 then
				mesh("Chair", { CFrame = at * CFrame.Angles(0, 2, 0) }, model)
				mesh("Suitcase", { CFrame = at * CFrame.new(side * 1.2, 0, -1.8) * CFrame.Angles(0, 0.6, 0) }, model)
			else
				mesh("Wheelchair", { CFrame = at * CFrame.Angles(0, 2.6, 0) }, model)
			end
		end
		CollectionService:AddTag(model, "FoldSlice")
		model.Parent = folder
	end

	-- The way out.
	local length = slices * SLICE
	local finish = start + Vector3.new(0, 0, -length)
	local cf = CFrame.new(finish)
	part({ Name = "EndWallL", Size = Vector3.new(5, 10.5, 1), CFrame = cf * CFrame.new(-4.5, 5.25, -0.5), Color = look.wall.Color, Material = look.wall.Material }, folder)
	part({ Name = "EndWallR", Size = Vector3.new(5, 10.5, 1), CFrame = cf * CFrame.new(4.5, 5.25, -0.5), Color = look.wall.Color, Material = look.wall.Material }, folder)
	part({ Name = "EndWallTop", Size = Vector3.new(4, 2.5, 1), CFrame = cf * CFrame.new(0, 9.25, -0.5), Color = look.wall.Color, Material = look.wall.Material }, folder)
	local dawn = part({ Name = "Daylight", Size = Vector3.new(4, 8, 0.2), CFrame = cf * CFrame.new(0, 4, -1.4), Color = rgb(255, 238, 206), Material = M.Neon }, folder)
	RoomKit.surfaceLight(dawn, { Range = 60, Brightness = 5, Color = rgb(255, 226, 180), Angle = 80, Face = Enum.NormalId.Back }, "Dawn")
	local sign = part({ Name = "ExitSign", Size = Vector3.new(3.4, 1.2, 0.3), CFrame = cf * CFrame.new(0, 9.2, 0.2) * CFrame.Angles(0, math.pi, 0), Color = rgb(24, 20, 20) }, folder)
	RoomKit.sign(sign, { Text = "EXIT", Font = Enum.Font.GothamBlack, Color = rgb(255, 60, 44), LightInfluence = 0 })
	RoomKit.pointLight(sign, { Range = 26, Brightness = 2.4, Color = rgb(255, 50, 36) })

	folder.Parent = parent
	return { folder = folder, path = { start, finish }, length = length, exit = cf * CFrame.new(0, 3, 0), spots = {} }
end

return HallBuilder
