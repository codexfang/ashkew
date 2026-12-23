--!strict
-- The quiet stuff: every so often, something small happens near you. Each player gets
-- their own, at their own times, so "did you hear that?" is usually answered with no.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Atmosphere = require(script.Parent.Atmosphere)
local Config = require(ReplicatedStorage.Shared.Config)
local HerClient = require(script.Parent.HerClient)
local Sounds = require(script.Parent.Sounds)

local Scares = {}

-- A point near the player but out of sight: behind, or off to one side.
local function behind(distance: number): Vector3?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local angle = math.pi + (math.random() - 0.5) * 2
	local flat = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	if flat.Magnitude < 0.05 then
		return nil
	end
	return camera.CFrame.Position + CFrame.Angles(0, angle, 0):VectorToWorldSpace(flat.Unit) * distance
end

local function noise(name: string, distance: number, volume: number, pitch: number): () -> ()
	return function()
		local at = behind(distance)
		if at then
			Sounds.playAt(name, at, volume, pitch * (0.92 + math.random() * 0.16))
		end
	end
end

type Scare = { weight: number, from: number, run: () -> () } -- `from`: lowest meter fraction it can happen at
local list: { Scare } = {
	{ weight = 3, from = 0, run = noise("Knock", 16, 0.7, 0.9) },
	{ weight = 3, from = 0, run = noise("Creak", 12, 0.6, 0.85) },
	{ weight = 2, from = 0, run = noise("Drip", 10, 0.6, 1) },
	{ weight = 2, from = 0.1, run = noise("Whisper", 7, 0.7, 1) },
	{ weight = 1, from = 0.1, run = noise("Phone", 24, 0.4, 0.9) },
	{ weight = 2, from = 0.15, run = noise("Cart", 26, 0.6, 0.8) },
	{ weight = 2, from = 0.25, run = noise("HerBreath", 5, 0.8, 0.9) },
	{ weight = 2, from = 0.2, run = Atmosphere.flicker },
	{
		-- At the very edge of your view, gone when you turn.
		weight = 3,
		from = 0.2,
		run = function()
			local side = if math.random() < 0.5 then -1 else 1
			if HerClient.appear(15, side * 0.85, 0.8) then
				Sounds.play("Sting", 0.22, 0.8)
			end
		end,
	},
}

local function pick(meter: number): Scare?
	local total = 0
	for _, scare in list do
		if meter >= scare.from then
			total += scare.weight
		end
	end
	local roll = math.random() * total
	for _, scare in list do
		if meter >= scare.from then
			roll -= scare.weight
			if roll <= 0 then
				return scare
			end
		end
	end
	return nil
end

function Scares.start()
	task.spawn(function()
		while true do
			local meter = math.clamp(Attr.run("Meter") / Config.MeterMax, 0, 1)
			task.wait((34 - 20 * meter) * (0.6 + math.random() * 0.8))
			local phase = ReplicatedStorage:GetAttribute("Phase")
			if phase == "Study" or phase == "Stage" or phase == "Crossing" then
				local scare = pick(meter)
				if scare then
					scare.run()
				end
			end
		end
	end)

	-- The figure in the upstairs window of the motel is never there once you get close.
	task.spawn(function()
		while true do
			task.wait(0.5)
			local camera = workspace.CurrentCamera
			if camera then
				for _, piece in CollectionService:GetTagged("LotWatcher") do
					if piece:IsA("BasePart") then
						local near = (piece.Position - camera.CFrame.Position).Magnitude < 46
						if near and piece.Transparency < 1 then
							piece.Transparency = 1
							if math.random() < 0.5 then
								Atmosphere.flicker()
							end
						elseif not near and ReplicatedStorage:GetAttribute("Phase") == "Lobby" and piece.Transparency == 1 and math.random() < 0.04 then
							piece.Transparency = 0
						end
					end
				end
			end
		end
	end)
end

return Scares
