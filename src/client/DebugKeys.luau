--!strict
-- Studio-only test shortcuts. Hold Right Shift (or Left Alt / Option) and press a key:
--   1  skip the current wait            5  check in
--   2  add 25 to the anomaly meter      6  jump to the next room
--   3  count this stage as correct      7  play the jumpscare
--   4  count this stage as wrong        8  jump into the current hall
--
-- The corner label also shows what this client was told to see, so two test windows can be
-- compared side by side. Real players never get any of this.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Anomalies = require(ReplicatedStorage.Shared.Anomalies)
local HerClient = require(script.Parent.HerClient)

local DebugKeys = {}

local BINDINGS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.One] = "skip",
	[Enum.KeyCode.Two] = "meter",
	[Enum.KeyCode.Three] = "correct",
	[Enum.KeyCode.Four] = "wrong",
	[Enum.KeyCode.Five] = "checkin",
	[Enum.KeyCode.Six] = "warp",
	[Enum.KeyCode.Eight] = "hall",
}

local label: TextLabel? = nil

function DebugKeys.showView(view: { Anomalies.ViewEntry })
	local current = label
	if not current then
		return
	end
	local names = {}
	for _, entry in view do
		local anomaly = Anomalies.byId[entry.id]
		table.insert(names, string.format("%s %d%%", if anomaly then anomaly.description else entry.id, math.floor(entry.intensity * 100)))
	end
	current.Text = " [debug] Alt + 1 skip  2 meter  3 right  4 wrong  5 check in  6 warp  7 scare  8 hall\n view: " .. (if #names > 0 then table.concat(names, ", ") else "normal")
end

function DebugKeys.start()
	if not RunService:IsStudio() then
		return
	end
	local DebugCommand = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DebugCommand") :: RemoteEvent

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		local held = UserInputService:IsKeyDown(Enum.KeyCode.RightShift) or UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
		if gameProcessed or not held then
			return
		end
		if input.KeyCode == Enum.KeyCode.Seven then
			HerClient.jumpscare()
		end
		local command = BINDINGS[input.KeyCode]
		if command then
			DebugCommand:FireServer(command)
		end
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "DebugHint"
	gui.ResetOnSpawn = false
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromOffset(620, 34)
	text.Position = UDim2.fromOffset(10, 6)
	text.BackgroundTransparency = 0.5
	text.BackgroundColor3 = Color3.new(0, 0, 0)
	text.TextColor3 = Color3.fromRGB(200, 200, 200)
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Font = Enum.Font.Code
	text.TextSize = 12
	text.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	label = text
	DebugKeys.showView({})
end

return DebugKeys
