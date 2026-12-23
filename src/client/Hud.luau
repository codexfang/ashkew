-- The player's HUD: round status + anomaly meter at the top, the vote panel at the bottom,
-- and a banner in the middle for stage reveals and the end-of-round result.
-- Everything is driven by server state; the HUD never decides anything itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Sounds = require(script.Parent.Sounds)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CastVote = Remotes:WaitForChild("CastVote") :: RemoteEvent
local VoteUpdate = Remotes:WaitForChild("VoteUpdate") :: RemoteEvent
local StageResult = Remotes:WaitForChild("StageResult") :: RemoteEvent

local Hud = {}

local COLORS = {
	panel = Color3.fromRGB(12, 12, 14),
	text = Color3.fromRGB(235, 230, 220),
	dim = Color3.fromRGB(150, 145, 140),
	button = Color3.fromRGB(45, 42, 40),
	selected = Color3.fromRGB(170, 35, 35),
	meterLow = Color3.fromRGB(210, 180, 90),
	meterHigh = Color3.fromRGB(200, 20, 20),
	good = Color3.fromRGB(120, 200, 130),
	bad = Color3.fromRGB(230, 80, 80),
}

local function new(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for key, value in props do
		(inst :: any)[key] = value
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	return inst
end

local function corner(radius: number): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, radius) })
end

-- UI ---------------------------------------------------------------------------------

local statusLabel: TextLabel
local meterFill: Frame
local votePanel: Frame
local voteHeader: TextLabel
local buttonRow: Frame
local banner: TextLabel

local function buildGui()
	local gui = new("ScreenGui", { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

	statusLabel = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 20,
		TextColor3 = COLORS.text,
		Text = "",
	})
	meterFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COLORS.meterLow, BorderSizePixel = 0 }, { corner(4) })
	local meterBack = new("Frame", {
		Size = UDim2.new(1, -24, 0, 10),
		Position = UDim2.fromOffset(12, 40),
		BackgroundColor3 = Color3.fromRGB(40, 38, 36),
		BorderSizePixel = 0,
	}, { corner(4), meterFill })
	new("Frame", {
		Name = "Top",
		Size = UDim2.fromOffset(380, 62),
		Position = UDim2.new(0.5, 0, 0, 12),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = COLORS.panel,
		BackgroundTransparency = 0.3,
		Parent = gui,
	}, { corner(8), statusLabel, meterBack })

	voteHeader = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 16,
		TextColor3 = COLORS.text,
		Text = "",
	})
	buttonRow = new("Frame", {
		Size = UDim2.new(1, -20, 0, 60),
		Position = UDim2.fromOffset(10, 34),
		BackgroundTransparency = 1,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.Name,
			Padding = UDim.new(0, 6),
		}),
	})
	votePanel = new("Frame", {
		Name = "Vote",
		Size = UDim2.fromOffset(660, 104),
		Position = UDim2.new(0.5, 0, 1, -20),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = COLORS.panel,
		BackgroundTransparency = 0.3,
		Visible = false,
		Parent = gui,
	}, { corner(8), voteHeader, buttonRow })

	banner = new("TextLabel", {
		Name = "Banner",
		Size = UDim2.fromOffset(720, 100),
		Position = UDim2.fromScale(0.5, 0.32),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = COLORS.panel,
		BackgroundTransparency = 0.15,
		Font = Enum.Font.GothamBold,
		TextSize = 24,
		TextWrapped = true,
		TextColor3 = COLORS.text,
		Visible = false,
		Parent = gui,
	}, { corner(10) })

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- State --------------------------------------------------------------------------------

local myVote: string? = nil
local voteState = { open = false, counts = {}, voted = 0, playerCount = 0, deadline = nil :: number? }
local buttons: { [string]: TextButton } = {}
local bannerToken = 0

local function showBanner(text: string, color: Color3, seconds: number?)
	bannerToken += 1
	local token = bannerToken
	banner.Text = text
	banner.TextColor3 = color
	banner.Visible = true
	if seconds then
		task.delay(seconds, function()
			if bannerToken == token then
				banner.Visible = false
			end
		end)
	end
end

local function hideBanner()
	bannerToken += 1
	banner.Visible = false
end

local function refreshButtons()
	for objectId, button in buttons do
		local count = voteState.counts[objectId] or 0
		button.Text = if count > 0 then string.format("%s\n%d", objectId, count) else objectId
		button.BackgroundColor3 = if myVote == objectId then COLORS.selected else COLORS.button
		button.AutoButtonColor = voteState.open
		button.TextTransparency = if voteState.open or myVote == objectId then 0 else 0.5
	end
end

