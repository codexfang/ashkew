--!strict
-- The player's HUD. Everything here is driven by server state; the HUD never decides
-- anything itself.
--
--   top      the anomaly meter as a neon NO VACANCY sign, and where you are in the run
--   middle   room title cards, stage reveals, the reticle and what you are pointing at
--   right    who has voted for what
--   left     quick callouts from the team
--   bottom   what you should be doing, and stamina
--   edges    a red vignette that closes in with her

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Attr = require(ReplicatedStorage.Shared.Attr)
local Config = require(ReplicatedStorage.Shared.Config)
local HerClient = require(script.Parent.HerClient)
local Movement = require(script.Parent.Movement)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CastVote = Remotes:WaitForChild("CastVote") :: RemoteEvent
local VoteUpdate = Remotes:WaitForChild("VoteUpdate") :: RemoteEvent
local StageResult = Remotes:WaitForChild("StageResult") :: RemoteEvent
local ReadNote = Remotes:WaitForChild("ReadNote") :: RemoteEvent
local RunSummary = Remotes:WaitForChild("RunSummary") :: RemoteEvent

local Hud = {}

local player = Players.LocalPlayer
local new, label = Ui.new, Ui.label

local screen: ScreenGui
local top: Frame
local letters: { TextLabel } = {}
local progress: TextLabel
local objective: TextLabel
local card: Frame
local cardTitle: TextLabel
local cardSub: TextLabel
local banner: TextLabel
local bannerSub: TextLabel
local reticle: Frame
local pointing: TextLabel
local votes: Frame
local voteHeader: TextLabel
local voteRows: Frame
local stamina: Frame
local feed: Frame
local vignette: { Frame } = {}
local paper: Frame
local paperTitle: TextLabel
local paperText: TextLabel
local bill: Frame
local billText: TextLabel

type VoteState = { open: boolean, votes: { [string]: { string } }, voted: number, playerCount: number, deadline: number? }
local voteState: VoteState = { open = false, votes = {}, voted = 0, playerCount = 0 }
local myVote: string? = nil

local function attribute(name: string): any
	return ReplicatedStorage:GetAttribute(name)
end

