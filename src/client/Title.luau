--!strict
-- The opening shot: a slow drift across the parking lot, the name of the game with its
-- letters slightly out of true, and the comfort options. Holds until the player starts.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Flashlights = require(script.Parent.Flashlights)
local Movement = require(script.Parent.Movement)
local Settings = require(script.Parent.Settings)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local Title = {}

function Title.start()
	local gui = Ui.screen("Title", 20, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local cover = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 9, Parent = gui })
	local shade = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui }, {
		Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1) }) }),
	})

	-- ASHKEW, each letter hung a little wrong.
	local row = Ui.new("Frame", { Position = UDim2.fromScale(0.07, 0.24), Size = UDim2.fromScale(0.6, 0.2), BackgroundTransparency = 1, Parent = gui })
	local tilts = { -2, 1, 3, -9, 4, 13 }
	Ui.new("UIAspectRatioConstraint", { AspectRatio = 4.6, Parent = row })
	local letters: { TextLabel } = {}
	for i, letter in string.split("ASHKEW", "") do
		table.insert(letters, Ui.label({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.08 + (i - 1) * 0.165, 0.5 + math.abs(tilts[i]) * 0.006), Size = UDim2.fromScale(0.24, 1),
			Font = Enum.Font.Antique, TextScaled = true, Rotation = tilts[i], Text = letter, Parent = row,
		}))
	end
	Ui.label({ Position = UDim2.fromScale(0.075, 0.45), Size = UDim2.fromScale(0.5, 0.04), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.BRASS, Text = "Nobody sees the same room.", Parent = gui })

	local function button(y: number, text: string): TextButton
		return Ui.new("TextButton", {
			Position = UDim2.fromScale(0.075, y), Size = UDim2.fromScale(0.34, 0.042), BackgroundTransparency = 1, Font = Ui.TYPE, TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.TEXT, Text = text, Parent = gui,
		})
	end
	local begin = button(0.6, "> Get out of the car")
	local flashing = button(0.72, "")
	local scares = button(0.77, "")
	flashing.TextColor3, scares.TextColor3 = Ui.DIM, Ui.DIM
	local function refresh()
		flashing.Text = "Flashing lights: " .. (if Settings.reduceFlashing then "reduced" else "on")
		scares.Text = "Loud jumpscares: " .. (if Settings.softScares then "softened" else "on")
	end
	refresh()
	flashing.Activated:Connect(function()
		Settings.reduceFlashing = not Settings.reduceFlashing
		refresh()
	end)
	scares.Activated:Connect(function()
		Settings.softScares = not Settings.softScares
		refresh()
	end)
	Ui.label({ Position = UDim2.fromScale(0.075, 0.9), Size = UDim2.fromScale(0.5, 0.026), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.DIM, Text = "1 to 4 guests. Best with headphones, and with people you trust.", Parent = gui })

	Movement.frozen = true
	UserInputService.MouseIconEnabled = true
	local start = os.clock()
	RunService:BindToRenderStep("AshkewTitle", Enum.RenderPriority.Camera.Value + 5, function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local t = os.clock() - start
		camera.CameraType = Enum.CameraType.Scriptable
		local eye = Vector3.new(30 - math.sin(t * 0.05) * 14, 5.5 + math.sin(t * 0.11) * 1.2, 84 - math.sin(t * 0.035) * 10)
		camera.CFrame = CFrame.lookAt(eye, Vector3.new(-32, 17, 57)) * CFrame.Angles(0, 0, math.rad(1.5 * math.sin(t * 0.13) - 2))
		camera.FieldOfView = 58
		for i, letter in letters do -- they never quite settle
			letter.Rotation = tilts[i] + math.noise(t * 0.4, i * 3.3) * 4
		end
	end)

	task.spawn(function()
		-- Hold the black until there is a motel to look at.
		workspace:WaitForChild("Lot", 60)
		task.wait(1)
		TweenService:Create(cover, TweenInfo.new(2.5), { BackgroundTransparency = 1 }):Play()
	end)

	local started = false
	local function go()
		if started or not workspace:FindFirstChild("Lot") then
			return
		end
		started = true
		Sounds.play("CarDoor", 0.8)
		cover.BackgroundTransparency = 0
		row.Visible, shade.Visible = false, false
		task.wait(1.1)
		RunService:UnbindFromRenderStep("AshkewTitle")
		UserInputService.MouseIconEnabled = false
		Movement.face(-Vector3.zAxis)
		Movement.begin()
		Flashlights.set(true)
		TweenService:Create(cover, TweenInfo.new(1.6), { BackgroundTransparency = 1 }):Play()
		for _, child in gui:GetChildren() do
			if child ~= cover then
				child:Destroy()
			end
		end
		task.wait(1.7)
		gui:Destroy()
	end
	begin.Activated:Connect(go)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA then
			go()
		end
	end)
end

return Title
