--!strict
-- Who is playing and what shape they are in. A player's state is published as the "State"
-- attribute so every client can read it:
--
--   Lot      in the parking lot, not in a run (also anybody who joined mid-run)
--   Alive    on their feet
--   Hidden   inside a wardrobe
--   Down     the Housekeeper caught them; a teammate can help them up
--   Lost     caught in the last hallway; watching the rest
--   Escaped  made it out

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local LeaveHiding = Remotes:WaitForChild("LeaveHiding") :: RemoteEvent
local WorldEvent = Remotes:WaitForChild("WorldEvent") :: RemoteEvent

local Party = {}

export type State = "Lot" | "Alive" | "Hidden" | "Down" | "Lost" | "Escaped"
export type Spot = { inside: CFrame, exit: CFrame, model: Model, s: number }

local lotSpawn = CFrame.new(0, 4, 60)
local checkpoint = lotSpawn
local hiding: { [Player]: Spot } = {}
local taken: { [Spot]: Player } = {}

function Party.state(player: Player): State
	return (player:GetAttribute("State") or "Lot") :: State
end

local function withState(...: State): { Player }
	local wanted = { ... }
	local found = {}
	for _, player in Players:GetPlayers() do
		if table.find(wanted, Party.state(player)) then
			table.insert(found, player)
		end
	end
	return found
end

-- Everybody still part of the run, whatever shape they are in.
function Party.inRun(): { Player }
	return withState("Alive", "Hidden", "Down")
end

-- Everybody who can still walk, look and vote.
function Party.active(): { Player }
	return withState("Alive", "Hidden")
end

function Party.waiting(): { Player }
	return withState("Lot")
end

function Party.withState(state: State): { Player }
	return withState(state)
end

function Party.root(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Party.position(player: Player): Vector3?
	local root = Party.root(player)
	return if root then root.Position else nil
end

local function place(player: Player, cf: CFrame, anchored: boolean)
	local root = Party.root(player)
	local character = player.Character
	if not root or not character then
		return
	end
	character:PivotTo(cf)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = anchored
end

local function clearPrompt(player: Player)
	local root = Party.root(player)
	local prompt = root and root:FindFirstChild("HelpPrompt")
	if prompt then
		prompt:Destroy()
	end
end

local function leaveSpot(player: Player): Spot?
	local spot = hiding[player]
	if spot then
		hiding[player] = nil
		taken[spot] = nil
		local prompt = spot.model:FindFirstChild("HidePrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Enabled = true
		end
	end
	return spot
end

local function set(player: Player, state: State)
	player:SetAttribute("State", state)
end

-- Where the run puts people who respawn, and where late joiners appear.
function Party.setCheckpoint(cf: CFrame)
	checkpoint = cf
end

function Party.getCheckpoint(): CFrame
	return checkpoint
end

function Party.setLotSpawn(cf: CFrame)
	lotSpawn = cf
end

local function spread(cf: CFrame, index: number): CFrame
	return cf * CFrame.new(((index - 1) % 2) * 3 - 1.5, 0, math.floor((index - 1) / 2) * 3)
end

function Party.bringTo(players: { Player }, cf: CFrame, state: State)
	for i, player in players do
		leaveSpot(player)
		clearPrompt(player)
		set(player, state)
		place(player, spread(cf, i), false)
		WorldEvent:FireClient(player, "Face", cf.LookVector)
	end
end

function Party.toLot(players: { Player })
	Party.bringTo(players, lotSpawn, "Lot")
end

function Party.enterRun(players: { Player })
	for _, player in players do
		set(player, "Alive")
	end
end

-- Hiding ---------------------------------------------------------------------------------

function Party.hide(player: Player, spot: Spot)
	if Party.state(player) ~= "Alive" or taken[spot] then
		return
	end
	hiding[player] = spot
	taken[spot] = player
	local prompt = spot.model:FindFirstChild("HidePrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = false
	end
	player:SetAttribute("HidingAt", spot.inside)
	place(player, spot.inside, true)
	set(player, "Hidden")
end

function Party.unhide(player: Player)
	local spot = leaveSpot(player)
	if spot and Party.state(player) == "Hidden" then
		set(player, "Alive")
		place(player, spot.exit, false)
	end
end

function Party.spotOf(player: Player): Spot?
	return hiding[player]
end

function Party.connectSpots(spots: { Spot })
	for _, spot in spots do
		local prompt = spot.model:FindFirstChild("HidePrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function(player)
				Party.hide(player, spot)
			end)
		end
	end
end

-- Caught and helped up ---------------------------------------------------------------------

function Party.down(player: Player)
	local spot = leaveSpot(player)
	local root = Party.root(player)
	if not root then
		return
	end
	local floor = if spot then spot.exit.Position else root.Position
	set(player, "Down")
	-- Lying on their back, facing the way they were going.
	place(player, CFrame.new(floor.X, 1.1, floor.Z) * root.CFrame.Rotation * CFrame.Angles(math.pi / 2, 0, 0), true)

	clearPrompt(player)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HelpPrompt"
	prompt.ActionText = "Help up"
	prompt.ObjectText = player.DisplayName
	prompt.HoldDuration = 2.2
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(helper)
		if helper ~= player and Party.state(helper) == "Alive" then
			Party.revive(player)
		end
	end)
end

function Party.revive(player: Player)
	if Party.state(player) ~= "Down" then
		return
	end
	clearPrompt(player)
	set(player, "Alive")
	local root = Party.root(player)
	if root then
		place(player, CFrame.new(root.Position.X, 3.4, root.Position.Z), false)
	end
end

function Party.lose(player: Player)
	leaveSpot(player)
	set(player, "Lost")
	local root = Party.root(player)
	if root then
		root.Anchored = true
	end
end

function Party.escape(player: Player)
	set(player, "Escaped")
	local root = Party.root(player)
	if root then
		root.Anchored = true
	end
end

-- Lifecycle --------------------------------------------------------------------------------

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	character:WaitForChild("HumanoidRootPart", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.JumpHeight = 0 -- nobody jumps their way out of this
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
		humanoid.NameDisplayDistance = 28
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath = true
	end
	task.wait() -- let the default spawn finish placing the character first
	leaveSpot(player)
	local state = Party.state(player)
	if state == "Lot" then
		place(player, lotSpawn, false)
	elseif state == "Lost" or state == "Escaped" then
		place(player, checkpoint, true)
	else -- reset mid-run: back at the last door
		set(player, "Alive")
		place(player, checkpoint, false)
	end
end

function Party.start()
	Players.RespawnTime = 2
	local function onPlayer(player: Player)
		set(player, "Lot")
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		leaveSpot(player)
	end)
	LeaveHiding.OnServerEvent:Connect(function(player)
		Party.unhide(player)
	end)
end

return Party