local function build()
	screen = Ui.screen("Hud", 2, player:WaitForChild("PlayerGui"))
	new("UIScale", { Name = "Scale", Parent = screen })

	-- Vignette: four soft edges rather than an image.
	for _, side in {
		{ UDim2.fromScale(1, 0.4), UDim2.fromScale(0, 0), 90 },
		{ UDim2.fromScale(1, 0.4), UDim2.fromScale(0, 0.6), -90 },
		{ UDim2.fromScale(0.34, 1), UDim2.fromScale(0, 0), 0 },
		{ UDim2.fromScale(0.34, 1), UDim2.fromScale(0.66, 0), 180 },
	} :: { { any } } do
		table.insert(vignette, new("Frame", {
			Size = side[1], Position = side[2], BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 0, Parent = screen,
		}, { new("UIGradient", { Rotation = side[3], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.5, 0.82), NumberSequenceKeypoint.new(1, 1) }) }) }))
	end

	-- NO VACANCY. The letters light up red as the meter fills; when NO comes on, it's over.
	top = new("Frame", { Name = "Top", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 46), Size = UDim2.fromOffset(300, 58), BackgroundTransparency = 1, Visible = false, Parent = screen })
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = top }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 3) }),
	})
	for i, letter in { "N", "O", " ", "V", "A", "C", "A", "N", "C", "Y" } do
		local l = label({ Size = UDim2.fromOffset(if letter == " " then 10 else 22, 30), Font = Ui.SIGN, TextSize = 24, Text = letter, LayoutOrder = i, Parent = row }, { Ui.stroke(2, 0.5) })
		if letter ~= " " then
			table.insert(letters, l)
		end
	end
	progress = label({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 34), TextSize = 17, TextColor3 = Ui.DIM, Parent = top }, { Ui.stroke(1.5) })

	-- Room title card.
	card = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(700, 120), BackgroundTransparency = 1, Visible = false, Parent = screen })
	cardTitle = label({ Size = UDim2.new(1, 0, 0, 66), TextSize = 58, Parent = card }, { Ui.stroke(2) })
	cardSub = label({ Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 70), TextSize = 22, TextColor3 = Ui.BRASS, Parent = card }, { Ui.stroke(1.5) })

	banner = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(820, 60), TextSize = 46, Visible = false, Parent = screen }, { Ui.stroke(2) })
	bannerSub = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.36, 34), Size = UDim2.fromOffset(820, 60), TextSize = 21, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Visible = false, Parent = screen }, { Ui.stroke(1.5) })

	reticle = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = Ui.TEXT, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, Parent = screen }, { Ui.corner(4) })
	pointing = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 18), Size = UDim2.fromOffset(420, 44), TextSize = 20, TextYAlignment = Enum.TextYAlignment.Top, Parent = screen }, { Ui.stroke(1.5) })

	-- Votes, bottom right.
	votes = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0), Size = UDim2.fromOffset(270, 200), BackgroundTransparency = 1, Visible = false, Parent = screen })
	voteHeader = label({ Size = UDim2.new(1, 0, 0, 24), TextSize = 18, TextColor3 = Ui.BRASS, TextXAlignment = Enum.TextXAlignment.Right, Parent = votes }, { Ui.stroke(1.5) })
	voteRows = new("Frame", { Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 1, -28), BackgroundTransparency = 1, Parent = votes }, {
		new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right }),
	})

	objective = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -58), Size = UDim2.fromOffset(900, 52), TextSize = 22, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, Parent = screen }, { Ui.stroke(1.5) })
	stamina = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(220, 3), BackgroundColor3 = Ui.TEXT, BorderSizePixel = 0, Parent = screen })

	feed = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 0.72, 0), Size = UDim2.fromOffset(420, 180), BackgroundTransparency = 1, Parent = screen }, {
		new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	-- A note, held up to the light.
	paper = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 480), Rotation = -1.6, BackgroundColor3 = Ui.PAPER, BorderSizePixel = 0, Visible = false, ZIndex = 5, Parent = screen }, {
		new("UIGradient", { Rotation = 70, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 178, 142)) }),
	})
	paperTitle = label({ Position = UDim2.fromOffset(34, 28), Size = UDim2.new(1, -68, 0, 30), TextSize = 22, TextColor3 = Color3.fromRGB(140, 34, 26), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = paper })
	paperText = label({ Position = UDim2.fromOffset(34, 74), Size = UDim2.new(1, -68, 1, -120), TextSize = 19, TextColor3 = Ui.INK, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6, Parent = paper })
	label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(300, 20), TextSize = 14, TextColor3 = Color3.fromRGB(120, 100, 78), Text = "walk away to put it down", ZIndex = 6, Parent = paper })

	-- The bill, at the end of the night.
	bill = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(440, 430), Rotation = 1, BackgroundColor3 = Ui.PAPER, BorderSizePixel = 0, Visible = false, ZIndex = 5, Parent = screen }, {
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(206, 190, 156)) }),
	})
	billText = label({ Position = UDim2.fromOffset(32, 26), Size = UDim2.new(1, -64, 1, -52), TextSize = 19, TextColor3 = Ui.INK, TextWrapped = true, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6, Parent = bill })
end

-- Voting --------------------------------------------------------------------------------------

function Hud.isVoteOpen(): boolean
	return voteState.open and attribute("Phase") == "Stage"
end

function Hud.getMyVote(): string?
	return myVote
end

local function labelFor(objectId: string): string
	local room = Attr.stageRoom()
	local objects = room and room:FindFirstChild("Objects")
	local model = objects and objects:FindFirstChild(objectId)
	local text = if model then Attr.string(model, "Label") else ""
	return if text == "" then objectId else text
end

function Hud.castVote(objectId: string)
	if not Hud.isVoteOpen() or myVote == objectId then
		return
	end
	myVote = objectId
	Sounds.play("Vote", 0.5)
	CastVote:FireServer(objectId)
end

