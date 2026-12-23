--!strict
-- Vote by looking at an object and clicking (or tapping it, or pulling the trigger).
-- What you are looking at is outlined; the object you voted for stays outlined red.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Attr = require(ReplicatedStorage.Shared.Attr)
local RoomKit = require(ReplicatedStorage.Shared.RoomKit)
local Hud = require(script.Parent.Hud)

local ObjectPicker = {}

local MAX_DISTANCE = 60

local hoverHighlight: Highlight
local voteHighlight: Highlight
local hovered: Model? = nil

local function makeHighlight(name: string, color: Color3, fill: number): Highlight
	local h = Instance.new("Highlight")
	h.Name = name
	h.FillColor = color
	h.FillTransparency = fill
	h.OutlineColor = color
	h.OutlineTransparency = 0.25
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return h
end

local function perceivableAncestor(instance: Instance): Model?
	local current: Instance? = instance
	while current and current ~= workspace do
		if current:IsA("Model") and CollectionService:HasTag(current, RoomKit.PERCEIVABLE_TAG) then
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
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	-- Things that are only there to be revealed later shouldn't catch the ray.
	for _ = 1, 6 do
		params.FilterDescendantsInstances = ignore
		local result = workspace:Raycast(ray.Origin, ray.Direction * MAX_DISTANCE, params)
		if not result then
			return nil
		elseif result.Instance.Transparency >= 0.99 then
			table.insert(ignore, result.Instance)
		else
			local direct = perceivableAncestor(result.Instance)
			if direct then
				return direct
			end
			-- A near miss still counts: small things like the bell are hard to hit exactly.
			local wide = workspace:Spherecast(ray.Origin + ray.Direction * 2, 0.55, ray.Direction * math.max(0.1, result.Distance - 2), params)
			return if wide and wide.Instance.Transparency < 0.99 then perceivableAncestor(wide.Instance) else nil
		end
	end
	return nil
end

local function centre(): Vector2
	local camera = workspace.CurrentCamera
	return if camera then camera.ViewportSize / 2 else Vector2.zero
end

local function currentObject(objectId: string): Model?
	local room = Attr.stageRoom()
	local objects = room and room:FindFirstChild("Objects")
	local model = objects and objects:FindFirstChild(objectId)
	return if model and model:IsA("Model") then model else nil
end

-- What the reticle is on right now, for callouts.
function ObjectPicker.current(): string?
	return if hovered then hovered.Name else nil
end

local function update()
	local phase = ReplicatedStorage:GetAttribute("Phase")
	local open = Hud.isVoteOpen()
	hovered = if phase == "Stage" or phase == "Study" then objectAt(centre()) else nil

	local myVote = Hud.getMyVote()
	local voted = if open and myVote then currentObject(myVote) else nil
	voteHighlight.Adornee = voted
	voteHighlight.Enabled = voted ~= nil

	local show = open and hovered ~= nil and hovered ~= voted
	hoverHighlight.Adornee = if show then hovered else nil
	hoverHighlight.Enabled = show
	Hud.setPointing(if open and hovered then hovered.Name else nil)
end

local function vote(model: Model?)
	if model then
		Hud.castVote(model.Name)
	end
end

function ObjectPicker.start()
	hoverHighlight = makeHighlight("HoverHighlight", Color3.fromRGB(240, 226, 196), 0.94)
	voteHighlight = makeHighlight("VoteHighlight", Color3.fromRGB(255, 52, 40), 0.86)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not Hud.isVoteOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			vote(hovered)
		end
	end)
	-- A tap is its own gesture, so dragging to look around never casts a vote.
	UserInputService.TouchTap:Connect(function(positions, gameProcessed)
		if not gameProcessed and Hud.isVoteOpen() and positions[1] then
			vote(objectAt(positions[1] + GuiService:GetGuiInset()))
		end
	end)
	RunService:BindToRenderStep("AshkewPicker", Enum.RenderPriority.Camera.Value + 4, update)
end

return ObjectPicker
