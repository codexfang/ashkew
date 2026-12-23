--!strict
-- Remembers how each guest has done. Saves with DataStores when the game has them, and
-- quietly carries on without when it doesn't (an unpublished place, for example).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local StatsService = {}

type Stats = { escapes: number, runs: number, best: number }

local store: DataStore? = nil
local loaded: { [Player]: Stats } = {}

local function key(player: Player): string
	return "guest_" .. player.UserId
end

local function show(player: Player, stats: Stats)
	local board = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	board.Name = "leaderstats"
	for name, value in { Checkouts = stats.escapes, Nights = stats.runs } :: { [string]: number } do
		local entry = board:FindFirstChild(name) or Instance.new("IntValue")
		entry.Name = name;
		(entry :: IntValue).Value = value
		entry.Parent = board
	end
	board.Parent = player
	player:SetAttribute("BestTime", stats.best)
end

local function onPlayer(player: Player)
	local stats: Stats = { escapes = 0, runs = 0, best = 0 }
	local current = store
	if current then
		local ok, saved = pcall(function()
			return (current :: any):GetAsync(key(player))
		end)
		if not ok then
			-- Don't overwrite somebody's record with zeroes because a load failed.
			warn("[Ashkew] Could not load stats for " .. player.Name)
			show(player, stats)
			return
		end
		if type(saved) == "table" then
			stats.escapes = tonumber(saved.escapes) or 0
			stats.runs = tonumber(saved.runs) or 0
			stats.best = tonumber(saved.best) or 0
		end
	end
	if player.Parent then
		loaded[player] = stats
		show(player, stats)
	end
end

function StatsService.record(player: Player, escaped: boolean, seconds: number)
	local stats = loaded[player]
	if not stats then
		return
	end
	stats.runs += 1
	if escaped then
		stats.escapes += 1
		stats.best = if stats.best == 0 then seconds else math.min(stats.best, seconds)
	end
	show(player, stats)
	local current = store
	if current then
		local copy = table.clone(stats)
		task.spawn(function()
			local ok, problem = pcall(function()
				(current :: any):SetAsync(key(player), copy, { player.UserId })
			end)
			if not ok then
				warn("[Ashkew] Could not save stats: " .. tostring(problem))
			end
		end)
	end
end

function StatsService.start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("AshkewGuests")
	end)
	if ok then
		store = result
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		loaded[player] = nil
	end)
end

return StatsService
