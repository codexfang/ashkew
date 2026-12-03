--!strict
-- Every anomaly a player can perceive. Each one targets a single room object (by ObjectId)
-- and changes it on that player's client only. Nobody else sees the change.
--
-- Anomalies take an intensity from 0 to 1. Decoys stay at DECOY_INTENSITY forever; the
-- real anomaly starts there and creeps toward 1 as the meter rises. "Mine is getting
-- worse" is the tell players have to talk each other into trusting.

export type Anomaly = {
	id: string,
	objectId: string,
	description: string,
	apply: (model: Model, intensity: number) -> (),
}

-- What one client is told to render: which anomaly, and how strong.
export type ViewEntry = { id: string, intensity: number }

local DECOY_INTENSITY = 0.3

local function forEachPart(model: Model, fn: (BasePart) -> ())
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			fn(d)
		end
	end
end

local list: { Anomaly } = {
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
		id = "RedLamp",
		objectId = "Lamp",
		description = "The lamp glows red",
		apply = function(model, intensity)
			local shade = model:FindFirstChild("Shade") :: BasePart?
			if not shade then
				return
			end
			local red = Color3.fromRGB(200, 15, 15)
			shade.Color = shade.Color:Lerp(red, 0.4 + 0.6 * intensity)
			local glow = shade:FindFirstChild("Glow") :: PointLight?
			if glow then
				glow.Color = glow.Color:Lerp(Color3.fromRGB(255, 20, 20), 0.4 + 0.6 * intensity)
				glow.Brightness = 1.5 + 4.5 * intensity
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
		id = "DoorAjar",
		objectId = "Door",
		description = "The door is open",
		apply = function(model, intensity)
			-- Swing inward around the hinge on the door's right edge.
			local hinge = CFrame.new(10.5, 4.5, 11.8)
			local degrees = 20 + 70 * intensity
			local swing = hinge * CFrame.Angles(0, -math.rad(degrees), 0) * hinge:Inverse()
			model:PivotTo(swing * model:GetPivot())
		end,
	},
	{
		id = "ClockWrongTime",
		objectId = "Clock",
		description = "The clock shows the wrong time",
		apply = function(model, intensity)
			-- Spin both hands around the clock face's centre.
			local center = CFrame.new(15.85, 8, 0)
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

local byId: { [string]: Anomaly } = {}
for _, anomaly in list do
	byId[anomaly.id] = anomaly
end

return {
	list = list,
	byId = byId,
	DECOY_INTENSITY = DECOY_INTENSITY,
}
