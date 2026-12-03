-- Vote by clicking (or tapping) objects in the room instead of only using the buttons.
-- Hovering an object outlines it white; the object you voted for stays outlined red.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)

local ObjectPicker = {}

local PERCEIVABLE_TAG = "Perceivable"
local MAX_DISTANCE = 60

local hoverHighlight: Highlight
local voteHighlight: Highlight

local function makeHighlight(name: string, outline: Color3, fillTransparency: number): Highlight
	local h = Instance.new("Highlight")
	h.Name = name
	h.FillColor = outline
	h.FillTransparency = fillTransparency
	h.OutlineColor = outline
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return h
end

local function perceivableAncestor(instance: Instance): Model?
	local current: Instance? = instance
	while current and current ~= workspace do
		if current:IsA("Model") and CollectionService:HasTag(current, PERCEIVABLE_TAG) then
			return current
		end
		current = current.Parent
	end
	return nil
end

-- Raycasts from the camera through a screen point and returns the room object hit, if any.
local function objectAt(screenPoint: Vector2): Model?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local character = Players.LocalPlayer.Character
	params.FilterDescendantsInstances = if character then { character } else {}

	local result = workspace:Raycast(ray.Origin, ray.Direction * MAX_DISTANCE, params)
	return if result then perceivableAncestor(result.Instance) else nil
end

local function findObject(objectId: string): Model?
	local room = workspace:FindFirstChild("Room")
	local objects = room and room:FindFirstChild("Objects")
	local model = objects and objects:FindFirstChild(objectId)
	return if model and model:IsA("Model") then model else nil
end

local function update()
	local open = Hud.isVoteOpen()

	local myVote = Hud.getMyVote()
	local voted = if open and myVote then findObject(myVote) else nil
	voteHighlight.Adornee = voted
	voteHighlight.Enabled = voted ~= nil

	-- Touch screens have no hover, so only outline under a mouse.
	local hovered = if open and UserInputService.MouseEnabled then objectAt(UserInputService:GetMouseLocation()) else nil
	if hovered == voted then
		hovered = nil -- the red outline already covers it
	end
	hoverHighlight.Adornee = hovered
	hoverHighlight.Enabled = hovered ~= nil
end

function ObjectPicker.start()
	hoverHighlight = makeHighlight("HoverHighlight", Color3.fromRGB(240, 235, 225), 0.85)
	voteHighlight = makeHighlight("VoteHighlight", Color3.fromRGB(200, 30, 30), 0.7)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not Hud.isVoteOpen() then
			return
		end
		local isClick = input.UserInputType == Enum.UserInputType.MouseButton1
		local isTap = input.UserInputType == Enum.UserInputType.Touch
		if not (isClick or isTap) then
			return
		end
		-- Mouse position includes the top bar inset; touch positions do not.
		local point = if isClick
			then UserInputService:GetMouseLocation()
			else Vector2.new(input.Position.X, input.Position.Y) + game:GetService("GuiService"):GetGuiInset()
		local model = objectAt(point)
		if model then
			Hud.castVote(model.Name)
		end
	end)

	RunService.RenderStepped:Connect(update)
end

return ObjectPicker
