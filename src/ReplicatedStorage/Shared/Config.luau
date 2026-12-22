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
-- Elke zone = 1 referentiesheet (vault/02 Monsters/references/extra/sheet-*.webp) + 2 bazen.
Config.Zones = {
	{
		id = "PumpkinTown",
		boss = "JungleKing",
		unlockPrice = 0,
		potion = "OrangePotion",
		potionPrice = 50,
		bonus = 1.0,
		mapReady = true,
	},
	{
		id = "CrystalCaves",
		boss = "AncientGuardian", -- poortbaas: verslaan opent het volgende eiland
		unlockPrice = 500,
		potion = "PurplePotion",
		potionPrice = 600,
		bonus = 1.5,
		mapReady = true, -- eiland noord van de hub (map/crystal_caves.luau), poort met slot bij de noordpoort
	},
	{
		id = "SunnyDunes",
		boss = "TyrantRex", -- poortbaas: verslaan opent het volgende eiland
		unlockPrice = 5000,
		potion = "GoldPotion",
		potionPrice = 6000,
		bonus = 2.25,
		mapReady = true, -- eiland oost van de hub (map/sunny_dunes_*.luau), poort aan de oostklif
	},
	{
		id = "FrostyPeaks",
		boss = "FrostMammoth", -- poortbaas: verslaan opent het volgende eiland
		unlockPrice = 50000,
		potion = "BluePotion",
		potionPrice = 60000,
		bonus = 3.5,
		mapReady = true, -- eiland zuid van de hub (map/frosty_peaks_*.luau), poort aan het zuidstrand
	},
	{
		id = "LavaLand",
		boss = "BoneHydra", -- poortbaas: verslaan opent het volgende eiland
		unlockPrice = 400000,
		potion = "RedPotion",
		potionPrice = 500000,
		bonus = 5.0,
		mapReady = true, -- eiland noordoost van de hub (map/lava_land_*.luau), schuine brug
	},
	{
		id = "CandyCastle",
		boss = "KingSlime", -- poortbaas: verslaan opent het volgende eiland
		unlockPrice = 3000000,
		potion = "RainbowPotion",
		potionPrice = 4000000,
		bonus = 7.5,
		mapReady = true, -- eiland zuidoost van de hub (map/candy_castle_*.luau), schuine brug
	},
}

-- mapReady = de map van die zone bestaat; pas dan kan ze vrijkomen (anders "GO NOW" naar niets).
-- Een zone komt vrij zodra je snoep unlockPrice haalt (je houdt je snoep).

-- Drankje-reveal: zo lang duurt het scherm voor je transformeert (server wacht even lang).
-- firstMonsters: het gratis eerste drankje geeft meteen iets gaafs (funnel dec 2026: maar 31% werd ooit een monster)
Config.Brew = { revealSeconds = 3.8, firstMonsters = { "BattyVamp", "Bony", "Ghosty" } }

-- Nieuwe spelers (minder dan zoveel verslagen wezens): er staat altijd een makkelijk wezen vlakbij, slaat harder
-- en het zwaard zwaait vanzelf als je dichtbij komt.
Config.Rookie = { defeats = 3, damageMult = 3, kind = "Jelly", near = 24, spawnAhead = 15, autoBonkReach = 9 }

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

-- 9 per zone: 3 Common, 2 Uncommon, 1 Rare, 1 Epic, 1 Legendary, 1 geheime Mythic.
Config.Monsters = {
	-- Pumpkin Town (eigen ontwerpen)
	Slimey = { zone = "PumpkinTown", rarity = "Common", power = "Bounce" },
	PumpkinPal = { zone = "PumpkinTown", rarity = "Common", power = "Roll" },
	MiniMummy = { zone = "PumpkinTown", rarity = "Common", power = "Magnet" },
	Ghosty = { zone = "PumpkinTown", rarity = "Uncommon", power = "Float" },
	Bony = { zone = "PumpkinTown", rarity = "Uncommon", power = "Bounce" },
	BattyVamp = { zone = "PumpkinTown", rarity = "Rare", power = "Glide" },
	Frankie = { zone = "PumpkinTown", rarity = "Epic", power = "Smash" },
	LittleWitch = { zone = "PumpkinTown", rarity = "Legendary", power = "BroomHop" },
	PumpkinKing = { zone = "PumpkinTown", rarity = "Mythic", power = "Roll" },

	-- Crystal Caves (sheet-crystal)
	EyeOrb = { zone = "CrystalCaves", rarity = "Common", power = "Float" },
	ChainWisp = { zone = "CrystalCaves", rarity = "Common", power = "Float" },
	Mimic = { zone = "CrystalCaves", rarity = "Common", power = "Magnet" },
	GlassWing = { zone = "CrystalCaves", rarity = "Uncommon", power = "Glide" },
	ShroomElder = { zone = "CrystalCaves", rarity = "Uncommon", power = "Bounce" },
	GeodeCrawler = { zone = "CrystalCaves", rarity = "Rare", power = "Smash" },
	Shardback = { zone = "CrystalCaves", rarity = "Epic", power = "Sprint" },
	RuneGolem = { zone = "CrystalCaves", rarity = "Legendary", power = "Smash" },
	CrystalOrbit = { zone = "CrystalCaves", rarity = "Mythic", power = "Fly" },

	-- Sunny Dunes (sheet-desert)
	Cacti = { zone = "SunnyDunes", rarity = "Common", power = "Bounce" },
	FennecFox = { zone = "SunnyDunes", rarity = "Common", power = "Sprint" },
	SandStinger = { zone = "SunnyDunes", rarity = "Common", power = "Roll" },
	SandWorm = { zone = "SunnyDunes", rarity = "Uncommon", power = "Swim" },
	CaravanCamel = { zone = "SunnyDunes", rarity = "Uncommon", power = "Sprint" },
	DuneSerpent = { zone = "SunnyDunes", rarity = "Rare", power = "Swim" },
	CactusGolem = { zone = "SunnyDunes", rarity = "Epic", power = "Smash" },
	SunHawk = { zone = "SunnyDunes", rarity = "Legendary", power = "Fly" },
	BoneDrake = { zone = "SunnyDunes", rarity = "Mythic", power = "Fly" },

	-- Frosty Peaks (sheet-ice)
	PenguinKing = { zone = "FrostyPeaks", rarity = "Common", power = "IceSlide" },
	SnowOwl = { zone = "FrostyPeaks", rarity = "Common", power = "Glide" },
	FrostSpider = { zone = "FrostyPeaks", rarity = "Common", power = "Bounce" },
	FrostWolf = { zone = "FrostyPeaks", rarity = "Uncommon", power = "Sprint" },
	IceStag = { zone = "FrostyPeaks", rarity = "Uncommon", power = "IceSlide" },
	PolarBear = { zone = "FrostyPeaks", rarity = "Rare", power = "Smash" },
	IceGolem = { zone = "FrostyPeaks", rarity = "Epic", power = "Smash" },
	Yeti = { zone = "FrostyPeaks", rarity = "Legendary", power = "IceSlide" },
	FrostDrake = { zone = "FrostyPeaks", rarity = "Mythic", power = "Fly" },

	-- Lava Land (sheet-lava)
	LavaJelly = { zone = "LavaLand", rarity = "Common", power = "Float" },
	EmberBat = { zone = "LavaLand", rarity = "Common", power = "Glide" },
	EmberSpirit = { zone = "LavaLand", rarity = "Common", power = "Float" },
	LavaTurtle = { zone = "LavaLand", rarity = "Uncommon", power = "Roll" },
	FlameStag = { zone = "LavaLand", rarity = "Uncommon", power = "Sprint" },
	LavaRhino = { zone = "LavaLand", rarity = "Rare", power = "Smash" },
	LavaSerpent = { zone = "LavaLand", rarity = "Epic", power = "Swim" },
	MagmaGolem = { zone = "LavaLand", rarity = "Legendary", power = "Smash" },
	Phoenix = { zone = "LavaLand", rarity = "Mythic", power = "Fly" },

	-- Candy Castle (sheet-candy)
	CandySnail = { zone = "CandyCastle", rarity = "Common", power = "Magnet" },
	CupcakeOcto = { zone = "CandyCastle", rarity = "Common", power = "Swim" },
	CupcakeSpider = { zone = "CandyCastle", rarity = "Common", power = "Bounce" },
	RainbowBird = { zone = "CandyCastle", rarity = "Uncommon", power = "Glide" },
	CandyReindeer = { zone = "CandyCastle", rarity = "Uncommon", power = "Sprint" },
	CandyShark = { zone = "CandyCastle", rarity = "Rare", power = "Swim" },
	CandyUnicorn = { zone = "CandyCastle", rarity = "Epic", power = "Sprint" },
	ChocoGolem = { zone = "CandyCastle", rarity = "Legendary", power = "Smash" },
	CandyDragon = { zone = "CandyCastle", rarity = "Mythic", power = "Fly" },
}