local function refreshVotes()
	for _, child in voteRows:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	for objectId, names in voteState.votes do
		label({
			Size = UDim2.new(1, 0, 0, 24),
			TextSize = 19,
			RichText = true,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if objectId == myVote then Ui.RED else Ui.TEXT,
			Text = string.format('%s  <font color="#9e9482">%s</font>', labelFor(objectId), table.concat(names, ", ")),
			Parent = voteRows,
		}, { Ui.stroke(1.5) })
	end
end

local function refreshVoteHeader()
	if not voteState.open then
		voteHeader.Text = "votes locked"
	elseif voteState.deadline then
		voteHeader.Text = string.format("locks in %d", math.max(0, math.ceil(voteState.deadline - workspace:GetServerTimeNow())))
	else
		voteHeader.Text = "nobody has voted"
	end
end

-- Messages -------------------------------------------------------------------------------------

local bannerToken = 0
local function showBanner(title: string, text: string, color: Color3, seconds: number)
	bannerToken += 1
	local token = bannerToken
	banner.Text, bannerSub.Text = title, text
	banner.TextColor3 = color
	banner.Visible, bannerSub.Visible = true, true
	task.delay(seconds, function()
		if bannerToken == token then
			banner.Visible, bannerSub.Visible = false, false
		end
	end)
end

local cardToken = 0
local function showCard(title: string, sub: string)
	cardToken += 1
	local token = cardToken
	cardTitle.Text, cardSub.Text = title, sub
	cardTitle.TextTransparency, cardSub.TextTransparency = 1, 1
	card.Visible = true
	Sounds.play("Card", 0.4, 0.8)
	local slow = TweenInfo.new(1.1, Enum.EasingStyle.Sine)
	TweenService:Create(cardTitle, slow, { TextTransparency = 0 }):Play()
	TweenService:Create(cardSub, slow, { TextTransparency = 0 }):Play()
	task.delay(4.2, function()
		if cardToken == token then
			TweenService:Create(cardTitle, slow, { TextTransparency = 1 }):Play()
			TweenService:Create(cardSub, slow, { TextTransparency = 1 }):Play()
			task.wait(1.2)
			if cardToken == token then
				card.Visible = false
			end
		end
	end)
end

local feedOrder = 0
function Hud.say(who: string, text: string, color: Color3)
	feedOrder += 1
	local line = label({
		Size = UDim2.new(1, 0, 0, 26),
		TextSize = 20,
		LayoutOrder = feedOrder,
		RichText = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		Text = who .. ": " .. text,
		Parent = feed,
	}, { Ui.stroke(1.5) })
	task.delay(8, function()
		line:Destroy()
	end)
end

-- What the reticle is on, set by ObjectPicker each frame.
function Hud.setPointing(objectId: string?)
	if not objectId then
		pointing.Text = ""
		reticle.Size = UDim2.fromOffset(5, 5)
		return
	end
	local key = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "tap" elseif UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then "RT" else "click"
	pointing.Text = labelFor(objectId) .. (if myVote == objectId then "\nyour answer" else "\n" .. key .. " if this is the one getting worse")
	reticle.Size = UDim2.fromOffset(9, 9)
end

-- Objective line ------------------------------------------------------------------------------------

local function seerLine(): string?
	local id = attribute("Seer") or 0
	if id == 0 then
		return nil
	elseif id == player.UserId then
		return if #Players:GetPlayers() > 1
			then "ONLY YOU CAN SEE HER. Keep her in sight to slow her down, and tell the others where she is."
			else "SHE IS IN THE HALL. Keep looking at her and she slows down. Break her sight to lose her."
	end
	local seer = Players:GetPlayerByUserId(id)
	return string.format("%s can see her. You can't. Listen to them.", if seer then seer.DisplayName else "Someone")
end

