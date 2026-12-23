--!strict
--!native
-- Turns the Blender meshes in MeshData into real MeshParts when the server starts, with no
-- asset uploads. Each mesh is found in the first of these places that has it:
--
--   1. ServerStorage.AshkewMeshes: MeshParts you imported yourself (matched by name)
--   2. MeshData: built with EditableMesh, then baked into replicating DataModel content
--   3. MeshFallback: plain parts in roughly the same shape
--
-- Option 2 always works in Studio. In a published game it needs "Allow Mesh / Image APIs"
-- switched on (Experience Settings -> Security), which needs an ID-verified owner. Until
-- then players simply get option 3.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local RoomKit = require(ReplicatedStorage.Shared.RoomKit)
local MeshFallback = require(script.Parent.MeshFallback) :: { [string]: { any } }

local MeshLibrary = {}

type Entry = { material: string, collision: string, data: string }
type Template = { part: MeshPart, size: Vector3, offset: Vector3 }

local templates: { [string]: Template } = {}
local info: { [string]: { size: Vector3, offset: Vector3, material: Enum.Material } } = {}

local DECODE = table.create(256, 0)
do
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, #alphabet do
		DECODE[string.byte(alphabet, i) + 1] = i - 1
	end
end

local function decode(text: string): buffer
	local source = buffer.fromstring(text)
	local length = buffer.len(source)
	local padding = if string.sub(text, -2) == "==" then 2 elseif string.sub(text, -1) == "=" then 1 else 0
	local out = buffer.create(length // 4 * 3)
	local o = 0
	for i = 0, length - 4, 4 do
		local n = bit32.bor(
			bit32.lshift(DECODE[buffer.readu8(source, i) + 1], 18),
			bit32.lshift(DECODE[buffer.readu8(source, i + 1) + 1], 12),
			bit32.lshift(DECODE[buffer.readu8(source, i + 2) + 1], 6),
			DECODE[buffer.readu8(source, i + 3) + 1]
		)
		buffer.writeu8(out, o, bit32.extract(n, 16, 8))
		buffer.writeu8(out, o + 1, bit32.extract(n, 8, 8))
		buffer.writeu8(out, o + 2, bit32.extract(n, 0, 8))
		o += 3
	end
	if padding > 0 then
		local trimmed = buffer.create(o - padding)
		buffer.copy(trimmed, 0, out, 0, o - padding)
		return trimmed
	end
	return out
end

local function readHeader(b: buffer): (Vector3, Vector3)
	return Vector3.new(buffer.readf32(b, 6), buffer.readf32(b, 10), buffer.readf32(b, 14)),
		Vector3.new(buffer.readf32(b, 18), buffer.readf32(b, 22), buffer.readf32(b, 26))
end

-- Layout matches pack() in tools/blender/build_meshes.py.
local function fill(mesh: EditableMesh, b: buffer)
	local vertCount, normalCount, triCount = buffer.readu16(b, 0), buffer.readu16(b, 2), buffer.readu16(b, 4)
	local size = readHeader(b)
	local at = 30

	local positions: { Vector3 } = {}
	local verts: { number }, colors: { number }, normals: { number } = {}, {}, {}
	for i = 1, vertCount do
		local p = Vector3.new(
			(buffer.readu16(b, at) / 65535 - 0.5) * size.X,
			(buffer.readu16(b, at + 2) / 65535 - 0.5) * size.Y,
			(buffer.readu16(b, at + 4) / 65535 - 0.5) * size.Z
		)
		positions[i] = p
		verts[i] = mesh:AddVertex(p)
		at += 6
	end
	for i = 1, vertCount do
		colors[i] = mesh:AddColor(Color3.fromRGB(buffer.readu8(b, at), buffer.readu8(b, at + 1), buffer.readu8(b, at + 2)), 1)
		at += 3
	end
	local normalValues: { Vector3 } = {}
	for i = 1, normalCount do
		local n = Vector3.new(buffer.readi8(b, at), buffer.readi8(b, at + 1), buffer.readi8(b, at + 2)).Unit
		normalValues[i] = n
		normals[i] = mesh:AddNormal(n)
		at += 3
	end

	-- UVs are box-projected at a fixed density so Roblox's materials tile evenly.
	local uvs: { [number]: number } = {}
	local function uv(vertex: number, axis: number): number
		local key = vertex * 3 + axis
		local id = uvs[key]
		if not id then
			local p = positions[vertex] / 4
			id = mesh:AddUV(if axis == 0 then Vector2.new(p.Z, -p.Y) elseif axis == 1 then Vector2.new(p.X, p.Z) else Vector2.new(p.X, -p.Y))
			uvs[key] = id
		end
		return id
	end

	for _ = 1, triCount do
		local v1, v2, v3 = buffer.readu16(b, at) + 1, buffer.readu16(b, at + 2) + 1, buffer.readu16(b, at + 4) + 1
		local n1, n2, n3 = buffer.readu16(b, at + 6) + 1, buffer.readu16(b, at + 8) + 1, buffer.readu16(b, at + 10) + 1
		at += 12
		if v1 == v2 or v2 == v3 or v1 == v3 then
			continue
		end
		local face = mesh:AddTriangle(verts[v1], verts[v2], verts[v3])
		mesh:SetFaceNormals(face, { normals[n1], normals[n2], normals[n3] })
		mesh:SetFaceColors(face, { colors[v1], colors[v2], colors[v3] })
		local n = normalValues[n1]
		local ax, ay, az = math.abs(n.X), math.abs(n.Y), math.abs(n.Z)
		local axis = if ax > ay and ax > az then 0 elseif ay > az then 1 else 2
		mesh:SetFaceUVs(face, { uv(v1, axis), uv(v2, axis), uv(v3, axis) })
	end
end

local function create(entry: Entry, b: buffer): MeshPart
	local editable = AssetService:CreateEditableMesh()
	assert(editable, "out of editable mesh memory")
	fill(editable, b)
	-- An EditableMesh only exists on the machine that made it; baked content replicates.
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(editable))
	assert(result == Enum.CreateContentResult.Success, "could not bake mesh content: " .. tostring(result))
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = if entry.collision == "Box" then Enum.CollisionFidelity.Box else Enum.CollisionFidelity.Hull,
		RenderFidelity = Enum.RenderFidelity.Automatic,
	})
	editable:Destroy()
	return part
