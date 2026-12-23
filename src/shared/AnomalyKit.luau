--!strict
-- Ready-made ways for something to look wrong. Each function returns an `apply` for a
-- RoomKit.Anomaly. Pairs of numbers are { value for a faint decoy, value at full strength }.
--
-- Everything works in the object's own room frame, so the same anomaly still makes sense
-- in a room that has been built upside down.

local RoomKit = require(script.Parent.RoomKit)

local AnomalyKit = {}

type Apply = (model: Model, intensity: number) -> ()
type Range = { number }

local function at(range: Range, t: number): number
	return range[1] + (range[2] - range[1]) * t
end

local function frameOf(model: Model): CFrame
	return (model:GetAttribute("Frame") :: CFrame?) or CFrame.identity
end

local function targets(model: Model, names: { string }?): { BasePart }
	local parts = {}
	if names then
		for _, name in names do
			for _, part in RoomKit.named(model, name) do
				table.insert(parts, part)
			end
		end
	else
		RoomKit.forEachPart(model, function(part)
			table.insert(parts, part)
		end)
	end
	return parts
end

-- Moves parts rigidly by a world-space transform.
local function transform(parts: { BasePart }, by: CFrame)
	for _, part in parts do
		part.CFrame = by * part.CFrame
	end
end

-- Runs several effects as one anomaly.
function AnomalyKit.all(...: Apply): Apply
	local list = { ... }
	return function(model, intensity)
		for _, apply in list do
			apply(model, intensity)
		end
	end
end

-- Slides the object (or just the named parts) from one offset to another, in room space.
function AnomalyKit.move(from: Vector3, to: Vector3, names: { string }?): Apply
	return function(model, intensity)
		local offset = frameOf(model):VectorToWorldSpace(from:Lerp(to, intensity))
		transform(targets(model, names), CFrame.new(offset))
	end
end

-- Turns the object around `axis` (room space), pivoting at `pivot` (room space), or around
-- the middle of its main part when no pivot is given.
function AnomalyKit.turn(axis: Vector3, degrees: Range, pivot: Vector3?, names: { string }?): Apply
	return function(model, intensity)
		local frame = frameOf(model)
		local centre = if pivot then frame * pivot else model:GetPivot().Position
		local spin = CFrame.new(centre)
			* CFrame.fromAxisAngle(frame:VectorToWorldSpace(axis), math.rad(at(degrees, intensity)))
			* CFrame.new(-centre)
		transform(targets(model, names), spin)
	end
end

function AnomalyKit.tint(color: Color3, strength: Range?, names: { string }?): Apply
	return function(model, intensity)
		local t = at(strength or { 0.4, 1 }, intensity)
		for _, part in targets(model, names) do
			part.Color = part.Color:Lerp(color, t)
		end
	end
end

-- 0 leaves an object as it was, 1 makes it vanish.
function AnomalyKit.fade(amount: Range, names: { string }?): Apply
	return function(model, intensity)
		local t = math.clamp(at(amount, intensity), 0, 1)
		for _, part in targets(model, names) do
			part.Transparency = part.Transparency + (1 - part.Transparency) * t
			if t > 0.9 then
				part.CanCollide = false
			end
		end
	end
end

-- The opposite: reveals parts that are normally built invisible.
function AnomalyKit.reveal(amount: Range, names: { string }): Apply
	return function(model, intensity)
		local t = math.clamp(at(amount, intensity), 0, 1)
		for _, part in targets(model, names) do
			part.Transparency = 1 - t
		end
	end
end

-- Resizes about `anchor` (room space), or about the object's own centre.
function AnomalyKit.scale(amount: Range, anchor: Vector3?, names: { string }?): Apply
	return function(model, intensity)
		local k = at(amount, intensity)
		local centre = if anchor then frameOf(model) * anchor else model:GetPivot().Position
		for _, part in targets(model, names) do
			part.Size *= k
			part.CFrame = CFrame.new(centre + (part.Position - centre) * k) * part.CFrame.Rotation
		end
	end
end

-- Stretches along one room axis, keeping the end at `anchor` still.
function AnomalyKit.stretch(axis: Vector3, amount: Range, anchor: Vector3, names: { string }?): Apply
	return function(model, intensity)
		local k = at(amount, intensity)
		local frame = frameOf(model)
		local dir = frame:VectorToWorldSpace(axis)
		local fixed = frame * anchor
		for _, part in targets(model, names) do
			local localAxis = part.CFrame:VectorToObjectSpace(dir)
			local abs = Vector3.new(math.abs(localAxis.X), math.abs(localAxis.Y), math.abs(localAxis.Z))
			part.Size += part.Size * abs * (k - 1)
			part.CFrame += dir * ((part.Position - fixed):Dot(dir) * (k - 1))
		end
	end
end

-- Changes every light in the object. Leave a value out to keep it as it was.
function AnomalyKit.light(props: { Color: Color3?, Brightness: Range?, Range: Range? }): Apply
	local color, brightness, range = props.Color, props.Brightness, props.Range
	return function(model, intensity)
		for _, d in model:GetDescendants() do
			if d:IsA("Light") then
				if color then
					d.Color = d.Color:Lerp(color :: Color3, 0.4 + 0.6 * intensity)
				end
				if brightness then
					d.Brightness *= at(brightness :: Range, intensity)
				end
				if range and d:IsA("PointLight") then
					d.Range *= at(range :: Range, intensity)
				end
			end
		end
	end
end

-- Swaps printed text. `steps` are used in order as the anomaly gets stronger.
function AnomalyKit.text(steps: { string }, color: Color3?): Apply
	return function(model, intensity)
		local index = math.clamp(1 + math.floor(intensity * #steps), 1, #steps)
		for _, d in model:GetDescendants() do
			if d:IsA("TextLabel") then
				d.Text = steps[index]
				if color then
					d.TextColor3 = d.TextColor3:Lerp(color :: Color3, 0.3 + 0.7 * intensity)
				end
			end
		end
	end
end

return AnomalyKit