-- Wereldbazen: 2 per zone, verslaan met je zwaard (samen met anderen).
-- Verslaan = veel snoep + krachtbol; dropChance = kans dat je de baas zelf als monster krijgt.
-- Referentie: vault/02 Monsters/references/extra/<ref>.webp
Config.Bosses = {
	JungleKing = {
		zone = "PumpkinTown",
		hp = 400,
		candy = 1500,
		power = "Smash",
		dropChance = 0.02,
		ref = "jungle-king",
	},
	SwampCroc = { zone = "PumpkinTown", hp = 300, candy = 1000, power = "Swim", dropChance = 0.02, ref = "swamp-croc" },
	AncientGuardian = {
		zone = "CrystalCaves",
		hp = 3000,
		candy = 12000,
		power = "Smash",
		dropChance = 0.02,
		ref = "ancient-guardian",
	},
	VenomWidow = {
		zone = "CrystalCaves",
		hp = 2500,
		candy = 10000,
		power = "Bounce",
		dropChance = 0.02,
		ref = "venom-widow",
	},
	TyrantRex = {
		zone = "SunnyDunes",
		hp = 20000,
		candy = 120000,
		power = "Sprint",
		dropChance = 0.02,
		ref = "tyrant-rex",
	},
	StormGriffin = {
		zone = "SunnyDunes",
		hp = 18000,
		candy = 100000,
		power = "Fly",
		dropChance = 0.02,
		ref = "storm-griffin",
	},
	FrostMammoth = {
		zone = "FrostyPeaks",
		hp = 150000,
		candy = 1200000,
		power = "IceSlide",
		dropChance = 0.02,
		ref = "frost-mammoth",
	},
	CursedKitsune = {
		zone = "FrostyPeaks",
		hp = 130000,
		candy = 1000000,
		power = "Sprint",
		dropChance = 0.02,
		ref = "cursed-kitsune",
	},
	EmberDragon = {
		zone = "LavaLand",
		hp = 1000000,
		candy = 9000000,
		power = "Fly",
		dropChance = 0.02,
		ref = "ember-dragon",
	},
	BoneHydra = {
		zone = "LavaLand",
		hp = 900000,
		candy = 8000000,
		power = "Smash",
		dropChance = 0.02,
		ref = "bone-hydra",
	},
	KingSlime = {
		zone = "CandyCastle",
		hp = 7000000,
		candy = 60000000,
		power = "Bounce",
		dropChance = 0.02,
		ref = "king-slime",
	},
}

-- Verslagen baas = je kunt hem worden. Zelfde lijst als de gewone monsters (boek, equip, kracht), maar `boss = true`:
-- bazen komen nooit uit een drankje of het rad. Rarity staat hier, dus makkelijk bij te stellen.
for kind, b in Config.Bosses do
	Config.Monsters[kind] = { zone = b.zone, rarity = "Legendary", power = b.power, boss = true }
end

-- Snoep in de wereld (fase 1: alleen Pumpkin Town)
Config.Candy = {
	value = 2, -- basiswaarde per snoepje, maal de bonus van je monster
	maxActive = 80,
	respawnSeconds = 1.5,
	pickupRadius = 4.5,
	spawnRadius = 195, -- rond het midden van de hub
	minGroundY = 54, -- niet in of vlak bij het water (wereldhoogte)
	-- ook snoep in de jungle en het moeras, zodat verkennen loont (kans per nieuw snoepje)
	extraAreas = {
		{ x = -455, z = -110, radius = 170, chance = 0.2 }, -- jungle
		{ x = -400, z = 255, radius = 130, chance = 0.12, minY = 48.5 }, -- moeras
		{ x = 0, z = -540, radius = 170, chance = 0.15, minY = 52 }, -- Crystal Caves
	},
	-- eerste 30 seconden: altijd snoep vlak bij de spawn (TikTok-tip: meteen iets te doen)
	spawnRing = { min = 5, radius = 25, dropRadius = { 8, 18 } },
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
	Bounce = { jumpHeight = 28 },
	Roll = { walkSpeed = 26 },
	Magnet = { pickupRadius = 14 },
	Float = { fallSpeed = 10 },
	Glide = { fallSpeed = 6, walkSpeed = 22 },
	Smash = { walkSpeed = 18 },
	Sprint = { walkSpeed = 32 },
	IceSlide = { walkSpeed = 26 },
	BroomHop = { extraJumps = 1, jumpHeight = 10 },
	Swim = { walkSpeed = 20 },
	Fly = { flyUp = 26, fallSpeed = 8, walkSpeed = 26 }, -- springen ingedrukt = omhoog, loslaten = rustig zakken
	MoonSprint = { walkSpeed = 36 },
	DragonFly = { flyUp = 32, fallSpeed = 8, walkSpeed = 30 },
}

Config.Default = { walkSpeed = 16, jumpHeight = 7.2 }
Config.FlyCeiling = 34 -- hoger dan dit boven de grond vlieg je niet

-- Zwaarden: tikken op wilde wezens. Volgorde = upgradepad bij de winkel.
-- price in Snoep; Robux-zwaarden komen in deel 7 (developer products).
Config.Swords = {
	{ id = "WoodenSword", name = "Wooden Sword", damage = 1, price = 0, color = Color3.fromRGB(196, 140, 84) },
	{ id = "CandyCane", name = "Candy Cane", damage = 2, price = 250, color = Color3.fromRGB(255, 80, 110) },
	{ id = "Lollipop", name = "Lollipop Blade", damage = 4, price = 2000, color = Color3.fromRGB(155, 92, 255) },
	{ id = "StarBlade", name = "Star Blade", damage = 8, price = 15000, color = Color3.fromRGB(255, 205, 40) },
	-- Robux-zwaarden (shop deel D; Super Spin kan ze ook geven). price = nil: niet te koop met snoep.
	{
		id = "FrostFang",
		name = "Frostbite",
		damage = 12,
		price = nil,
		robux = 99,
		productId = 3744946783, -- developer product (Creator Hub); 0 = nog niet te koop
		color = Color3.fromRGB(110, 210, 255),
	},
	{
		id = "LavaEdge",
		name = "Inferno Blade",
		damage = 16,
		price = nil,
		robux = 199,
		productId = 3744947618, -- developer product (Creator Hub); 0 = nog niet te koop
		color = Color3.fromRGB(255, 110, 20),
	},
	{
		id = "GalaxyBlade",
		name = "Cosmic Blade",
		damage = 22,
		price = nil,
		robux = 399,
		productId = 3744948410, -- developer product (Creator Hub); 0 = nog niet te koop
		color = Color3.fromRGB(150, 70, 255),
	},
	{
		id = "RainbowDragon",
		name = "Dragon's Glory",
		damage = 30,
		price = nil,
		robux = 799,
		productId = 3744949054, -- developer product (Creator Hub); 0 = nog niet te koop
		color = Color3.fromRGB(255, 90, 200),
	},
}

-- 3D-zwaardmodellen (ServerStorage.Swords[id], uit assets/models/swords). gripFrac = hoogte van het
-- midden van de greep als deel van de totale hoogte (berekend uit het voxelmodel).
Config.SwordModels = {
	height = 5.5, -- studs, van pommel tot punt
	-- winkelplaatjes (gerenderd in Blender, assets/ui/icons/swords)
	icon = {
		WoodenSword = "rbxassetid://117116140618118",
		CandyCane = "rbxassetid://88455974381829",
		Lollipop = "rbxassetid://119611831752306",
		StarBlade = "rbxassetid://87957937524478",
		FrostFang = "rbxassetid://135268515115855",
		LavaEdge = "rbxassetid://116505134512082",
		GalaxyBlade = "rbxassetid://78980266830306",
		RainbowDragon = "rbxassetid://112263792065941",
	},
	gripFrac = {
		WoodenSword = 0.1537,
		CandyCane = 0.1567,
		Lollipop = 0.1524,
		StarBlade = 0.1584,
		FrostFang = 0.1593,
		LavaEdge = 0.158,
		GalaxyBlade = 0.1609,
		RainbowDragon = 0.1453,
	},
}

