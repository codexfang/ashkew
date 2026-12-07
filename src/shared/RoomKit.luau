--!strict
-- Shared building blocks for rooms: the types every room file uses, plus helpers for
-- building parts and perceivable objects. Each room lives in src/shared/Rooms/.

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
	ClockTime: number,
	Brightness: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	FogColor: Color3,
	FogEnd: number,
}

export type RoomDef = {
	id: string,
	displayName: string,
	spawnPosition: Vector3,
	mood: Mood,
	-- Builds the room into `shell` (walls, floor, lights) and `objects` (perceivable models).
	build: (shell: Folder, objects: Folder) -> (),
	anomalies: { Anomaly },
}

export type PartProps = {
	Name: string?,
	Size: Vector3,
	Position: Vector3,
	Color: Color3?,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	CanCollide: boolean?,
}

function RoomKit.part(props: PartProps, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = props.Name or "Part"
	part.Anchored = true
	part.Size = props.Size
	part.Position = props.Position
	part.Color = props.Color or Color3.fromRGB(120, 110, 100)
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Shape = props.Shape or Enum.PartType.Block
	part.Transparency = props.Transparency or 0
	part.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Creates a tagged, perceivable Model. The first part built inside it becomes its
-- PrimaryPart, so anomalies that pivot the model rotate around that part.
function RoomKit.object(objectId: string, parent: Instance, build: (model: Model) -> ()): Model
	local model = Instance.new("Model")
	model.Name = objectId
	model:SetAttribute("ObjectId", objectId)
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

function RoomKit.pointLight(parent: Instance, props: { Range: number, Brightness: number, Color: Color3, Shadows: boolean? }, name: string?): PointLight
	local light = Instance.new("PointLight")
	light.Name = name or "PointLight"
	light.Range = props.Range
	light.Brightness = props.Brightness
	light.Color = props.Color
	light.Shadows = props.Shadows == true
	light.Parent = parent
	return light
end

function RoomKit.forEachPart(model: Model, fn: (BasePart) -> ())
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			fn(d)
		end
	end
end

return RoomKit
