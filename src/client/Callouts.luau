--!strict
-- Quick lines for talking without a keyboard or microphone. Number keys on a computer,
-- D-pad on a gamepad, buttons on a phone (which also get run, torch and step-out).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Flashlights = require(script.Parent.Flashlights)
local Hud = require(script.Parent.Hud)
local Movement = require(script.Parent.Movement)
local ObjectPicker = require(script.Parent.ObjectPicker)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local Remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Callout") :: RemoteEvent

local Callouts = {}

type Line = { short: string, about: string?, plain: string, color: Color3, keys: { Enum.KeyCode } }
local LINES: { Line } = {
	{ short = "This is wrong", about = "The %s looks wrong to me.", plain = "Something looks wrong to me.", color = Ui.BRASS, keys = { Enum.KeyCode.One, Enum.KeyCode.DPadUp } },
	{ short = "Getting worse", about = "The %s is getting WORSE.", plain = "Mine is getting WORSE.", color = Ui.RED, keys = { Enum.KeyCode.Two, Enum.KeyCode.DPadRight } },
	{ short = "Looks normal", about = "The %s looks normal to me.", plain = "I don't see anything wrong.", color = Ui.GREEN, keys = { Enum.KeyCode.Three, Enum.KeyCode.DPadLeft } },
	{ short = "SHE'S HERE", plain = "SHE'S HERE. HIDE!", color = Ui.RED, keys = { Enum.KeyCode.Four, Enum.KeyCode.DPadDown } },
	{ short = "Go now", plain = "It's clear. Go, go!", color = Ui.GREEN, keys = { Enum.KeyCode.Five } },
}

local function say(kind: number)
	Remote:FireServer(kind, ObjectPicker.current())
end

local function touchControls(parent: Instance)
	local function button(text: string, size: UDim2, position: UDim2, anchor: Vector2, textSize: number): TextButton
		return Ui.new("TextButton", {
			Text = text, Size = size, Position = position, AnchorPoint = anchor, Font = Ui.TYPE, TextSize = textSize, TextColor3 = Ui.TEXT, TextWrapped = true,
			BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.45, AutoButtonColor = true, Parent = parent,
		}, { Ui.corner(10) })
	end
	local run = button("RUN", UDim2.fromOffset(84, 84), UDim2.new(1, -24, 1, -110), Vector2.new(1, 1), 22)
	run.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			Movement.sprintHeld = true
		end
	end)
	run.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			Movement.sprintHeld = false
		end
	end)
	button("TORCH", UDim2.fromOffset(72, 58), UDim2.new(1, -122, 1, -110), Vector2.new(1, 1), 16).Activated:Connect(Flashlights.toggle)
	local out = button("STEP OUT", UDim2.fromOffset(130, 58), UDim2.new(0.5, 0, 1, -120), Vector2.new(0.5, 1), 20)
	out.Activated:Connect(Movement.leaveHiding)
	RunService.Heartbeat:Connect(function()
		out.Visible = Players.LocalPlayer:GetAttribute("State") == "Hidden"
	end)
	for i, line in LINES do
		button(line.short, UDim2.fromOffset(112, 40), UDim2.new(0, 16, 0, 96 + (i - 1) * 46), Vector2.zero, 15).Activated:Connect(function()
			say(i)
		end)
	end
end

function Callouts.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		-- Right Shift or Left Alt + number is reserved for the Studio test shortcuts.
		if processed or (RunService:IsStudio() and (UserInputService:IsKeyDown(Enum.KeyCode.RightShift) or UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt))) then
			return
		end
		for i, line in LINES do
			if table.find(line.keys, input.KeyCode) then
				say(i)
			end
		end
	end)
	Remote.OnClientEvent:Connect(function(who: Player, kind: number, object: string)
		local line = LINES[kind]
		if line then
			local text = if line.about and object ~= "" then string.format(line.about, string.lower(object)) else line.plain
			Hud.say(who.DisplayName, text, line.color)
			Sounds.play(if kind == 4 then "Sting" else "Vote", 0.35, 1.2)
		end
	end)

	local gui = Ui.screen("Controls", 3, Players.LocalPlayer:WaitForChild("PlayerGui"))
	gui.Enabled = Movement.enabled
	RunService.Heartbeat:Connect(function()
		gui.Enabled = Movement.enabled
	end)
	if UserInputService.TouchEnabled then
		touchControls(gui)
	end
	if UserInputService.KeyboardEnabled then
		local help = Ui.label({
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24), Size = UDim2.fromOffset(300, 150), TextSize = 15, TextColor3 = Ui.DIM,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
			Text = "1  this looks wrong\n2  it's getting worse\n3  looks normal to me\n4  she's here\n5  go, it's clear\n\nF  torch     Shift  run", Parent = gui,
		}, { Ui.stroke(1.2) })
		-- Fades out once you've had time to read it a few times.
		task.delay(240, function()
			for i = 1, 20 do
				help.TextTransparency = i / 20
				task.wait(0.1)
			end
			help.Visible = false
		end)
	end
end

return Callouts