-- UI-iconen (FOLK Icon Pack + eigen Blender-renders in assets/ui/icons). Monsters zonder portret
-- tonen hun silhouet-icoon.
Config.Icons = {
	candy = "rbxassetid://115032446479140",
	shop = "rbxassetid://127871980172669",
	book = "rbxassetid://122501038559364",
	settings = "rbxassetid://127710067364723",
	invite = "rbxassetid://74251408856099",
	pets = "rbxassetid://70470757495340",
	gift = "rbxassetid://133593238641308",
	daily = "rbxassetid://86292762346711", -- FOLK kalender
	playtime = "rbxassetid://140241324807492", -- FOLK gouden klok
	home = "rbxassetid://85679553007773", -- FOLK blauw huis
	heart = "rbxassetid://136429439951982", -- FOLK hart (blijheid farmdieren)
	paw = "rbxassetid://124439471316645", -- FOLK poot (Farm Shop)
	islands = "rbxassetid://72647342694087", -- FOLK groene planeet (snel reizen)
	quests = "rbxassetid://117883081335015",
	spin = "rbxassetid://97139939010122",
	codes = "rbxassetid://117606880269339",
	trophy = "rbxassetid://70683969622899",
	plus = "rbxassetid://76788276068940",
	potion = "rbxassetid://101826930185958",
	wheel = "rbxassetid://128908964219167", -- assets/ui/icons/spin (8 vakken, vak 1 bovenaan, met de klok mee)
	pointer = "rbxassetid://106491903158196",
	superWheel = "rbxassetid://89806076938458",
	-- UI v3 (Gemini-art, assets/ui/icons/v3 en assets/ui/zones)
	superSpin = "rbxassetid://80486336703460",
	goal = "rbxassetid://76329231158915",
	candyPile = "rbxassetid://109744755568438",
	chest = "rbxassetid://128119274467235",
	burst = "rbxassetid://72118790041389",
	confetti = "rbxassetid://115967525997778",
	arrow = "rbxassetid://126700395369700",
	rarityShield = {
		Common = "rbxassetid://118201334119323",
		Uncommon = "rbxassetid://84225607734808",
		Rare = "rbxassetid://75577783703542",
		Epic = "rbxassetid://88628059752428",
		Legendary = "rbxassetid://129803928200484",
		Mythic = "rbxassetid://74243160464471",
	},
	zoneBanner = {
		PumpkinTown = "rbxassetid://119683173941552",
		CrystalCaves = "rbxassetid://90641375061118",
		SunnyDunes = "rbxassetid://128522782357865",
		FrostyPeaks = "rbxassetid://71067946129977",
		LavaLand = "rbxassetid://93847052989734",
		CandyCastle = "rbxassetid://76248235390859",
	},
	-- Robux-boosts (assets/ui/icons/boosts, uit de Gemini-iconen)
	boosts = {
		DoubleCandy = "rbxassetid://103420722623502",
		DoubleSpeed = "rbxassetid://132514197353892",
		DoublePower = "rbxassetid://134604785750189",
		CandyMagnet = "rbxassetid://114680454273663",
		LuckyPotion = "rbxassetid://129595707554038",
	},
	-- portretten van alle 54 monsters (v3-voxelmodellen, gerenderd in Blender: assets/ui/icons/monsters)
	portraits = {
		BattyVamp = "rbxassetid://131443698907644",
		Cacti = "rbxassetid://82011578757367",
		SandStinger = "rbxassetid://71808422792702",
		SunHawk = "rbxassetid://82305981893244",
		BoneDrake = "rbxassetid://131580633958279",
		Slimey = "rbxassetid://82170974605257",
		CactusGolem = "rbxassetid://120565976470351",
		EyeOrb = "rbxassetid://76409801806132",
		Bony = "rbxassetid://137558822576903",
		PumpkinKing = "rbxassetid://123775476237693",
		Shardback = "rbxassetid://115052449659014",
		PumpkinPal = "rbxassetid://81066608386732",
		CrystalOrbit = "rbxassetid://129261590150466",
		GeodeCrawler = "rbxassetid://117542967470153",
		ChainWisp = "rbxassetid://93830178437769",
		SandWorm = "rbxassetid://124073463008879",
		LittleWitch = "rbxassetid://136237090525308",
		Frankie = "rbxassetid://82242313488778",
		MiniMummy = "rbxassetid://82574021706727",
		RuneGolem = "rbxassetid://115987615976055",
		FennecFox = "rbxassetid://77945545160803",
		Mimic = "rbxassetid://122242466186627",
		DuneSerpent = "rbxassetid://111984816195544",
		CaravanCamel = "rbxassetid://116243134804008",
		Ghosty = "rbxassetid://129374913222676",
		GlassWing = "rbxassetid://134511804318951",
		ShroomElder = "rbxassetid://104091719709142",
		FlameStag = "rbxassetid://137479620239035",
		EmberSpirit = "rbxassetid://132238274359998",
		CupcakeSpider = "rbxassetid://89608277929038",
		CandyUnicorn = "rbxassetid://82691097706417",
		RainbowBird = "rbxassetid://97847633879906",
		SnowOwl = "rbxassetid://76884758999442",
		Yeti = "rbxassetid://112226365699980",
		PolarBear = "rbxassetid://100274217482526",
		MagmaGolem = "rbxassetid://102693575827719",
		Phoenix = "rbxassetid://83247823565455",
		CandySnail = "rbxassetid://109047103352281",
		LavaTurtle = "rbxassetid://89549361140049",
		ChocoGolem = "rbxassetid://132189403519754",
		LavaSerpent = "rbxassetid://128963277983839",
		LavaRhino = "rbxassetid://138361733088559",
		CandyDragon = "rbxassetid://107573354154323",
		LavaJelly = "rbxassetid://84754538009129",
		IceGolem = "rbxassetid://120451223574398",
		CandyShark = "rbxassetid://70792200737968",
		FrostSpider = "rbxassetid://75493442712654",
		FrostDrake = "rbxassetid://71270168050448",
		CupcakeOcto = "rbxassetid://131862451468999",
		IceStag = "rbxassetid://92875456502629",
		FrostWolf = "rbxassetid://80607425752969",
		CandyReindeer = "rbxassetid://96178114456148",
		PenguinKing = "rbxassetid://140048531824706",
		EmberBat = "rbxassetid://87215973997545",
		FrostMammoth = "rbxassetid://122162668791210",
		EmberDragon = "rbxassetid://71375802262810",
		CursedKitsune = "rbxassetid://81993582249892",
		BoneHydra = "rbxassetid://114187747166065",
		CandyGolem = "rbxassetid://119874512411656",
		BatBuddy = "rbxassetid://94770076945165",
		AncientGuardian = "rbxassetid://139287012637404",
		Jelly = "rbxassetid://77432904836287",
		VenomWidow = "rbxassetid://103259695377500",
		StormGriffin = "rbxassetid://72016470907365",
		SwampCroc = "rbxassetid://117262623855846",
		JungleKing = "rbxassetid://127559714465389",
		TyrantRex = "rbxassetid://105373972082854",
		KingSlime = "rbxassetid://98175504834798",
		PumpkinPup = "rbxassetid://113364784799060",
	},
}

-- ---------- beloningen (overgenomen van Prison Overdrive, op snoep) ----------
Config.Daily = {
	cooldown = 20 * 3600, -- na 20 uur mag je weer
	resetAfter = 48 * 3600, -- langer dan 2 dagen weg = streak opnieuw
	days = {
		{ candy = 100 },
		{ candy = 200 },
		{ candy = 600 },
		{ candy = 500 },
		{ candy = 800, boost = 15 * 60 },
		{ candy = 1800 },
		{ candy = 3500, boost = 30 * 60 },
	},
}

