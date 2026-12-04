-- Studio-only test shortcuts. Hold Shift and press a number:
--   Shift+1  skip the current countdown (intermission / result screen)
--   Shift+2  add 25 to the anomaly meter
--   Shift+3  force the current stage to count as correct
--   Shift+4  force the current stage to count as wrong

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local DebugKeys = {}

local BINDINGS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.One] = "skip",
	[Enum.KeyCode.Two] = "meter",
	[Enum.KeyCode.Three] = "correct",
	[Enum.KeyCode.Four] = "wrong",
}

local function addHint()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DebugKeysHint"
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromOffset(320, 24)
	label.Position = UDim2.new(0, 10, 0, 122)
	label.BackgroundTransparency = 0.4
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.TextColor3 = Color3.fromRGB(200, 200, 200)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.Code
	label.TextSize = 12
	label.Text = " [debug] Shift+1 skip  2 meter  3 right  4 wrong"
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function DebugKeys.start()
	if not RunService:IsStudio() then
		return
	end
	local DebugCommand = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DebugCommand") :: RemoteEvent

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
			return
		end
		local command = BINDINGS[input.KeyCode]
		if command then
			DebugCommand:FireServer(command)
		end
	end)

	addHint()
end

return DebugKeys
