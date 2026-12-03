--!strict
-- Alle getallen en inhoud van de game. Services lezen hier, nooit hard in code.
-- Waarden zijn eerste schattingen; balans volgt na de eerste playtest.

local Config = {}

Config.Currency = "Candy"

-- Drankje: eerst wordt een rarity gerold met deze gewichten, dan een monster
-- van die rarity uit de zone van het drankje. Mythic = geheim, 1 op 1000.
Config.Rarities = {
	{ id = "Common", weight = 60, bonus = 1.0, color = Color3.fromRGB(170, 170, 170) },
	{ id = "Uncommon", weight = 25, bonus = 1.1, color = Color3.fromRGB(60, 220, 60) },
	{ id = "Rare", weight = 10, bonus = 1.25, color = Color3.fromRGB(30, 140, 255) },
	{ id = "Epic", weight = 4, bonus = 1.5, color = Color3.fromRGB(190, 60, 255) },
	{ id = "Legendary", weight = 0.9, bonus = 2.0, color = Color3.fromRGB(255, 190, 0) },
	{ id = "Mythic", weight = 0.1, bonus = 3.0, color = Color3.fromRGB(255, 40, 120) },
}

-- Zones in volgorde. candyBonus van een monster = rarity.bonus * zone.bonus.
Config.Zones = {
	{ id = "PumpkinTown", unlockPrice = 0, potion = "OrangePotion", potionPrice = 50, bonus = 1.0 },
	{ id = "GlowWoods", unlockPrice = 500, potion = "PurplePotion", potionPrice = 600, bonus = 1.5 },
	{ id = "MoonMeadow", unlockPrice = 5000, potion = "PinkPotion", potionPrice = 6000, bonus = 2.25 },
	{ id = "FrostyPeaks", unlockPrice = 50000, potion = "BluePotion", potionPrice = 60000, bonus = 3.5 },
	{ id = "CandyCastle", unlockPrice = 400000, potion = "GoldenPotion", potionPrice = 600000, bonus = 5.0 },
}

-- Krachten: bewust weinig soorten, zodat elke kracht goed voelt.
Config.Powers = {
	Bounce = "Super high jump",
	Roll = "Roll fast as a ball",
	Magnet = "Pull candy towards you",
	Float = "Hover slowly down",
	Glide = "Glide far with a cape or wings",
	Smash = "Push pumpkins and break candy rocks",
	Sprint = "Run super fast",
	IceSlide = "Slide fast on ice and snow",
	BroomHop = "Double jump on a broom",
	Swim = "Swim fast through water",
	Fly = "Fly freely",
}

-- 8 per zone (3 Common, 2 Uncommon, 1 Rare, 1 Epic, 1 Legendary) + 1 geheime Mythic.
Config.Monsters = {
	-- Pumpkin Town
	Slimey = { zone = "PumpkinTown", rarity = "Common", power = "Bounce" },
	PumpkinPal = { zone = "PumpkinTown", rarity = "Common", power = "Roll" },
	MiniMummy = { zone = "PumpkinTown", rarity = "Common", power = "Magnet" },
	Ghosty = { zone = "PumpkinTown", rarity = "Uncommon", power = "Float" },
	Bony = { zone = "PumpkinTown", rarity = "Uncommon", power = "Bounce" },
	BattyVamp = { zone = "PumpkinTown", rarity = "Rare", power = "Glide" },
	Frankie = { zone = "PumpkinTown", rarity = "Epic", power = "Smash" },
	LittleWitch = { zone = "PumpkinTown", rarity = "Legendary", power = "BroomHop" },
	PumpkinKing = { zone = "PumpkinTown", rarity = "Mythic", power = "Roll" },

	-- Glow Woods
	Shroomy = { zone = "GlowWoods", rarity = "Common", power = "Bounce" },
	Glowbug = { zone = "GlowWoods", rarity = "Common", power = "Float" },
	Twiggy = { zone = "GlowWoods", rarity = "Common", power = "Roll" },
	FairyFlick = { zone = "GlowWoods", rarity = "Uncommon", power = "Glide" },
	WolfyPup = { zone = "GlowWoods", rarity = "Uncommon", power = "Sprint" },
	WitchKitty = { zone = "GlowWoods", rarity = "Rare", power = "BroomHop" },
	TreeTot = { zone = "GlowWoods", rarity = "Epic", power = "Smash" },
	WispyKing = { zone = "GlowWoods", rarity = "Legendary", power = "Fly" },
	BloomSpirit = { zone = "GlowWoods", rarity = "Mythic", power = "Glide" },

	-- Moon Meadow
	StarBunny = { zone = "MoonMeadow", rarity = "Common", power = "Bounce" },
	MoonMoth = { zone = "MoonMeadow", rarity = "Common", power = "Glide" },
	Blipblob = { zone = "MoonMeadow", rarity = "Common", power = "Magnet" },
	SleepyOwl = { zone = "MoonMeadow", rarity = "Uncommon", power = "Glide" },
	CometPup = { zone = "MoonMeadow", rarity = "Uncommon", power = "Sprint" },
	AstroAlien = { zone = "MoonMeadow", rarity = "Rare", power = "Float" },
	Lunacorn = { zone = "MoonMeadow", rarity = "Epic", power = "Sprint" },
	MoonWolf = { zone = "MoonMeadow", rarity = "Legendary", power = "Sprint" },
	CosmicBlob = { zone = "MoonMeadow", rarity = "Mythic", power = "Fly" },

	-- Frosty Peaks
	Snowpuff = { zone = "FrostyPeaks", rarity = "Common", power = "Roll" },
	Pengoo = { zone = "FrostyPeaks", rarity = "Common", power = "IceSlide" },
	FrostFlake = { zone = "FrostyPeaks", rarity = "Common", power = "Float" },
	YetiYo = { zone = "FrostyPeaks", rarity = "Uncommon", power = "IceSlide" },
	IcicleImp = { zone = "FrostyPeaks", rarity = "Uncommon", power = "Bounce" },
	KrakenKid = { zone = "FrostyPeaks", rarity = "Rare", power = "Swim" },
	MammothMo = { zone = "FrostyPeaks", rarity = "Epic", power = "Smash" },
	Frostwing = { zone = "FrostyPeaks", rarity = "Legendary", power = "Fly" },
	RainbowYeti = { zone = "FrostyPeaks", rarity = "Mythic", power = "IceSlide" },

	-- Candy Castle
	GummyGrr = { zone = "CandyCastle", rarity = "Common", power = "Bounce" },
	CupcakeVamp = { zone = "CandyCastle", rarity = "Common", power = "Glide" },
	Lolly = { zone = "CandyCastle", rarity = "Common", power = "Smash" },
	Mallow = { zone = "CandyCastle", rarity = "Uncommon", power = "Float" },
	ChocoWolf = { zone = "CandyCastle", rarity = "Uncommon", power = "Sprint" },
	Fluff = { zone = "CandyCastle", rarity = "Rare", power = "Float" },
	PinataPal = { zone = "CandyCastle", rarity = "Epic", power = "Smash" },
	CountCuddle = { zone = "CandyCastle", rarity = "Legendary", power = "Fly" },
	BabyDragon = { zone = "CandyCastle", rarity = "Mythic", power = "Fly" },
}

return Config
