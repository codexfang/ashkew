--!strict
-- Quick callouts, so a team can play without typing or voice chat. The server only passes
-- on which preset line was used and which object it was about, never free text.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Party = require(script.Parent.Party)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Callout = Remotes:WaitForChild("Callout") :: RemoteEvent
local Flashlight = Remotes:WaitForChild("Flashlight") :: RemoteEvent

local CalloutService = {}

local KINDS = 5
local COOLDOWN = 0.9
local last: { [Player]: number } = {}

function CalloutService.start()
	Callout.OnServerEvent:Connect(function(player, kind: unknown, objectId: unknown)
		if typeof(kind) ~= "number" or kind % 1 ~= 0 or kind < 1 or kind > KINDS then
			return
		end
		local now = os.clock()
		if now - (last[player] or 0) < COOLDOWN or Party.state(player) == "Lost" then
			return
		end
		last[player] = now

		-- Only names of real objects in the current room get through.
		local label = ""
		if typeof(objectId) == "string" then
			local room = Attr.stageRoom()
			local objects = room and room:FindFirstChild("Objects")
			local model = objects and objects:FindFirstChild(objectId)
			label = if model then Attr.string(model, "Label") else ""
		end
		Callout:FireAllClients(player, kind, label)
	end)

	Flashlight.OnServerEvent:Connect(function(player, on: unknown)
		if typeof(on) == "boolean" then
			player:SetAttribute("Flashlight", on)
		end
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return CalloutService
