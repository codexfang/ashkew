--!strict
-- Studio-only test shortcuts. In a published game this never connects, so the
-- DebugCommand remote does nothing even if an exploiter fires it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Party = require(script.Parent.Party)
local RoundService = require(script.Parent.RoundService)

local DebugCommand = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DebugCommand") :: RemoteEvent

local DebugService = {}

-- Drops you just inside whichever room you are supposed to be walking to.
local function warp(player: Player)
	local level = workspace:FindFirstChild("Level")
	local index = Attr.run("Stage") + 1
	for _, folder in if level then level:GetChildren() else {} do
		if string.match(folder.Name, "^Room" .. index .. "_") then
			for _, gate in folder:GetChildren() do
				local hinge = if gate.Name == "Gate" then Attr.cframe(gate, "Hinge") else nil
				if hinge then -- the way in is always the first gate
					Party.bringTo({ player }, hinge * CFrame.new(2, 3, -8), "Alive")
					return
				end
			end
		end
	end
end

-- Drops you at the near end of the hall you are supposed to be walking down.
local function hall(player: Player)
	Party.bringTo({ player }, Party.getCheckpoint() * CFrame.new(0, 0, -3), "Alive")
end

local commands: { [string]: (player: Player) -> () } = {
	skip = function()
		RoundService.debugSkipCountdown()
	end,
	meter = function()
		RoundService.debugAddMeter(25)
	end,
	correct = function()
		RoundService.resolveStage(true)
	end,
	wrong = function()
		RoundService.resolveStage(false)
	end,
	checkin = function()
		RoundService.checkIn()
	end,
	warp = warp,
	hall = hall,
}

function DebugService.start()
	if not RunService:IsStudio() then
		return
	end
	DebugCommand.OnServerEvent:Connect(function(player, name: unknown)
		local command = if typeof(name) == "string" then commands[name] else nil
		if command then
			print(string.format("[Ashkew][debug] %s ran %s", player.Name, name :: string))
			command(player)
		end
	end)
end

return DebugService
