--!strict
-- Studio-only test shortcuts. In a published game this never connects, so the
-- DebugCommand remote does nothing even if an exploiter fires it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RoundService = require(script.Parent.RoundService)

local DebugCommand = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DebugCommand") :: RemoteEvent

local DebugService = {}

local commands: { [string]: () -> () } = {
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
}

function DebugService.start()
	if not RunService:IsStudio() then
		return
	end
	DebugCommand.OnServerEvent:Connect(function(player, name: unknown)
		local command = if typeof(name) == "string" then commands[name] else nil
		if command then
			print(string.format("[Ashkew][debug] %s ran %s", player.Name, name :: string))
			command()
		end
	end)
end

return DebugService
