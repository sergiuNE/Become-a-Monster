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

-- Snoep in de wereld (fase 1: alleen Pumpkin Town)
Config.Candy = {
	value = 1, -- basiswaarde per snoepje, maal de bonus van je monster
	maxActive = 80,
	respawnSeconds = 1.5,
	pickupRadius = 4.5,
	spawnRadius = 195, -- rond het midden van de hub
	minGroundY = 54, -- niet in of vlak bij het water (wereldhoogte)
	colors = {
		Color3.fromRGB(255, 95, 168),
		Color3.fromRGB(91, 227, 26),
		Color3.fromRGB(255, 196, 20),
		Color3.fromRGB(155, 92, 255),
		Color3.fromRGB(56, 214, 255),
	},
}

-- Wat elke kracht doet met de speler. Ontbrekende velden = Roblox-standaard.
Config.PowerStats = {
	Bounce = { jumpHeight = 22 },
	Roll = { walkSpeed = 26 },
	Magnet = { pickupRadius = 14 },
	Float = { fallSpeed = 10 },
	Glide = { fallSpeed = 6, walkSpeed = 22 },
	Smash = { walkSpeed = 18 },
	Sprint = { walkSpeed = 32 },
	IceSlide = { walkSpeed = 26 },
	BroomHop = { extraJumps = 1, jumpHeight = 10 },
	Swim = { walkSpeed = 20 },
	Fly = { fallSpeed = 0, extraJumps = 3, walkSpeed = 24 },
	MoonSprint = { walkSpeed = 36 },
	DragonFly = { fallSpeed = 0, extraJumps = 4, walkSpeed = 26 },
}

Config.Default = { walkSpeed = 16, jumpHeight = 7.2 }

-- Zwaarden: tikken op wilde wezens. Volgorde = upgradepad bij de winkel.
-- price in Snoep; Robux-zwaarden komen in deel 7 (developer products).
Config.Swords = {
	{ id = "WoodenSword", name = "Wooden Sword", damage = 1, price = 0, color = Color3.fromRGB(196, 140, 84) },
	{ id = "CandyCane", name = "Candy Cane", damage = 2, price = 250, color = Color3.fromRGB(255, 80, 110) },
	{ id = "Lollipop", name = "Lollipop Blade", damage = 4, price = 2000, color = Color3.fromRGB(155, 92, 255) },
	{ id = "StarBlade", name = "Star Blade", damage = 8, price = 15000, color = Color3.fromRGB(255, 205, 40) },
}

Config.Combat = {
	reach = 10, -- studs vanaf je romp
	arcDot = 0.2, -- hoe ver opzij nog raak is (1 = recht vooruit, 0 = 90 graden)
	cooldown = 0.35, -- seconden tussen tikken
	knockback = 28, -- duwsnelheid van een geraakt wezen
}

-- Wilde wezens in Pumpkin Town. Verslaan = poef + snoep + krachtbol. Tembaar = word je huisdier.
-- power: de kracht die de krachtbol je even geeft.
Config.Creatures = {
	Jelly = {
		hp = 3,
		candy = 5,
		power = "Bounce",
		tameable = true,
		count = 8,
		size = 2.6,
		speed = 8,
		color = Color3.fromRGB(91, 227, 26),
	},
	PumpkinPup = {
		hp = 5,
		candy = 8,
		power = "Roll",
		tameable = true,
		count = 6,
		size = 3,
		speed = 12,
		color = Color3.fromRGB(255, 150, 20),
	},
	BatBuddy = {
		hp = 4,
		candy = 6,
		power = "Glide",
		tameable = false,
		count = 5,
		size = 2.4,
		speed = 14,
		color = Color3.fromRGB(155, 92, 255),
	},
	CandyGolem = {
		hp = 40,
		candy = 120,
		power = "Smash",
		tameable = false,
		count = 1,
		size = 7,
		speed = 6,
		color = Color3.fromRGB(255, 95, 168),
	},
}

Config.CreatureWorld = {
	spawnRadius = 190, -- rond het midden van de hub
	minGroundY = 54,
	avoidRadius = 40, -- niet op het plein bij de spawn
	respawnSeconds = 8,
	wanderEvery = { 2, 5 }, -- seconden tussen nieuwe looprichtingen
	wanderDistance = 22,
}

Config.PowerOrb = {
	seconds = 30, -- zo lang geeft een krachtbol je de kracht van het wezen
	lifetime = 20, -- zo lang blijft een bol liggen
	pickupRadius = 5,
}

Config.Tame = {
	windowSeconds = 6, -- zo lang is een verslagen tembaar wezen duizelig en tembaar
	petCandyBonus = 0.25, -- +25% snoep met een huisdier
}

Config.Save = {
	storeName = "BecomeAMonster_v1",
	autosaveSeconds = 60,
}

return Config
