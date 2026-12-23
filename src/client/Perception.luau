--!strict
-- Applies this player's private view of the room. Before touching an object it snapshots
-- the original state, so reset() can put the room back exactly as the server built it.
--
-- Changes don't jump: each anomaly creeps toward the strength the server asked for, and
-- creeps slower while you are looking straight at it. Things move when you look away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Anomalies = require(ReplicatedStorage.Shared.Anomalies)

local Perception = {}

type PartState = { CFrame: CFrame, Size: Vector3, Color: Color3, Transparency: number, CanCollide: boolean }
type LightState = { Color: Color3, Brightness: number, Range: number? }
type TextState = { Text: string, TextColor3: Color3 }
type Active = {
	anomaly: Anomalies.Anomaly,
	model: Model,
	centre: Vector3, -- where the object really is, for "am I looking at it?"
	shown: number,
	target: number,
	applied: number,
}

local parts: { [BasePart]: PartState } = {}
local lights: { [Light]: LightState } = {}
local texts: { [TextLabel]: TextState } = {}
local active: { [string]: Active } = {}

local WATCHED_SPEED, UNWATCHED_SPEED = 0.012, 0.12 -- intensity per second
local STEP = 0.008 -- re-apply once the strength has moved this much

local function snapshot(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not parts[d] then
			parts[d] = { CFrame = d.CFrame, Size = d.Size, Color = d.Color, Transparency = d.Transparency, CanCollide = d.CanCollide }
		elseif d:IsA("Light") and not lights[d] then
			lights[d] = { Color = d.Color, Brightness = d.Brightness, Range = if d:IsA("PointLight") then d.Range else nil }
		elseif d:IsA("TextLabel") and not texts[d] then
			texts[d] = { Text = d.Text, TextColor3 = d.TextColor3 }
		end
	end
end

local function restore(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local state = parts[d]
			if state then
				d.Size = state.Size
				d.CFrame = state.CFrame
				d.Color = state.Color
				d.Transparency = state.Transparency
				d.CanCollide = state.CanCollide
			end
		elseif d:IsA("Light") then
			local state = lights[d]
			if state then
				d.Color = state.Color
				d.Brightness = state.Brightness
				if state.Range and d:IsA("PointLight") then
					d.Range = state.Range
				end
			end
		elseif d:IsA("TextLabel") then
			local state = texts[d]
			if state then
				d.Text = state.Text
				d.TextColor3 = state.TextColor3
			end
		end
	end
end

local function findObject(roomName: string, objectId: string): Model?
	local level = workspace:FindFirstChild("Level")
	local room = level and level:FindFirstChild(roomName)
	local objects = room and room:FindFirstChild("Objects")
	local model = objects and objects:FindFirstChild(objectId)
	return if model and model:IsA("Model") then model else nil
end

local function draw(entry: Active)
	-- Always starts from the original object, so a stronger pass never stacks on a weaker one.
	restore(entry.model)
	entry.anomaly.apply(entry.model, math.clamp(entry.shown, 0, 1))
	entry.applied = entry.shown
end

local function watching(position: Vector3): boolean
	local camera = workspace.CurrentCamera
	if not camera then
		return false
	end
	local to = position - camera.CFrame.Position
	return to.Magnitude > 0.1 and camera.CFrame.LookVector:Dot(to.Unit) > 0.82
end

function Perception.reset()
	for _, entry in active do
		restore(entry.model)
	end
	table.clear(active)
	table.clear(parts)
	table.clear(lights)
	table.clear(texts)
end

function Perception.apply(roomName: string, view: { Anomalies.ViewEntry })
	local wanted: { [string]: boolean } = {}
	for _, request in view do
		wanted[request.id] = true
		local entry = active[request.id]
		if entry then
			entry.target = request.intensity
			continue
		end
		local anomaly = Anomalies.byId[request.id]
		local model = anomaly and findObject(roomName, anomaly.objectId)
		if not anomaly or not model then
			warn("[Ashkew] Cannot show anomaly", request.id, "in", roomName)
			continue
		end
		snapshot(model)
		local new: Active = {
			anomaly = anomaly,
			model = model,
			centre = model:GetPivot().Position,
			shown = request.intensity, -- a fresh one appears during the blackout, at full strength for now
			target = request.intensity,
			applied = -1,
		}
		active[request.id] = new
		draw(new)
	end
	for id, entry in active do
		if not wanted[id] then
			restore(entry.model)
			active[id] = nil
		end
	end
	if next(active) == nil then
		Perception.reset()
	end
end

function Perception.start()
	RunService.Heartbeat:Connect(function(dt)
		for _, entry in active do
			local gap = entry.target - entry.shown
			if math.abs(gap) > 1e-4 then
				local speed = if watching(entry.centre) then WATCHED_SPEED else UNWATCHED_SPEED
				entry.shown += math.clamp(gap, -speed * dt, speed * dt)
			end
			if math.abs(entry.shown - entry.applied) >= STEP and entry.model.Parent then
				draw(entry)
			end
		end
	end)
end

return Perception
