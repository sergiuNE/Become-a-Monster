--!strict
-- Alle getallen en inhoud van de game. Services lezen hier, nooit hard in code.
-- Waarden zijn eerste schattingen; balans volgt na de eerste playtest.

local Config = {}

Config.Currency = "Candy"

Config.Rarities = {
	{ id = "Common", weight = 60, color = Color3.fromRGB(170, 170, 170) },
	{ id = "Uncommon", weight = 25, color = Color3.fromRGB(60, 220, 60) },
	{ id = "Rare", weight = 10, color = Color3.fromRGB(30, 140, 255) },
	{ id = "Epic", weight = 4, color = Color3.fromRGB(190, 60, 255) },
	{ id = "Legendary", weight = 0.9, color = Color3.fromRGB(255, 190, 0) },
	{ id = "Mythic", weight = 0.1, color = Color3.fromRGB(255, 40, 120) },
}

-- power: wat het monster kan. candyBonus: vermenigvuldiger op alle snoep.
Config.Monsters = {
	Slimey = { rarity = "Common", power = "Bounce", candyBonus = 1.0 },
	PumpkinPal = { rarity = "Common", power = "Roll", candyBonus = 1.0 },
	MiniMummy = { rarity = "Common", power = "Magnet", candyBonus = 1.05 },
	Ghosty = { rarity = "Uncommon", power = "Float", candyBonus = 1.1 },
	BattyVamp = { rarity = "Uncommon", power = "Glide", candyBonus = 1.1 },
	Frankie = { rarity = "Uncommon", power = "Smash", candyBonus = 1.15 },
	WolfyPup = { rarity = "Rare", power = "Sprint", candyBonus = 1.25 },
	YetiYo = { rarity = "Rare", power = "IceSlide", candyBonus = 1.25 },
	WitchKitty = { rarity = "Epic", power = "BroomHop", candyBonus = 1.5 },
	KrakenKid = { rarity = "Epic", power = "Swim", candyBonus = 1.5 },
	MoonWolf = { rarity = "Legendary", power = "MoonSprint", candyBonus = 2.0 },
	CountCuddle = { rarity = "Legendary", power = "Fly", candyBonus = 2.0 },
	BabyDragon = { rarity = "Mythic", power = "DragonFly", candyBonus = 3.0 },
}

-- Drankjes per zone: hogere zone = betere kansen.
Config.Potions = {
	{ id = "GreenPotion", zone = "PumpkinTown", price = 50, pool = { "Slimey", "PumpkinPal", "MiniMummy", "Ghosty", "BattyVamp" } },
	{ id = "PurplePotion", zone = "GlowWoods", price = 600, pool = { "Ghosty", "BattyVamp", "Frankie", "WolfyPup", "WitchKitty" } },
	{ id = "BluePotion", zone = "FrostyPeaks", price = 6000, pool = { "Frankie", "WolfyPup", "YetiYo", "KrakenKid", "MoonWolf" } },
	{ id = "GoldenPotion", zone = "CandyCastle", price = 60000, pool = { "WitchKitty", "KrakenKid", "MoonWolf", "CountCuddle", "BabyDragon" } },
}

Config.Zones = {
	{ id = "PumpkinTown", unlockPrice = 0 },
	{ id = "GlowWoods", unlockPrice = 500 },
	{ id = "MoonMeadow", unlockPrice = 5000 },
	{ id = "FrostyPeaks", unlockPrice = 25000 },
	{ id = "CandyCastle", unlockPrice = 150000 },
}

return Config