local function ensureButtons()
	if next(buttons) then
		return
	end
	local room = workspace:WaitForChild("Room", 10)
	local objects = room and room:WaitForChild("Objects", 10)
	if not objects then
		return
	end
	for _, model in objects:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local objectId = model.Name
		local button: TextButton = new("TextButton", {
			Name = objectId,
			Size = UDim2.new(0, 84, 1, 0),
			BackgroundColor3 = COLORS.button,
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			TextColor3 = COLORS.text,
			Text = objectId,
			Parent = buttonRow,
		}, { corner(6) })
		button.Activated:Connect(function()
			Hud.castVote(objectId)
		end)
		buttons[objectId] = button
	end
	local count = 0
	for _ in buttons do
		count += 1
	end
	votePanel.Size = UDim2.fromOffset(math.max(660, count * 90 + 20), 104)
	refreshButtons()
end

-- Shared by the vote buttons and clicking objects in the room.
function Hud.castVote(objectId: string)
	if not voteState.open or myVote == objectId then
		return
	end
	myVote = objectId
	refreshButtons()
	Sounds.play("Vote", 0.5)
	CastVote:FireServer(objectId)
end

function Hud.isVoteOpen(): boolean
	return voteState.open == true and ReplicatedStorage:GetAttribute("Phase") == "Stage"
end

function Hud.getMyVote(): string?
	return myVote
end

local function refreshVoteHeader()
	if not voteState.open then
		voteHeader.Text = "Votes locked"
		return
	end
	local parts = { "Click the object that's wrong" }
	if voteState.voted > 0 then
		table.insert(parts, string.format("%d/%d voted", voteState.voted, voteState.playerCount))
	end
	if voteState.deadline then
		local left = math.max(0, math.ceil(voteState.deadline - workspace:GetServerTimeNow()))
		table.insert(parts, string.format("locks in %ds", left))
	end
	voteHeader.Text = table.concat(parts, "   ·   ")
end

local function refreshStatus()
	local phase = ReplicatedStorage:GetAttribute("Phase")
	local timeLeft = ReplicatedStorage:GetAttribute("TimeLeft") or 0
	local stage = ReplicatedStorage:GetAttribute("Stage") or 1
	local stageCount = ReplicatedStorage:GetAttribute("StageCount") or Config.AnomaliesToEscape

	if phase == "Waiting" then
		statusLabel.Text = "Waiting for players..."
	elseif phase == "Intermission" then
		statusLabel.Text = string.format("Checking in...  %ds", timeLeft)
	elseif phase == "Stage" then
		statusLabel.Text = string.format("Anomaly %d / %d   ·   %ds", stage, stageCount, timeLeft)
	elseif phase == "Escaped" then
		statusLabel.Text = "You checked out."
	elseif phase == "Folded" then
		statusLabel.Text = "The room folded."
	else
		statusLabel.Text = ""
	end

	votePanel.Visible = phase == "Stage"
	if phase == "Stage" then
		ensureButtons()
	end
end

local function refreshMeter()
	local meter = ReplicatedStorage:GetAttribute("Meter") or 0
	local t = math.clamp(meter / Config.MeterMax, 0, 1)
	meterFill.Size = UDim2.fromScale(t, 1)
	meterFill.BackgroundColor3 = COLORS.meterLow:Lerp(COLORS.meterHigh, t)
end

local function onPhaseChanged()
	local phase = ReplicatedStorage:GetAttribute("Phase")
	if phase == "Escaped" then
		showBanner("YOU CHECKED OUT\nEvery anomaly found. The room lets you go.", COLORS.good)
	elseif phase == "Folded" then
		showBanner("THE ROOM FOLDED\nYou trusted the wrong eyes.", COLORS.bad)
	elseif phase == "Intermission" or phase == "Waiting" then
		hideBanner()
	end
	refreshStatus()
end

-- Wiring -------------------------------------------------------------------------------

function Hud.start()
	buildGui()

	for _, name in { "TimeLeft", "Stage", "StageCount" } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refreshStatus)
	end
	ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(onPhaseChanged)
	ReplicatedStorage:GetAttributeChangedSignal("Meter"):Connect(refreshMeter)

	VoteUpdate.OnClientEvent:Connect(function(data)
		voteState = data
		voteState.counts = data.counts or {}
		-- A fresh, empty vote means a new stage started: forget the old choice.
		if data.open and data.voted == 0 then
			myVote = nil
		end
		refreshButtons()
		refreshVoteHeader()
	end)

	StageResult.OnClientEvent:Connect(function(result)
		local headline = if result.correct then "CORRECT" else "WRONG"
		local text = string.format(
			"%s  -  it was the %s.\nOnly %s saw it: %s",
			headline,
			result.objectId,
			result.holderName,
			string.lower(result.description)
		)
		showBanner(text, if result.correct then COLORS.good else COLORS.bad, Config.RevealSeconds)
	end)

	-- Keep the vote countdown ticking smoothly between server updates.
	RunService.Heartbeat:Connect(function()
		if votePanel.Visible and voteState.open and voteState.deadline then
			refreshVoteHeader()
		end
	end)

	onPhaseChanged()
	refreshMeter()
	refreshVoteHeader()
end

return Hud
