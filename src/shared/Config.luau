--!strict
-- Tunable values for Ashkew. Everything gameplay-related reads from here.

local Config = {
	MinPlayers = 1,
	MaxPlayers = 4, -- also set this as the server size in the game's settings

	-- A run ---------------------------------------------------------------------------
	MiddleRooms = 4, -- how many of the shuffled rooms sit between Room 6 and Room 9
	CountdownSeconds = 6, -- after somebody checks in
	GatherSeconds = 20, -- once the first player reaches a room, how long the rest have
	ResultSeconds = 14, -- how long the end screen lasts

	-- A room --------------------------------------------------------------------------
	StudySeconds = 14, -- look round the room before anything is wrong with it
	StageSeconds = 75, -- how long the team has to find the real anomaly
	StageSecondsLost = 4, -- later rooms are this much shorter, each
	VoteSeconds = 15, -- countdown that starts with the first vote of a stage
	RevealSeconds = 5, -- pause after each vote to reveal the real anomaly
	BlackoutSeconds = 1.6,

	-- Chance that each non-holder gets a decoy instead of a normal room.
	DecoyChance = 0.8,
	-- A solo player sees this many decoys next to the real anomaly: { first room, last room }.
	SoloDecoys = { 1, 4 },
	-- From this room on, decoys also swell and shrink, so only steady growth can be trusted.
	RestlessDecoysFrom = 4,

	-- Anomaly meter (0..100). Hitting 100 = the motel "folds" and the team loses.
	MeterStart = 0,
	MeterMax = 100,
	MeterWrongVote = 22,
	MeterCorrect = -12,
	MeterPassivePerSecond = 0.12,
	MeterCaught = 9,
	MeterAllCaught = 7,
	MeterDawdlePerSecond = 0.5, -- in hallways, after HallSeconds
	HallSeconds = 75,

	-- Movement (studs per second; a stud is about a foot) -------------------------------
	WalkSpeed = 11,
	SprintSpeed = 20,
	StaminaSeconds = 6.5,
	StaminaRecoverSeconds = 7,

	-- The Housekeeper -------------------------------------------------------------------
	HerWalk = 7,
	HerHunt = 15.5,
	HerSight = 46,
	HerReach = 3.6,
	HerGazeSlow = 0.22, -- how fast she moves while the one who can see her keeps looking
	HerFirstHall = 2, -- hall 1 is quiet; she works the rest
	ChaseHeadStart = 3.2,
	ChaseSpeed = { 15.5, 18.6 }, -- from the start of the last hallway to the end
	ChaseSlices = 24, -- each is 20 studs

	-- Audio. Creator Store IDs, from the licensed Pro Sound Effects and APM
	-- libraries that Roblox lets every game use for free. Leave a sound
	-- as "" to skip it.
	Sounds = {
		-- Loops
		RoomTone = "rbxassetid://9112795463", -- hollow rumble
		Dread = "rbxassetid://9114353539", -- evil drone
		Rain = "rbxassetid://9112857056", -- rain on window
		LobbyMusic = "rbxassetid://139053896078359", -- Eerie Music Box (APM Music)
		ChaseMusic = "rbxassetid://1842938821", -- Night Terrors, percussion and synth (APM Music)
		Cart = "rbxassetid://9120658777", -- squeaky wheel; she never leaves her cart far behind
		HerBreath = "rbxassetid://9113984056", -- deep breathing
		-- The motel
		Flicker = "rbxassetid://9114236191", -- electric arc
		PowerDown = "rbxassetid://9114543680", -- fuse box
		Switch = "rbxassetid://9119717523", -- switch click
		DoorOpen = "rbxassetid://9120839010", -- wood door creak
		DoorSlam = "rbxassetid://9114153270", -- door slam
		Wardrobe = "rbxassetid://9126263691", -- old wood lid
		Knock = "rbxassetid://9114140374", -- knocking
		Creak = "rbxassetid://9120839174", -- creak
		Drip = "rbxassetid://9112903083", -- drips into a bucket
		Whisper = "rbxassetid://9125440141", -- whispering wind
		Phone = "rbxassetid://9117304268", -- hand-crank telephone
		Thunder = "rbxassetid://9120016037", -- thunder
		CarDoor = "rbxassetid://9120370628", -- car door
		Paper = "rbxassetid://9125723307", -- paper
		-- You
		Breath = "rbxassetid://9113586144", -- slow exhale
		Gasp = "rbxassetid://9125572450", -- out of breath
		Heart = "rbxassetid://9119879867", -- heartbeat thud
		Vote = "rbxassetid://9119717529", -- soft click
		-- Stings
		Card = "rbxassetid://9120113574", -- tonal impact
		Sting = "rbxassetid://9120113588", -- tonal impact
		RevealCorrect = "rbxassetid://9116409574", -- rising tone
		RevealWrong = "rbxassetid://9118269317", -- clanging impact
		Noticed = "rbxassetid://9114628818", -- low growl
		Hunted = "rbxassetid://9113980319", -- roar
		Scare = "rbxassetid://9125474863", -- screech
		ScareLow = "rbxassetid://9116303194", -- snarl
		Fold = "rbxassetid://9117313329", -- piano coming apart
	} :: { [string]: string },
}

return Config