local function objectiveText(): (string, Color3)
	local phase = attribute("Phase")
	local state = player:GetAttribute("State")
	if state == "Down" then
		return if #Players:GetPlayers() > 1 then "She caught you. Somebody has to help you up." else "She caught you.", Ui.RED
	elseif state == "Lost" then
		return "You are staying at the Starlight.", Ui.RED
	elseif state == "Hidden" then
		return "Hidden. Press E or Space to step out.", Ui.TEXT
	elseif phase == "Lobby" then
		return if attribute("Ready") then "Ring the night bell by the office door to check in." else "The motel is getting your room ready...", Ui.TEXT
	elseif phase == "Countdown" then
		return string.format("Checking in... %d", attribute("TimeLeft") or 0), Ui.BRASS
	elseif state == "Lot" and phase ~= "Escaped" and phase ~= "Folded" then
		return "A party is already inside. You'll join them at the next room.", Ui.DIM
	elseif phase == "Study" then
		return "Remember this room. Something in it is about to go wrong.", Ui.TEXT
	elseif phase == "Stage" then
		if #Players:GetPlayers() > 1 then
			return "One of you is seeing the real one. It keeps getting worse. The rest don't. Talk.", Ui.TEXT
		end
		return "Some things are wrong. Only one of them keeps getting worse. Look away, then look back.", Ui.TEXT
	elseif phase == "Crossing" then
		local left = attribute("TimeLeft") or 0
		if left > 0 then
			return string.format("Everyone into %s! Door shuts in %d", attribute("RoomName") or "the room", left), Ui.BRASS
		end
		local line = seerLine()
		if line then
			return line, if attribute("Seer") == player.UserId then Ui.RED else Ui.TEXT
		end
		return string.format("Go on through to %s.", attribute("RoomName") or "the next room"), Ui.TEXT
	elseif phase == "Chase" then
		return "RUN", Ui.RED
	end
	return "", Ui.TEXT
end

