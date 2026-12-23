--!strict
-- Client entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Atmosphere = require(script.Parent.Atmosphere)
local Callouts = require(script.Parent.Callouts)
local DebugKeys = require(script.Parent.DebugKeys)
local Doors = require(script.Parent.Doors)
local FinaleFold = require(script.Parent.FinaleFold)
local Flashlights = require(script.Parent.Flashlights)
local HerClient = require(script.Parent.HerClient)
local Hud = require(script.Parent.Hud)
local Movement = require(script.Parent.Movement)
local ObjectPicker = require(script.Parent.ObjectPicker)
local Perception = require(script.Parent.Perception)
local Scares = require(script.Parent.Scares)
local Sounds = require(script.Parent.Sounds)
local Title = require(script.Parent.Title)
local Weather = require(script.Parent.Weather)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PerceptionAssigned = Remotes:WaitForChild("PerceptionAssigned") :: RemoteEvent
local ClientReady = Remotes:WaitForChild("ClientReady") :: RemoteEvent

-- No inventory or health bar: they only cover the picture.
for _, kind in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(kind, false)
	end)
end

-- Everything that works without the monster's parts starts first, so the title card is up
-- while the server is still building meshes.
Sounds.start() -- first, so everything else can play sounds right away
Atmosphere.start()
Movement.start()
Flashlights.start()
Title.start()
Weather.start()
Doors.start()
Perception.start()
Hud.start()
ObjectPicker.start()
Callouts.start()
FinaleFold.start()

PerceptionAssigned.OnClientEvent:Connect(function(room: string, view)
	Perception.apply(room, view)
	DebugKeys.showView(view)
end)
ClientReady:FireServer()

HerClient.start()
Scares.start()
DebugKeys.start()
print("[Ashkew] Client started")