-- Playtime-cadeaus (TikTok-tip dreamspiredev): elke sessie opnieuw, cadeaus tot 1 uur spelen.
-- Houdt spelers langer in de game. Tijd telt vanaf het joinen; de server controleert.
Config.Playtime = {
	gifts = {
		{ minutes = 1, candy = 50 },
		{ minutes = 3, candy = 150 },
		{ minutes = 5, candy = 250 },
		{ minutes = 8, candy = 400 },
		{ minutes = 12, boost = 10 * 60 },
		{ minutes = 18, candy = 1000 },
		{ minutes = 25, candy = 1500 },
		{ minutes = 40, candy = 2500 },
		{ minutes = 60, candy = 8000, boost = 30 * 60 }, -- groot eindcadeau
	},
}

-- Draairad: 1 gratis spin per 24 uur, extra spins zijn een Lucky Spin (Robux). Geen gespaarde spins meer.
-- Prijs wordt meteen opgeslagen (weggaan tijdens draaien = niets kwijt).
Config.Spin = {
	freeCooldown = 24 * 3600,
	freePerCycle = 1, -- gratis spins per periode; daarna is de knop een Lucky Spin (Robux)
	segments = {
		{ kind = "candy", amount = 100, weight = 26, label = "100", color = Color3.fromHex("FF2BD6") },
		{ kind = "boost", seconds = 15 * 60, weight = 12, label = "2X 15M", color = Color3.fromHex("FFC800") },
		{ kind = "candy", amount = 250, weight = 20, label = "250", color = Color3.fromHex("2FD0FF") },
		{ kind = "candy", amount = 1000, weight = 8, label = "1K", color = Color3.fromHex("A8FF00") },
		{ kind = "candy", amount = 600, weight = 12, label = "600", color = Color3.fromHex("CC00FF") },
		{ kind = "candy", amount = 50, weight = 14, label = "50", color = Color3.fromHex("FF8A00") },
		{ kind = "candy", amount = 2000, weight = 4, label = "2K", color = Color3.fromHex("FF2A1A") },
		{ kind = "boost", seconds = 60 * 60, weight = 4, label = "2X 1H", color = Color3.fromHex("12E600") },
	},
}

-- Super Spin: 9 Robux (developer product). Betere prijzen: veel snoep, lange boosts, Robux-zwaarden, zeldzame monsters.
-- productId = 0 tot het product bestaat (dan toont de knop "SOON"). Kansen staan op het scherm (verplicht bij betaald geluk).
Config.SuperSpin = {
	productId = 3744944677, -- "Lucky Spin" op het Creator Hub
	robux = 9,
	segments = {
		{ kind = "candy", amount = 10000, weight = 28, label = "10K", color = Color3.fromHex("FF2BD6") },
		{ kind = "boost", seconds = 3 * 3600, weight = 18, label = "2X 3H", color = Color3.fromHex("FFC800") },
		{ kind = "candy", amount = 25000, weight = 14, label = "25K", color = Color3.fromHex("2FD0FF") },
		{ kind = "sword", id = "FrostFang", weight = 12, label = "FROST FANG", color = Color3.fromHex("9FE8FF") },
		{ kind = "monster", rarity = "Legendary", weight = 12, label = "LEGEND", color = Color3.fromHex("FFB000") },
		{ kind = "sword", id = "LavaEdge", weight = 8, label = "LAVA EDGE", color = Color3.fromHex("FF6A00") },
		{ kind = "monster", rarity = "Mythic", weight = 4, label = "MYTHIC", color = Color3.fromHex("FF2A1A") },
		{ kind = "sword", id = "GalaxyBlade", weight = 4, label = "GALAXY", color = Color3.fromHex("8A2BE2") },
	},
}

Config.Codes = {
	RELEASE = { candy = 500, note = "Welcome!" },
	MONSTER = { candy = 500 },
	SOLENE = { candy = 2000, note = "Thanks for playing!" },
}

Config.Invite = { max = 10, candy = 1000, boostSeconds = 15 * 60 }

-- Dagelijkse quests: tellers die elke dag (UTC) op 0 beginnen.
Config.Quests = {
	{
		id = "candy",
		title = "Collect 200 Candy",
		desc = "Grab candy all over the island",
		stat = "candy",
		need = 200,
		candy = 150,
	},
	{ id = "bonk", title = "Bonk 10 Creatures", desc = "Use your sword!", stat = "defeated", need = 10, candy = 200 },
	{
		id = "brew",
		title = "Brew 2 Potions",
		desc = "At the green cauldron",
		stat = "brewed",
		need = 2,
		candy = 500,
	},
	{
		id = "tame",
		title = "Tame a Pet",
		desc = "Bonk a Jelly or Pup, then hold E",
		stat = "tamed",
		need = 1,
		candy = 300,
	},
	{ id = "spin", title = "Spin the Wheel", desc = "Free every day", stat = "spins", need = 1, candy = 100 },
}

Config.Boost = { candyMult = 2 } -- 2x snoep tijdens een boost

Config.Leaderboards = {
	{ id = "candy", title = "MOST CANDY", store = "BAM_LB_Candy_v1" },
	{ id = "monsters", title = "MONSTERS FOUND", store = "BAM_LB_Monsters_v1" },
}

Config.Combat = {
	reach = 10, -- studs vanaf je romp
	arcDot = 0.2, -- hoe ver opzij nog raak is (1 = recht vooruit, 0 = 90 graden)
	cooldown = 0.35, -- seconden tussen tikken
	knockback = 28, -- duwsnelheid van een geraakt wezen
	comboWindow = 1.2, -- seconden tussen tikken om de combo te laten oplopen (alleen beeld)
}

-- Wilde wezens in Pumpkin Town. Verslaan = poef + snoep + krachtbol. Tembaar = word je huisdier.
-- power: de kracht die de krachtbol je even geeft.
-- Zwaard als je een monster bent: de rechterarm van het monster houdt een kopie vast, op maat van het monster.
Config.MonsterSword = { baseHeight = 6, minScale = 0.6, maxScale = 3 }