end

local function source(name: string, cf: CFrame, props: RoomKit.MeshProps): { BasePart }
	local scale = props.Scale or Vector3.one
	local template = templates[name]
	if template then
		local part = template.part:Clone()
		part.Size = template.size * scale
		part.CFrame = cf * CFrame.new(template.offset * scale)
		part.Color = props.Color or Color3.new(1, 1, 1)
		part.Material = props.Material or info[name].material
		part.Transparency = props.Transparency or 0
		part.CanCollide = props.CanCollide ~= false
		return { part }
	end

	local parts: { BasePart } = {}
	local tint = props.Color
	for _, prim in MeshFallback[name] or error("No mesh called " .. name) do
		local t, s, c = prim[2], prim[3], prim[4]
		local part = Instance.new("Part")
		part.Shape = (Enum.PartType :: any)[prim[1]]
		part.Size = Vector3.new(s[1], s[2], s[3]) * scale
		part.CFrame = cf * CFrame.new(t[1] * scale.X, t[2] * scale.Y, t[3] * scale.Z, t[4], t[5], t[6], t[7])
		part.Color = if tint then Color3.new(c[1] * tint.R, c[2] * tint.G, c[3] * tint.B) else Color3.new(c[1], c[2], c[3])
		part.Material = props.Material or info[name].material
		part.Transparency = props.Transparency or 0
		part.CanCollide = props.CanCollide ~= false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		table.insert(parts, part)
	end
	return parts
end

-- Builds every template. Yields for a second or two the first time.
function MeshLibrary.load()
	local imported = ServerStorage:FindFirstChild("AshkewMeshes")
	local started, built, failed = os.clock(), 0, 0
	local blocked: string? = nil

	for _, pack in script.Parent.MeshData:GetChildren() do
		for name, entry: Entry in require(pack) :: any do
			local b = decode(entry.data)
			local size, offset = readHeader(b)
			info[name] = { size = size, offset = offset, material = (Enum.Material :: any)[entry.material] }

			local own = imported and imported:FindFirstChild(name, true)
			local part: MeshPart? = nil
			if own and own:IsA("MeshPart") then
				part = own:Clone()
			elseif not blocked then
				local ok, result = pcall(create, entry, b)
				if ok then
					part = result
				else
					failed += 1
					if failed >= 3 then -- not a one-off, so stop trying and use plain parts
						blocked = tostring(result)
					end
				end
			end
			if part then
				part.Name = name
				part.Anchored = true
				part.TextureID = ""
				templates[name] = { part = part, size = size, offset = offset }
				built += 1
			end
			task.wait() -- one mesh per frame keeps the server responsive
		end
	end

	RoomKit.setMeshSource(source)
	if blocked then
		warn("[Ashkew] Meshes unavailable, using plain parts instead: " .. blocked)
	end
	print(string.format("[Ashkew] %d meshes ready in %.1fs", built, os.clock() - started))

	-- The monster is drawn by each client, so she needs copies they can reach.
	local folder = Instance.new("Folder")
	folder.Name = "MonsterParts"
	for name in info do
		if string.sub(name, 1, 3) == "HK_" then
			local model = Instance.new("Model")
			model.Name = name
			for _, part in source(name, CFrame.identity, { CFrame = CFrame.identity, CanCollide = false }) do
				part.Name = name
				part.Anchored = true
				part.CanQuery = false
				part.CanTouch = false
				part.Parent = model
			end
			model.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
end

return MeshLibrary
