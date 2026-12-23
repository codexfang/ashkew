--!strict
-- Shared building blocks for rooms: the types every room file uses, plus helpers for
-- building parts, meshes, signs and perceivable objects. Each room lives in src/shared/Rooms/.
--
-- Rooms are written in their own local space (floor at y = 0, centred on the origin, north
-- is -Z). The level builder calls RoomKit.setOrigin before building one, so the same room
-- file can be placed anywhere in a level, or even upside down.

local CollectionService = game:GetService("CollectionService")

local RoomKit = {}

RoomKit.PERCEIVABLE_TAG = "Perceivable"

-- One thing that can look wrong. It targets a single object (by ObjectId) and changes it
-- on one player's client only. Intensity runs 0..1: decoys stay low, the real one climbs.
export type Anomaly = {
	id: string,
	objectId: string,
	description: string,
	apply: (model: Model, intensity: number) -> (),
}

-- What one client is told to render: which anomaly, and how strong.
export type ViewEntry = { id: string, intensity: number }

export type Mood = {
	Ambient: Color3,
	FogColor: Color3,
	Density: number, -- Atmosphere density; higher is thicker air
	Tint: Color3,
}

export type RoomDef = {
	id: string,
	displayName: string,
	subtitle: string,
	size: Vector3, -- interior width, height, depth
	entryX: number, -- where the door you come in by sits on the south wall
	exitX: number, -- where the door out sits on the north wall
	mood: Mood,
	-- Builds the room into `shell` (walls, floor, lights) and `objects` (perceivable models).
	build: (shell: Instance, objects: Instance) -> (),
	furnish: ((shell: Instance, objects: Instance) -> ())?, -- just the contents, for rooms that reuse them
	anomalies: { Anomaly },
	note: { title: string, text: string, at: Vector3 }?,
}

export type PartProps = {
	Name: string?,
	Size: Vector3,
	Position: Vector3?,
	CFrame: CFrame?, -- used instead of Position when given
	Color: Color3?,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	Reflectance: number?,
	CanCollide: boolean?,
	CastShadow: boolean?,
	Wedge: boolean?,
}

export type MeshProps = {
	Name: string?,
	CFrame: CFrame,
	Color: Color3?,
	Material: Enum.Material?,
	Scale: Vector3?,
	Transparency: number?,
	CanCollide: boolean?,
}

-- Local space -> world space for whatever is being built right now.
local origin = CFrame.identity

function RoomKit.setOrigin(cf: CFrame)
	origin = cf
end

function RoomKit.getOrigin(): CFrame
	return origin
end

function RoomKit.part(props: PartProps, parent: Instance): BasePart
	local part: BasePart
	if props.Wedge then
		part = Instance.new("WedgePart")
	else
		local block = Instance.new("Part")
		block.Shape = props.Shape or Enum.PartType.Block
		part = block
	end
	part.Name = props.Name or "Part"
	part.Anchored = true
	part.Size = props.Size
	part.CFrame = origin * (props.CFrame or CFrame.new(props.Position or Vector3.zero))
	part.Color = props.Color or Color3.fromRGB(120, 110, 100)
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Transparency = props.Transparency or 0
	part.Reflectance = props.Reflectance or 0
	part.CanCollide = props.CanCollide ~= false
	part.CastShadow = props.CastShadow ~= false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Set by the server's MeshLibrary. Returns the parts that make up one named mesh: a single
-- MeshPart when real meshes are available, or a handful of plain parts when they are not.
type MeshSource = (name: string, cf: CFrame, props: MeshProps) -> { BasePart }
local meshSource: MeshSource? = nil

function RoomKit.setMeshSource(source: MeshSource)
	meshSource = source
end

function RoomKit.mesh(name: string, props: MeshProps, parent: Instance): BasePart
	assert(meshSource, "RoomKit.mesh needs MeshLibrary to be loaded first")
	local parts = meshSource(name, origin * props.CFrame, props)
	for _, part in parts do
		part.Name = props.Name or name
		part.Anchored = true
		part.Parent = parent
	end
	return parts[1]
end

-- Creates a tagged, perceivable Model. The first part built inside it becomes its
-- PrimaryPart, so anomalies that pivot the model rotate around that part.
function RoomKit.object(objectId: string, parent: Instance, build: (model: Model) -> (), label: string?): Model
	local model = Instance.new("Model")
	model.Name = objectId
	model:SetAttribute("ObjectId", objectId)
	model:SetAttribute("Label", label or objectId)
	-- Which way is "up" and "north" for this object; the room might be upside down.
	model:SetAttribute("Frame", origin)
	build(model)
	local first = model:FindFirstChildWhichIsA("BasePart")
	if first then
		model.PrimaryPart = first
	end
	-- Stream the whole object in at once so a client never sees half a model.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	CollectionService:AddTag(model, RoomKit.PERCEIVABLE_TAG)
	model.Parent = parent
	return model
end

export type LightProps = {
	Range: number,
	Brightness: number,
	Color: Color3,
	Shadows: boolean?,
	Angle: number?, -- spot and surface lights only
	Face: Enum.NormalId?,
}

local function light(class: string, parent: Instance, props: LightProps, name: string?): Light
	local l = Instance.new(class) :: any
	l.Name = name or class
	l.Range = props.Range
	l.Brightness = props.Brightness
	l.Color = props.Color
	l.Shadows = props.Shadows == true
	if class ~= "PointLight" then
		l.Angle = props.Angle or 90
		l.Face = props.Face or Enum.NormalId.Bottom
	end
	l.Parent = parent
	return l
end

function RoomKit.pointLight(parent: Instance, props: LightProps, name: string?): PointLight
	return light("PointLight", parent, props, name) :: PointLight
end

function RoomKit.spotLight(parent: Instance, props: LightProps, name: string?): SpotLight
	return light("SpotLight", parent, props, name) :: SpotLight
end

function RoomKit.surfaceLight(parent: Instance, props: LightProps, name: string?): SurfaceLight
	return light("SurfaceLight", parent, props, name) :: SurfaceLight
end

export type SignProps = {
	Text: string,
	Font: Enum.Font?,
	Color: Color3?,
	Size: number?, -- text height as a fraction of the face, 0..1; scales to fit when nil
	Face: Enum.NormalId?,
	LightInfluence: number?, -- 0 glows in the dark, 1 is ordinary print
	Name: string?,
	Rotation: number?,
}

-- Prints text on one face of a part.
function RoomKit.sign(part: BasePart, props: SignProps): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = (props.Name or "Text") .. "Gui"
	gui.Face = props.Face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = props.LightInfluence or 1
	if gui.LightInfluence < 0.5 then
		gui.Brightness = 2.4 -- lit from inside
	end
	gui.MaxDistance = 160
	local label = Instance.new("TextLabel")
	label.Name = props.Name or "Text"
	label.Size = UDim2.fromScale(0.94, 0.94)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Font = props.Font or Enum.Font.SpecialElite
	label.TextColor3 = props.Color or Color3.fromRGB(30, 26, 22)
	label.TextWrapped = true
	label.Rotation = props.Rotation or 0
	label.Text = props.Text
	if props.Size then
		label.TextSize = props.Size * 60
	else
		label.TextScaled = true
	end
	label.Parent = gui
	gui.Parent = part
	return label
end

function RoomKit.forEachPart(model: Instance, fn: (BasePart) -> ())
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			fn(d)
		end
	end
end

-- Every part in the model with the given name (a mesh stand-in is several parts).
function RoomKit.named(model: Instance, name: string): { BasePart }
	local found = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == name then
			table.insert(found, d)
		end
	end
	return found
end

return RoomKit