Config.Creatures = {
	Jelly = {
		hp = 3,
		candy = 10,
		power = "Bounce",
		tameable = true,
		count = 8,
		size = 3.2,
		speed = 8,
		color = Color3.fromRGB(91, 227, 26),
	},
	PumpkinPup = {
		hp = 5,
		candy = 16,
		power = "Roll",
		tameable = true,
		count = 6,
		size = 3.6,
		speed = 12,
		color = Color3.fromRGB(255, 150, 20),
	},
	BatBuddy = {
		hp = 4,
		candy = 12,
		power = "Glide",
		tameable = false,
		count = 5,
		size = 3,
		speed = 14,
		color = Color3.fromRGB(155, 92, 255),
	},
	CandyGolem = {
		hp = 40,
		candy = 240,
		power = "Smash",
		tameable = false,
		count = 1,
		size = 8,
		speed = 6,
		color = Color3.fromRGB(255, 95, 168),
	},
	-- Wereldbazen van deze zone (model in ServerStorage.Creatures; size = hoogte in studs).
	JungleKing = {
		hp = 90,
		candy = 3000,
		power = "Smash",
		tameable = false,
		count = 1,
		size = 24,
		speed = 9,
		color = Color3.fromRGB(240, 195, 48),
		boss = true,
		area = { x = -470, z = -120, radius = 55 }, -- open plek met ruïnes in de jungle (west)
	},
	SwampCroc = {
		hp = 180,
		candy = 2000,
		power = "Swim",
		tameable = false,
		count = 1,
		size = 10,
		speed = 8,
		color = Color3.fromRGB(125, 255, 46),
		boss = true,
		area = { x = -420, z = 270, radius = 40, minY = 47 }, -- hol in het moeras (zuidwest)
	},
	-- Crystal Caves (eiland noord): wilde wezens en twee bazen, alleen op dat eiland
	EyeOrb = {
		hp = 12,
		candy = 50,
		power = "Float",
		tameable = true,
		count = 5,
		size = 4,
		speed = 9,
		color = Color3.fromRGB(176, 90, 255),
		area = { x = 0, z = -540, radius = 160, minY = 52 },
	},
	GeodeCrawler = {
		hp = 18,
		candy = 70,
		power = "Smash",
		tameable = true,
		count = 4,
		size = 4.5,
		speed = 11,
		color = Color3.fromRGB(92, 232, 255),
		area = { x = 0, z = -540, radius = 160, minY = 52 },
	},
	ShroomElder = {
		hp = 15,
		candy = 60,
		power = "Bounce",
		tameable = true,
		count = 4,
		size = 5,
		speed = 7,
		color = Color3.fromRGB(150, 80, 255),
		area = { x = 0, z = -540, radius = 160, minY = 52 },
	},
	ChainWisp = {
		hp = 10,
		candy = 44,
		power = "Float",
		tameable = false,
		count = 3,
		size = 4,
		speed = 12,
		color = Color3.fromRGB(74, 232, 224),
		area = { x = 0, z = -540, radius = 160, minY = 52 },
	},
	AncientGuardian = {
		hp = 180, -- was 450: duurde te lang met een Candy Cane (vriend-feedback)
		candy = 8000,
		power = "Smash",
		tameable = false,
		count = 1,
		size = 26,
		speed = 7,
		color = Color3.fromRGB(63, 245, 255),
		boss = true,
		area = { x = 0, z = -560, radius = 40, minY = 52 },
	},
	VenomWidow = {
		hp = 420,
		candy = 6400,
		power = "Bounce",
		tameable = false,
		count = 1,
		size = 14,
		speed = 9,
		color = Color3.fromRGB(156, 255, 26),
		boss = true,
		area = { x = -90, z = -600, radius = 40, minY = 52 },
	},
	-- Sunny Dunes (eiland oost, map/sunny_dunes_*.luau): wilde wezens en twee bazen
	FennecFox = {
		hp = 30,
		candy = 120,
		power = "Sprint",
		tameable = true,
		count = 5,
		size = 4,
		speed = 14,
		color = Color3.fromRGB(240, 150, 60),
		area = { x = 580, z = 0, radius = 170, minY = 52 },
	},
	SandStinger = {
		hp = 36,
		candy = 140,
		power = "Roll",
		tameable = true,
		count = 4,
		size = 4.5,
		speed = 10,
		color = Color3.fromRGB(230, 180, 90),
		area = { x = 580, z = 0, radius = 170, minY = 52 },
	},
	Cacti = {
		hp = 34,
		candy = 130,
		power = "Bounce",
		tameable = true,
		count = 4,
		size = 5,
		speed = 8,
		color = Color3.fromRGB(70, 200, 70),
		area = { x = 580, z = 0, radius = 170, minY = 52 },
	},
	CaravanCamel = {
		hp = 48,
		candy = 190,
		power = "Sprint",
		tameable = true,
		count = 3,
		size = 7,
		speed = 9,
		color = Color3.fromRGB(225, 190, 120),
		area = { x = 580, z = 0, radius = 170, minY = 52 },
	},
	TyrantRex = {
		hp = 900,
		candy = 20000,
		power = "Sprint",
		tameable = false,
		count = 1,
		size = 28,
		speed = 8,
		color = Color3.fromRGB(120, 200, 60),
		boss = true,
		area = { x = 700, z = 40, radius = 45, minY = 52 }, -- grote duin oost
	},
	StormGriffin = {
		hp = 1200,
		candy = 17000,
		power = "Fly",
		tameable = false,
		count = 1,
		size = 20,
		speed = 10,
		color = Color3.fromRGB(80, 170, 255),
		boss = true,
		area = { x = 500, z = -60, radius = 40, minY = 52 }, -- duin bij de piramide
	}, -- Frosty Peaks (eiland zuid, map/frosty_peaks_*.luau): wilde wezens en twee bazen
	PenguinKing = {
		hp = 80,
		candy = 320,
		power = "IceSlide",
		tameable = true,
		count = 5,
		size = 4,
		speed = 9,
		color = Color3.fromRGB(40, 80, 200),
		area = { x = 60, z = 570, radius = 160, minY = 52 },
	},
	FrostWolf = {
		hp = 95,
		candy = 380,
		power = "Sprint",
		tameable = true,
		count = 4,
		size = 5,
		speed = 14,
		color = Color3.fromRGB(120, 190, 255),
		area = { x = 60, z = 570, radius = 160, minY = 52 },
	},
	IceStag = {
		hp = 105,
		candy = 420,
		power = "IceSlide",
		tameable = true,
		count = 4,
		size = 6.5,
		speed = 12,
		color = Color3.fromRGB(200, 230, 255),
		area = { x = 60, z = 570, radius = 160, minY = 52 },
	},
	PolarBear = {
		hp = 130,
		candy = 520,
		power = "Smash",
		tameable = true,
		count = 3,
		size = 8,
		speed = 8,
		color = Color3.fromRGB(240, 245, 255),
		area = { x = 60, z = 570, radius = 160, minY = 52 },
	},
	FrostMammoth = {
		hp = 1800,
		candy = 50000,
		power = "IceSlide",
		tameable = false,
		count = 1,
		size = 30,
		speed = 7,
		color = Color3.fromRGB(150, 200, 255),
		boss = true,
		area = { x = -5, z = 630, radius = 35, minY = 52 }, -- dal tussen de twee pieken
	},
	CursedKitsune = {
		hp = 3000,
		candy = 42000,
		power = "Sprint",
		tameable = false,
		count = 1,
		size = 16,
		speed = 12,
		color = Color3.fromRGB(180, 120, 255),
		boss = true,
		area = { x = 175, z = 560, radius = 30, minY = 52 }, -- bij het iglodorp
	}, -- Lava Land (eiland noordoost, map/lava_land_*.luau): wilde wezens en twee bazen
	LavaJelly = {
		hp = 300,
		candy = 1200,
		power = "Float",
		tameable = true,
		count = 5,
		size = 3.5,
		speed = 8,
		color = Color3.fromRGB(255, 110, 20),
		area = { x = 480, z = -470, radius = 130, minY = 52 },
	},
	LavaTurtle = {
		hp = 380,
		candy = 1520,
		power = "Roll",
		tameable = true,
		count = 4,
		size = 5,
		speed = 7,
		color = Color3.fromRGB(90, 70, 60),
		area = { x = 480, z = -470, radius = 130, minY = 52 },
	},
	FlameStag = {
		hp = 420,
		candy = 1680,
		power = "Sprint",
		tameable = true,
		count = 4,
		size = 6.5,
		speed = 13,
		color = Color3.fromRGB(200, 40, 30),
		area = { x = 480, z = -470, radius = 130, minY = 52 },
	},
	LavaRhino = {
		hp = 500,
		candy = 2000,
		power = "Smash",
		tameable = true,
		count = 3,
		size = 8,
		speed = 9,
		color = Color3.fromRGB(80, 80, 90),
		area = { x = 480, z = -470, radius = 130, minY = 52 },
	},
	EmberDragon = {
		hp = 12000,
		candy = 180000,
		power = "Fly",
		tameable = false,
		count = 1,
		size = 30,
		speed = 8,
		color = Color3.fromRGB(255, 90, 30),
		boss = true,
		area = { x = 420, z = -560, radius = 30, minY = 52 }, -- westflank van de vulkaan
	},
	BoneHydra = {
		hp = 3600,
		candy = 160000,
		power = "Swim",
		tameable = false,
		count = 1,
		size = 26,
		modelScale = 1.9, -- het bibliotheekmodel is maar 13 studs hoog: Hydra veel groter
		speed = 7,
		color = Color3.fromRGB(230, 220, 200),
		boss = true,
		area = { x = 565, z = -405, radius = 22, minY = 52 }, -- oostkant, op vaste grond (niet meer half in zee)
	}, -- Candy Castle (eiland zuidoost, map/candy_castle_*.luau): wilde wezens en twee bazen
	CandySnail = {
		hp = 1800,
		candy = 7200,
		power = "Magnet",
		tameable = true,
		count = 5,
		size = 4,
		speed = 6,
		color = Color3.fromRGB(255, 150, 200),
		area = { x = 530, z = 430, radius = 130, minY = 52 },
	},
	CupcakeOcto = {
		hp = 2100,
		candy = 8400,
		power = "Swim",
		tameable = true,
		count = 4,
		size = 4.5,
		speed = 9,
		color = Color3.fromRGB(255, 120, 190),
		area = { x = 530, z = 430, radius = 130, minY = 52 },
	},
	CandyReindeer = {
		hp = 2500,
		candy = 10000,
		power = "Sprint",
		tameable = true,
		count = 4,
		size = 6.5,
		speed = 13,
		color = Color3.fromRGB(150, 90, 60),
		area = { x = 530, z = 430, radius = 130, minY = 52 },
	},
	CandyUnicorn = {
		hp = 3000,
		candy = 12000,
		power = "Sprint",
		tameable = true,
		count = 3,
		size = 8,
		speed = 12,
		color = Color3.fromRGB(240, 230, 255),
		area = { x = 530, z = 430, radius = 130, minY = 52 },
	},
	KingSlime = {
		hp = 12000,
		candy = 1000000,
		power = "Bounce",
		tameable = false,
		count = 1,
		size = 30,
		speed = 7,
		color = Color3.fromRGB(120, 230, 120),
		boss = true,
		area = { x = 490, z = 370, radius = 30, minY = 52 }, -- bij het chocolademeer
	},
	ChocoGolem = {
		hp = 60000,
		candy = 840000,
		power = "Smash",
		tameable = false,
		count = 1,
		size = 24,
		speed = 8,
		color = Color3.fromRGB(120, 70, 40),
		boss = true,
		area = { x = 665, z = 450, radius = 25, minY = 52 }, -- achter de taartheuvel
	},
	-- Extra wilde dieren uit de monsterbibliotheek (ServerStorage.Monsters), zodat elk eiland meer soorten heeft.
	-- Legendary en Mythic: zeldzaam (1) en niet tembaar.
	GlassWing = {
		hp = 26,
		candy = 104,
		power = "Glide",
		tameable = true,
		count = 3,
		size = 5,
		speed = 12,
		color = Color3.fromRGB(150, 230, 255),
		area = { x = 0, z = -540, radius = 160, minY = 52 },
	},
	Mimic = {
		hp = 20,
		candy = 80,
		power = "Magnet",
		tameable = true,
		count = 3,
		size = 4,
		speed = 12,
		color = Color3.fromRGB(200, 150, 90),
		area = { x = 0, z = -540, radius = 160, minY = 52 },
	},
	Shardback = {
		hp = 44,
		candy = 176,
		power = "Sprint",
		tameable = true,
		count = 2,
		size = 8.5,
		speed = 9,
		color = Color3.fromRGB(120, 90, 255),
		area = { x = 0, z = -540, radius = 160, minY = 52 },
	},
	SandWorm = {
		hp = 58,
		candy = 220,
		power = "Swim",
		tameable = true,
		count = 3,
		size = 5,
		speed = 12,
		color = Color3.fromRGB(230, 190, 120),
		area = { x = 580, z = 0, radius = 170, minY = 52 },
	},
	CactusGolem = {
		hp = 99,
		candy = 374,
		power = "Smash",
		tameable = true,
		count = 2,
		size = 8.5,
		speed = 9,
		color = Color3.fromRGB(80, 190, 80),
		area = { x = 580, z = 0, radius = 170, minY = 52 },
	},
	SunHawk = {
		hp = 135,
		candy = 510,
		power = "Fly",
		tameable = false,
		count = 1,
		size = 13,
		speed = 9,
		color = Color3.fromRGB(255, 180, 40),
		area = { x = 580, z = 0, radius = 170, minY = 52 },
	},
	SnowOwl = {
		hp = 110,
		candy = 440,
		power = "Glide",
		tameable = true,
		count = 3,
		size = 4,
		speed = 12,
		color = Color3.fromRGB(235, 240, 255),
		area = { x = 60, z = 570, radius = 160, minY = 52 },
	},
	FrostSpider = {
		hp = 110,
		candy = 440,
		power = "Bounce",
		tameable = true,
		count = 3,
		size = 4,
		speed = 12,
		color = Color3.fromRGB(130, 200, 255),
		area = { x = 60, z = 570, radius = 160, minY = 52 },
	},
	Yeti = {
		hp = 330,
		candy = 1320,
		power = "IceSlide",
		tameable = false,
		count = 1,
		size = 13,
		speed = 9,
		color = Color3.fromRGB(230, 240, 255),
		area = { x = 60, z = 570, radius = 160, minY = 52 },
	},
	EmberBat = {
		hp = 450,
		candy = 1800,
		power = "Glide",
		tameable = true,
		count = 3,
		size = 4,
		speed = 12,
		color = Color3.fromRGB(255, 100, 40),
		area = { x = 480, z = -470, radius = 130, minY = 52 },
	},
	EmberSpirit = {
		hp = 450,
		candy = 1800,
		power = "Float",
		tameable = true,
		count = 3,
		size = 4,
		speed = 12,
		color = Color3.fromRGB(255, 150, 50),
		area = { x = 480, z = -470, radius = 130, minY = 52 },
	},
	MagmaGolem = {
		hp = 1350,
		candy = 5400,
		power = "Smash",
		tameable = false,
		count = 1,
		size = 13,
		speed = 9,
		color = Color3.fromRGB(120, 60, 40),
		area = { x = 480, z = -470, radius = 130, minY = 52 },
	},
	CupcakeSpider = {
		hp = 2600,
		candy = 10400,
		power = "Bounce",
		tameable = true,
		count = 3,
		size = 4,
		speed = 12,
		color = Color3.fromRGB(255, 140, 200),
		area = { x = 530, z = 430, radius = 130, minY = 52 },
	},
	RainbowBird = {
		hp = 3380,
		candy = 13520,
		power = "Glide",
		tameable = true,
		count = 3,
		size = 5,
		speed = 12,
		color = Color3.fromRGB(255, 120, 220),
		area = { x = 530, z = 430, radius = 130, minY = 52 },
	},
	CandyDragon = {
		hp = 10400,
		candy = 41600,
		power = "Fly",
		tameable = false,
		count = 1,
		size = 18,
		speed = 9,
		color = Color3.fromRGB(255, 120, 200),
		area = { x = 530, z = 430, radius = 130, minY = 52 },
	},
}

