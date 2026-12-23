--!strict
-- Rolls one stage of a round: which anomaly is real, who sees it, and who gets decoys.
-- The real anomaly always goes to exactly one player. Everyone else may get a different
-- decoy (or nothing), so the team can't just trust whoever speaks first.
--
-- A solo player is always the holder, and gets decoys of their own mixed in: the question
-- becomes "which of these wrong things is still getting worse?"

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anomalies = require(ReplicatedStorage.Shared.Anomalies)
local Config = require(ReplicatedStorage.Shared.Config)

export type Stage = {
	roomId: string,
	realId: string,
	holder: Player,
	decoys: { [Player]: { string } },
}

local StageGenerator = {}

-- `usedRealIds` holds anomalies already used as the real one this run, so a run never
-- repeats its answer. `difficulty` is 0 in the first room and 1 in the last.
-- Returns nil if there are no players or the room has no anomalies.
function StageGenerator.generate(roomId: string, players: { Player }, usedRealIds: { [string]: boolean }, difficulty: number, rng: Random): Stage?
	local pool = table.clone(Anomalies.forRoom(roomId))
	if #players == 0 or #pool == 0 then
		return nil
	end
	rng:Shuffle(pool)

	local realId = pool[1].id -- if everything has been the answer already, allow a repeat
	for _, anomaly in pool do
		if not usedRealIds[anomaly.id] then
			realId = anomaly.id
			break
		end
	end

	local order = table.clone(players)
	rng:Shuffle(order)
	local holder = order[1]

	-- Decoys never touch the real anomaly's object, and never share an object with each
	-- other. Otherwise a decoy holder could vote "right" by accident, or two decoys
	-- would agree and look like a confirmed sighting.
	local takenObjects: { [string]: boolean } = { [Anomalies.byId[realId].objectId] = true }
	local cursor = 1
	local function nextDecoy(): string?
		while pool[cursor] do
			local anomaly = pool[cursor]
			cursor += 1
			if not takenObjects[anomaly.objectId] then
				takenObjects[anomaly.objectId] = true
				return anomaly.id
			end
		end
		return nil
	end

	local decoys: { [Player]: { string } } = {}
	local function give(player: Player, count: number)
		local list = decoys[player] or {}
		for _ = 1, count do
			local id = nextDecoy()
			if id then
				table.insert(list, id)
			end
		end
		decoys[player] = list
	end

	if #order == 1 then
		local range = Config.SoloDecoys
		give(holder, math.floor(range[1] + (range[2] - range[1]) * difficulty + 0.5))
	else
		for i = 2, #order do
			if rng:NextNumber() < Config.DecoyChance then
				give(order[i], if difficulty > 0.6 then 2 else 1)
			end
		end
		-- Late in a run even the holder has something harmless to be distracted by.
		if difficulty > 0.45 then
			give(holder, 1)
		end
	end

	return { roomId = roomId, realId = realId, holder = holder, decoys = decoys }
end

return StageGenerator