local function refreshProgress()
	local phase = attribute("Phase")
	local inside = phase ~= "Lobby" and phase ~= "Countdown" and phase ~= nil and phase ~= "Escaped" and phase ~= "Folded"
	top.Visible = inside
	local timer = attribute("TimeLeft") or 0
	local text = string.format("room %d of %d", attribute("Stage") or 0, attribute("StageCount") or 0)
	if phase == "Chase" then
		text = "check out"
	elseif (phase == "Stage" or phase == "Study") and timer > 0 then
		text ..= string.format("   ·   %d:%02d", timer // 60, timer % 60)
	end
	progress.Text = text
	votes.Visible = phase == "Stage"
end

local function refreshMeter()
	local t = math.clamp((attribute("Meter") or 0) / Config.MeterMax, 0, 1)
	-- V A C A N C Y fill first, then N and O for the last stretch.
	local order = { 3, 4, 5, 6, 7, 8, 9, 1, 2 }
	local lit = t * #order
	for rank, index in order do
		local on = math.clamp(lit - (rank - 1), 0, 1)
		local l = letters[index]
		l.TextColor3 = Color3.fromRGB(128, 116, 104):Lerp(Ui.RED, on)
		l.TextTransparency = 0.25 * (1 - on)
	end
end

local function onPhase()
	local phase = attribute("Phase")
	if phase == "Study" then
		showCard(attribute("RoomName") or "", attribute("RoomSub") or "")
		bill.Visible = false
	elseif phase == "Chase" then
		showCard("CHECK OUT", "Don't look back")
	elseif phase == "Lobby" or phase == "Countdown" then
		bill.Visible = false
	end
	if phase ~= "Stage" then
		paper.Visible = false
	end
	refreshProgress()
end

local noteFrom: Vector3? = nil

function Hud.start()
	build()

	for _, name in { "TimeLeft", "Stage", "StageCount" } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refreshProgress)
	end
	ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(onPhase)
	ReplicatedStorage:GetAttributeChangedSignal("Meter"):Connect(refreshMeter)
	ReplicatedStorage:GetAttributeChangedSignal("Seer"):Connect(function()
		if attribute("Seer") == player.UserId then
			Sounds.play("Sting", 0.6)
			showBanner(if #Players:GetPlayers() > 1 then "ONLY YOU CAN SEE HER" else "SHE IS IN THE HALL", "She hates being looked at.", Ui.RED, 4)
		end
	end)

	VoteUpdate.OnClientEvent:Connect(function(data: VoteState)
		voteState = data
		-- A fresh, empty vote means a new stage started: forget the old choice.
		if data.open and data.voted == 0 then
			myVote = nil
		end
		refreshVotes()
		refreshVoteHeader()
	end)

	StageResult.OnClientEvent:Connect(function(result)
		local seen = if result.holderId == player.UserId then "You were the one seeing it." else string.format("%s was the one seeing it.", result.holderName)
		if #Players:GetPlayers() == 1 then
			seen = ""
		end
		showBanner(
			if result.correct then "THAT WAS IT" else "THAT WASN'T IT",
			result.description .. ".\n" .. seen,
			if result.correct then Ui.GREEN else Ui.RED,
			Config.RevealSeconds
		)
	end)

	ReadNote.OnClientEvent:Connect(function(title: string, text: string)
		paperTitle.Text, paperText.Text = title, text
		paper.Visible = true
		Sounds.play("Paper", 0.5)
		local camera = workspace.CurrentCamera
		noteFrom = if camera then camera.CFrame.Position else nil
	end)

	RunSummary.OnClientEvent:Connect(function(s)
		local lines = {
			'<font size="30">STARLIGHT MOTEL</font>',
			"Route 9  ·  open all night",
			"------------------------------",
			string.format("Length of stay . . . . %d:%02d", s.seconds // 60, s.seconds % 60),
			string.format("Wrong answers  . . . . . . %d", s.wrongVotes),
			string.format("Times caught . . . . . . . %d", s.caught),
			string.format("Notes read . . . . . . %d of %d", s.notes, s.noteCount),
			"------------------------------",
		}
		for _, guest in s.players do
			local name = string.gsub(guest.name, "[<>&]", "") -- rich text is on
			table.insert(lines, string.format("%s . . . %s", name, if guest.escaped then "checked out" else '<font color="#a01c14">still here</font>'))
		end
		table.insert(lines, "------------------------------")
		table.insert(lines, if s.escaped then "Thank you for staying with us.\nYour room will be kept as you left it." else '<font size="26" color="#a01c14">NO VACANCY</font>\nYour stay has been extended.')
		billText.Text = table.concat(lines, "\n")
		task.wait(1.4)
		bill.Visible = true
		Sounds.play("Paper", 0.5, 0.8)
	end)

	RunService.Heartbeat:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if camera then
			-- Designed at 1080p; phones get slightly bigger type than a straight scale would give.
			local scale = screen:FindFirstChild("Scale") :: UIScale?
			if scale then
				scale.Scale = math.clamp(camera.ViewportSize.Y / 960, 0.55, 1.6)
			end
			if paper.Visible and noteFrom and (camera.CFrame.Position - noteFrom).Magnitude > 4 then
				paper.Visible = false
			end
		end

		local text, color = objectiveText()
		objective.Text, objective.TextColor3 = text, color
		if votes.Visible and voteState.open then
			refreshVoteHeader()
		end

		local s = Movement.stamina
		local fade = if s > 0.995 then 1 else 0.25
		stamina.BackgroundTransparency += (fade - stamina.BackgroundTransparency) * math.min(1, dt * 5)
		stamina.Size = UDim2.fromOffset(220 * s, 3)
		stamina.BackgroundColor3 = Ui.RED:Lerp(Ui.TEXT, math.clamp(s * 2, 0, 1))

		screen.Enabled = Movement.enabled -- nothing over the title card
		reticle.Visible = Movement.enabled and not paper.Visible and not bill.Visible

		local meter = math.clamp((attribute("Meter") or 0) / Config.MeterMax, 0, 1)
		if not top.Visible then
			meter = 0
		end
		local close = HerClient.closeness
		local red = Color3.fromRGB(110, 6, 4)
		for _, edge in vignette do
			edge.BackgroundColor3 = Color3.new(0, 0, 0):Lerp(red, close * (0.7 + 0.3 * math.sin(os.clock() * 7)))
			edge.BackgroundTransparency = 0.6 - 0.5 * math.max(close, meter * 0.6)
		end
	end)

	onPhase()
	refreshMeter()
end

return Hud