Config.CreatureWorld = {
	spawnRadius = 190, -- rond het midden van de hub
	minGroundY = 54,
	avoidRadius = 40, -- niet op het plein bij de spawn
	nearSpawnChance = 0.3, -- deel van de wezens net buiten het plein, zodat je er snel een ziet
	nearSpawnBand = 35, -- studs buiten avoidRadius
	respawnSeconds = 8,
	wanderEvery = { 2, 5 }, -- seconden tussen nieuwe looprichtingen
	wanderDistance = 22,
	sleepDistance = 320, -- verder van alle spelers: wezen slaapt (verankerd, loopt niet)
}

Config.PowerOrb = {
	seconds = 45, -- zo lang geeft een krachtbol de kracht
	lifetime = 25, -- zo lang blijft een bol liggen
	pickupRadius = 5,
	size = 2.8,
	specialChance = 0.6, -- kans op een gave kracht (vliegen, zweven, springen, dashen) i.p.v. die van het wezen
	powers = {
		{ power = "Fly", label = "FLY!", color = Color3.fromRGB(255, 215, 50) },
		{ power = "Glide", label = "GLIDE!", color = Color3.fromRGB(185, 100, 255) },
		{ power = "Bounce", label = "BOUNCE!", color = Color3.fromRGB(90, 235, 80) },
		{ power = "Sprint", label = "DASH!", color = Color3.fromRGB(255, 140, 40) },
	},
}

-- ---------- Power Event (zelfde verhaal als de Roblox-eventpagina "Event: Steal Powers!") ----------
-- De krachtbollen (vliegen, zweven, springen, dashen) zijn blijvend (Config.PowerOrb). Het event zelf geeft
-- extra snoep en de knop met aftelklok. Datums in UTC (os.time): 19 dec 17:30 t/m 28 dec 17:30 Belgische tijd.
Config.Event = {
	name = "POWER EVENT",
	starts = 1797697800,
	ends = 1798475400,
	candyBonus = 0.10, -- +10% op snoep dat je zelf verdient (oppakken, verslaan, zee, AFK, farm)
}

function Config.eventActive(now: number): boolean
	return now >= Config.Event.starts and now < Config.Event.ends
end

-- Hints na de tutorial: pijlen pas als het zin heeft (niet meteen alles tegelijk).
Config.Hints = {
	swordCandy = 2000, -- pas vanaf zoveel snoep wijzen naar de zwaardwinkel (en alleen als je het volgende zwaard kunt kopen)
	seconds = 40, -- zo lang blijven de pijlen staan
}

