--!strict
-- Typed reads of attributes. Anything missing, or of the wrong type, comes back as a default.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attr = {}

function Attr.number(from: Instance, name: string): number
	local value = from:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

function Attr.string(from: Instance, name: string): string
	local value = from:GetAttribute(name)
	return if typeof(value) == "string" then value else ""
end

function Attr.cframe(from: Instance, name: string): CFrame?
	local value = from:GetAttribute(name)
	return if typeof(value) == "CFrame" then value else nil
end

-- The run's own state, which the server keeps on ReplicatedStorage (see RoundService).
function Attr.phase(): string
	return Attr.string(ReplicatedStorage, "Phase")
end

function Attr.run(name: string): number
	return Attr.number(ReplicatedStorage, name)
end

-- The folder of the room currently being played, if there is one.
function Attr.stageRoom(): Instance?
	local level = workspace:FindFirstChild("Level")
	return level and level:FindFirstChild(Attr.string(ReplicatedStorage, "StageRoom"))
end

return Attr
