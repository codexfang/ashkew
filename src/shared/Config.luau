--!strict
-- Tunable values for Ashkew. Everything gameplay-related reads from here.

local Config = {
	MinPlayers = 1, -- 1 for solo testing in Studio; raise to 2 for real rounds
	MaxPlayers = 4,

	IntermissionSeconds = 10,
	StageSeconds = 45, -- how long the team has to find the real anomaly
	VoteSeconds = 20, -- countdown that starts with the first vote of a stage
	RevealSeconds = 4, -- pause after each stage to reveal the real anomaly
	ResultSeconds = 6, -- how long the Escaped / Folded screen lasts
	AnomaliesToEscape = 3,

	-- Chance that each non-holder gets a static decoy instead of a normal room.
	DecoyChance = 0.7,

	-- Anomaly meter (0..100). Hitting 100 = the room "folds" and the team loses.
	MeterStart = 0,
	MeterMax = 100,
	MeterWrongVote = 25,
	MeterPassivePerSecond = 0.5,

	-- Audio. Paste IDs from the Creator Store (Toolbox -> Audio) as "rbxassetid://123456".
	-- Leave a sound as "" to skip it.
	Sounds = {
		Ambience = "", -- looping low hum / room tone; pitch sinks as the meter fills
		Flicker = "", -- short electrical buzz when the ceiling light flickers
		Vote = "", -- soft click when you cast a vote
		RevealCorrect = "", -- relief sting after a correct stage
		RevealWrong = "", -- harsh sting after a wrong stage
		Fold = "", -- the room collapsing (round lost)
		Escape = "", -- door unlock / release (round won)
	},
}

return Config