-- Badges: id van het Creator Hub (Badges). 0 = nog niet aangemaakt.
Config.Badges = {
	Welcome = 151349972621757, -- eerste keer in de game
	FirstMonster = 3817320094150331, -- eerste drankje gebrouwen
	BossBonker = 224978910577115, -- eerste poortbaas verslagen
	Collector = 504530306997571, -- 10 verschillende monsters
	HomeSweetHome = 1400780427741580, -- eigen huis gekocht
	SlimeKing = 611687548755052, -- de laatste baas (King Slime) verslagen
}

-- Baas-stamp: om de zoveel tijd een rode cirkel op de grond, dan een stamp die je wegduwt (geen schade).
-- Zo gebeurt er meer bij een baas dan alleen slaan; wie op tijd wegspringt, blijft staan.
-- push 70 smeet je bij een T-Rex (grote cirkel) van het eiland af: zachter, en de duw wordt zwakker naar de rand toe.
Config.BossSlam = { every = 7, warn = 1.2, radius = 18, push = 34, up = 34, range = 60 }

-- Sprinten: Shift ingedrukt houden (pc), loopsnelheid maal dit.
Config.Sprint = { mult = 1.5 }

-- AFK-zone: wie stilstaat in de cirkel krijgt snoep per minuut. Vast bedrag, dus later in de game klein.
Config.Afk = {
	candyPerMinute = 25,
	radius = 11, -- studs rond het midden (Workspace.AfkZone, de grote groene pot)
}

-- Schatkist in de stad (Props.DailyChest): om de paar minuten open, per speler. Er valt altijd snoep en een
-- krachtbol uit, soms ook een 2x-boost of de jackpot. Snoep groeit mee met je hoogste eiland (potionPrice x share).
Config.Chest = {
	cooldown = 180, -- seconden tot hij weer open mag
	minCandy = 60,
	share = 0.1,
	reach = 16, -- zo dichtbij moet je staan (studs)
	jackpotChance = 0.08,
	jackpotMult = 5,
	boostChance = 0.15,
	boostSeconds = 3 * 60,
	orbKind = "BatBuddy",
}

-- Starter Pack na de tutorial (TikTok-tip: een flinke beloning in de eerste 5 minuten). Eenmalig.
Config.Starter = { candy = 500, boostSeconds = 10 * 60 }

-- Huisdier: loopt achter je over de grond.
Config.Pet = {
	scale = 0.7, -- t.o.v. het wilde wezen
	maxHeight = 7, -- studs: een getemde baas wordt een huisdier op maat, geen reus
	offset = Vector3.new(3, 0, 4), -- rechts achter je
	maxSpeed = 30,
	teleportDistance = 45,
}

Config.Tame = {
	windowSeconds = 6, -- zo lang is een verslagen tembaar wezen duizelig en tembaar
	petCandyBonus = 0.25, -- +25% snoep met een huisdier
}

-- Eigen huis: een zwevend eiland per speler, met wei (getemde dieren) en aquarium. Server beslist.
Config.Home = {
	price = 5000, -- snoep om het huis te kopen
	freeAtMonsters = 10, -- of gratis zodra je zoveel verschillende monsters hebt
	-- 7 plots (max 7 spelers per server), in een boog boven de zee in het zuiden, ver uit elkaar.
	-- Moet gelijk zijn aan POSITIONS in map/home_islands_terrain.luau (daar staat het terrein).
	positions = {
		Vector3.new(-900, 300, 1000),
		Vector3.new(-600, 300, 1180),
		Vector3.new(-300, 300, 1000),
		Vector3.new(0, 300, 1180),
		Vector3.new(300, 300, 1000),
		Vector3.new(600, 300, 1180),
		Vector3.new(900, 300, 1000),
	},
	farmMax = 6, -- zoveel getemde dieren lopen op je wei
	petScale = 1.6, -- t.o.v. het wilde wezen (was 0.8: te klein op de wei)
	petMaxHeight = 11, -- studs: getemde bazen worden geen reuzen
	candyRate = 0.5, -- per minuut: som van de snoep-waarde van je farmdieren x dit
	tickSeconds = 60,
	offlineMaxHours = 2, -- zo lang groeit snoep door als je weg bent
	aquariumFish = { "ReefClownfish", "BlueTang", "Seahorse", "GoldenArowana", "EmberPuffer", "DragonKoi" },
	fishSize = 12, -- was 3.5: vissen waren piepklein in het aquarium
	sharkSize = 26,
	aquariumMax = 10, -- zoveel vissen en haaien passen in je aquarium
	fallY = 150, -- lager dan dit bij je huis = terug naar het begin van je eiland
}

-- Farm verzorgen (deel 2): blijheid per dier, voeren en aaien, Farm Shop. Server beslist.
Config.Farm = {
	decayHours = 4, -- zo lang tot een gevoerd dier weer verdrietig is
	troughDecay = 1.5, -- Golden Trough: blijheid zakt zoveel keer trager
	feedCost = 10, -- snoep per keer voeren
	petAmount = 0.2, -- aaien vult dit deel van de balk
	petAmountBrush = 0.35, -- met de Pet Brush
	makerBonus = 0.25, -- Candy Maker: +25% farmsnoep per niveau
	snackBonus = 0.5, -- Snack Bar: blijheid gaat 50% trager omlaag per niveau
	petCooldown = 15, -- seconden tussen twee aaien per dier
	reach = 14, -- zo dichtbij moet je staan (studs)
	sadIncome = 0.5, -- opbrengst van een verdrietig dier (blij = 1)
	defeatsToAdd = 3,
	-- Name tag: geef een farmdier een eigen naam (Robux). productId = 0 tot het product op het Creator Hub bestaat;
	-- in Studio is het dan gratis om te testen.
	nameTag = { robux = 5, productId = 3744945969, maxLength = 14 }, -- een dier dat je zo vaak versloeg (of temde) mag op je farm
	-- Farm Shop; volgorde = volgorde in het venster
	shop = {
		{ id = "Pen", name = "Bigger Pen", prices = { 500, 1500, 4000 }, extra = 2, color = "lime" },
		{ id = "Trough", name = "Golden Trough", prices = { 2000 }, color = "gold" },
		{ id = "Flowers", name = "Flower Beds", prices = { 300 }, color = "pink" },
		{ id = "Swing", name = "Swing", prices = { 800 }, color = "blue" },
		{ id = "Fountain", name = "Fountain", prices = { 1500 }, color = "purple" },
		{ id = "Maker", name = "Candy Maker", prices = { 2500, 8000, 25000 }, color = "pink" },
		{ id = "Tank", name = "Bigger Aquarium", prices = { 1500, 5000 }, extra = 3, color = "sky" },
		{ id = "Snacks", name = "Snack Bar", prices = { 1200, 4000 }, color = "gold" },
		{ id = "Brush", name = "Pet Brush", prices = { 900 }, color = "blue" },
	},
}

-- Snel reizen tussen eilanden (Islands-knop)
Config.Travel = { cooldown = 3 }

Config.Save = {
	storeName = "BecomeAMonster_v1",
	autosaveSeconds = 60,
}

-- ---------- weer (TikTok-tip: dynamisch weer met zachte overgangen en effect op het spel) ----------
-- Nooit pikdonker (harde regel). Regen = Candy Rain, mist = gouden wezens, onweer = bliksemflitsen.
Config.Weather = {
	transitionSeconds = 25, -- zo lang duurt een overgang
	firstClearSeconds = 120, -- na de start eerst even zonnig
	states = {
		Clear = { weight = 5, duration = { 150, 240 } },
		Rain = { weight = 3, duration = { 70, 110 } },
		Storm = { weight = 1, duration = { 50, 80 } },
		Fog = { weight = 2, duration = { 60, 100 } },
	},
	candyRain = {
		Rain = 0.8, -- seconden tussen vallende snoepjes
		Storm = 0.5,
		extraMax = 40, -- bovenop Config.Candy.maxActive
		fallHeight = 70,
	},
	lightningEvery = { 7, 15 }, -- seconden, alleen bij Storm
	golden = { chance = 0.3, candyMult = 3 }, -- bij mist
	-- uitzicht per weer (client); helder = de waarden van de map zelf
	looks = {
		Rain = {
			brightness = 2.2,
			density = 0.36,
			haze = 2.2,
			sat = 0.02,
			tint = Color3.fromRGB(225, 232, 255),
			rain = 1,
		},
		Storm = {
			brightness = 1.8,
			density = 0.42,
			haze = 2.8,
			sat = -0.05,
			tint = Color3.fromRGB(210, 215, 245),
			rain = 2,
		},
		Fog = {
			brightness = 2.6,
			density = 0.55,
			haze = 3.5,
			sat = 0.05,
			tint = Color3.fromRGB(245, 240, 255),
			rain = 0,
		},
	},
}

-- ---------- volgend doel (altijd 1 doel in beeld, beloning in snoep) ----------
-- Eerste doelen duren 1-2 minuten, later langer. hint = waar de grondpijlen heen wijzen als je op het doel tikt.
-- kind: "stat" (levenslange teller), "found" (verschillende monsters), "sword" (zwaard in bezit).
-- Doelen: de rode draad van de game. Elk eiland eindigt met zijn poortbaas (Config.Zones[i].boss);
-- die verslaan opent het volgende eiland. Laatste doel: de King Slime = je hebt de game uitgespeeld.
-- kind: stat | found | sword | boss (id = baas) | zone (id = eiland open). hint: waar de GO-pijlen heen wijzen.
Config.Goals = {
	{ text = "Grab 25 candy", kind = "stat", stat = "candy", need = 25, candy = 25, hint = "candy" },
	{
		text = "Bonk 3 creatures with your sword",
		kind = "stat",
		stat = "defeated",
		need = 3,
		candy = 40,
		hint = "creature",
	},
	{ text = "Brew a potion", kind = "stat", stat = "brewed", need = 1, candy = 50, hint = "cauldron" },
	{ text = "Brew potions: get 2 monsters", kind = "found", need = 2, candy = 200, hint = "cauldron" },
	{ text = "Get the Candy Cane", kind = "sword", id = "CandyCane", need = 1, candy = 250, hint = "shop" },
	{ text = "Defeat the Jungle King", kind = "boss", id = "JungleKing", candy = 400, hint = "boss" },
	{ text = "Open Crystal Caves", kind = "zone", id = "CrystalCaves", candy = 300, hint = "gate" },
	{ text = "Tame a pet", kind = "stat", stat = "tamed", need = 1, candy = 400, hint = "creature" },
	{ text = "Brew potions: get 5 monsters", kind = "found", need = 5, candy = 600, hint = "cauldron" },
	{ text = "Defeat the Ancient Guardian", kind = "boss", id = "AncientGuardian", candy = 1500, hint = "boss" },
	{ text = "Open Sunny Dunes", kind = "zone", id = "SunnyDunes", candy = 1000, hint = "gate" },
	{ text = "Get the Lollipop Blade", kind = "sword", id = "Lollipop", need = 1, candy = 1500, hint = "shop" },
	{ text = "Bonk 40 creatures", kind = "stat", stat = "defeated", need = 40, candy = 2000, hint = "creature" },
	{ text = "Defeat the Tyrant Rex", kind = "boss", id = "TyrantRex", candy = 5000, hint = "boss" },
	{ text = "Open Frosty Peaks", kind = "zone", id = "FrostyPeaks", candy = 4000, hint = "gate" },
	{ text = "Brew potions: get 10 monsters", kind = "found", need = 10, candy = 8000, hint = "cauldron" },
	{ text = "Defeat the Frost Mammoth", kind = "boss", id = "FrostMammoth", candy = 20000, hint = "boss" },
	{ text = "Open Lava Land", kind = "zone", id = "LavaLand", candy = 15000, hint = "gate" },
	{ text = "Get the Star Blade", kind = "sword", id = "StarBlade", need = 1, candy = 30000, hint = "shop" },
	{ text = "Defeat the Bone Hydra", kind = "boss", id = "BoneHydra", candy = 80000, hint = "boss" },
	{ text = "Open Candy Castle", kind = "zone", id = "CandyCastle", candy = 60000, hint = "gate" },
	{ text = "Bonk 80 creatures", kind = "stat", stat = "defeated", need = 80, candy = 100000, hint = "creature" },
	{ text = "Defeat the King Slime", kind = "boss", id = "KingSlime", candy = 500000, hint = "boss" },
}

-- ---------- Robux-extra's: gemak, nooit de sterkste monsters (zie vault/01 Design/Concurrentie-onderzoek.md) ----------
-- gamePassId/productId = 0: nog niet aangemaakt, de knop zegt dan "coming soon".
Config.Passes = {
	{
		id = "DoubleCandy",
		name = "Double Candy",
		desc = "All candy counts double",
		robux = 149,
		gamePassId = 2121323632,
		attr = "PassCandyMult",
		mult = 2,
	},
	{
		id = "DoubleSpeed",
		name = "Super Speed",
		desc = "Run twice as fast",
		robux = 79,
		gamePassId = 2121347664,
		attr = "SpeedMult",
		mult = 2,
	},
	{
		id = "DoublePower",
		name = "Double Power",
		desc = "Your sword bonks twice as hard",
		robux = 149,
		gamePassId = 2120357682,
		attr = "DamageMult",
		mult = 2,
	},
	{
		id = "CandyMagnet",
		name = "Candy Magnet",
		desc = "Grab candy from 3x further",
		robux = 199,
		gamePassId = 2122241631,
		attr = "MagnetMult",
		mult = 3,
	},
}
Config.LuckyPotion = { robux = 25, productId = 3744945188, rolls = 3 } -- volgende drankje: 3 keer rollen, de zeldzaamste telt

-- Zeeleven (alleen client, cosmetisch). Vissen zwemmen rondjes in diep water rond de eilanden.
Config.SeaLife = {
	waterY = 48, -- wateroppervlak
	minDepth = 10, -- alleen waar de bodem minstens zo diep ligt
	swimDepth = { 2, 5 }, -- studs onder het oppervlak
	bounds = { minX = -760, maxX = 290, minZ = -780, maxZ = 470 },
	animDistance = 220, -- verder weg: niet animeren (performance)
	hideDistance = 420, -- verder weg: helemaal verbergen
	-- naam = { aantal, lengte in studs (de vis wordt daarop geschaald), snelheid studs/s }
	fish = {
		ReefClownfish = { 10, 2.4, 5 },
		BlueTang = { 10, 2.6, 6 },
		Seahorse = { 5, 2.2, 1.5 },
		EmberPuffer = { 4, 3, 3 },
		FlyingFish = { 5, 3.5, 9 },
		GoldenArowana = { 4, 6, 6 },
		DragonKoi = { 3, 8, 4 },
		Stingray = { 4, 9, 4 },
		CrystalManta = { 2, 20, 5 },
		WhaleShark = { 1, 40, 4 },
	},
}

-- Ervaring en levels (zeemonsters verslaan geeft XP).
Config.Xp = { base = 100, growth = 1.3, maxLevel = 99 }

-- Zeemonsters: haaien in het water rond de eilanden. Verslaan = snoep + XP, met een kans op hun skin.
-- Verslaan, niet vermoorden: sterretjes, poef, en ze komen later terug.
Config.SeaMonsters = {
	surfaceY = 46, -- hoogte waarop ze zwemmen (water = 48), zodat zwemmende spelers ze kunnen raken
	maxDistance = 330, -- alleen zwemrondjes zo dicht bij het midden (bereikbaar vanaf de eilanden)
	respawnSeconds = 40,
	fleeSeconds = 2.5,
	fleeMult = 2.2,
	kinds = {
		Hammerhead = {
			hp = 45,
			candy = 110,
			xp = 30,
			skinChance = 0.2,
			count = 3,
			length = 12,
			speed = 8,
			color = Color3.fromRGB(120, 150, 175),
		},
		GreatWhite = {
			hp = 60,
			candy = 150,
			xp = 40,
			skinChance = 0.15,
			count = 3,
			length = 14,
			speed = 8,
			color = Color3.fromRGB(150, 170, 190),
		},
		TigerShark = {
			hp = 80,
			candy = 200,
			xp = 55,
			skinChance = 0.12,
			count = 2,
			length = 16,
			speed = 7,
			color = Color3.fromRGB(150, 130, 95),
		},
		Megalodon = {
			hp = 600,
			candy = 2000,
			xp = 400,
			skinChance = 0.05,
			count = 1,
			length = 36,
			speed = 5,
			color = Color3.fromRGB(90, 105, 125),
			boss = true,
		},
	},
}

return Config
