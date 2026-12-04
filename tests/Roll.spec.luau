local Roll = require("../src/ReplicatedStorage/Shared/Core/Roll")

local RARITIES = {
	{ id = "Common", weight = 60 },
	{ id = "Uncommon", weight = 25 },
	{ id = "Rare", weight = 10 },
	{ id = "Epic", weight = 4 },
	{ id = "Legendary", weight = 0.9 },
	{ id = "Mythic", weight = 0.1 },
}

local MONSTERS = {
	Slimey = { zone = "PumpkinTown", rarity = "Common", power = "Bounce" },
	PumpkinPal = { zone = "PumpkinTown", rarity = "Common", power = "Roll" },
	MiniMummy = { zone = "PumpkinTown", rarity = "Common", power = "Magnet" },
	Ghosty = { zone = "PumpkinTown", rarity = "Uncommon", power = "Float" },
	PumpkinKing = { zone = "PumpkinTown", rarity = "Mythic", power = "Roll" },
	WolfyPup = { zone = "GlowWoods", rarity = "Uncommon", power = "Sprint" },
}

return {
	["r = 0 geeft altijd de eerste, r net onder 1 de laatste"] = function()
		assert(Roll.pickWeighted(RARITIES, 0) == "Common")
		assert(Roll.pickWeighted(RARITIES, 0.99999) == "Mythic")
	end,

	["de grens tussen Common en Uncommon ligt op 60%"] = function()
		-- Precies hier beslist de kans of een speler een betere roll krijgt dan beloofd.
		assert(Roll.pickWeighted(RARITIES, 0.5999) == "Common")
		assert(Roll.pickWeighted(RARITIES, 0.6001) == "Uncommon")
	end,

	["een drankje geeft nooit een monster uit een andere zone"] = function()
		for i = 0, 99 do
			for j = 0, 9 do
				local name = Roll.potion(RARITIES, MONSTERS, "PumpkinTown", i / 100, j / 10)
				assert(MONSTERS[name].zone == "PumpkinTown", name .. " hoort niet in PumpkinTown")
			end
		end
	end,

	["rarities die in de zone ontbreken tellen niet mee"] = function()
		-- PumpkinTown heeft geen Rare/Epic/Legendary in deze set: hun kans gaat naar de rest,
		-- nooit naar een lege roll.
		local c = Roll.chances(RARITIES, MONSTERS, "PumpkinTown")
		local sum = 0
		for _, p in c do
			sum += p
		end
		assert(math.abs(sum - 1) < 1e-9, "kansen tellen op tot " .. sum)
	end,

	["Mythic is zeldzaam maar mogelijk"] = function()
		local c = Roll.chances(RARITIES, MONSTERS, "PumpkinTown")
		assert(c.PumpkinKing > 0 and c.PumpkinKing < 0.002, "Mythic-kans " .. c.PumpkinKing)
	end,

	["Commons delen hun kans eerlijk"] = function()
		local c = Roll.chances(RARITIES, MONSTERS, "PumpkinTown")
		assert(math.abs(c.Slimey - c.PumpkinPal) < 1e-12)
	end,
	["lucky potion keeps the rarest roll"] = function()
		-- de Robux-potion mag nooit slechter uitvallen dan een gewone
		local rar = { { id = "Common", weight = 60 }, { id = "Rare", weight = 10 }, { id = "Mythic", weight = 0.1 } }
		local mons = {
			A = { rarity = "Common", zone = "Z" },
			B = { rarity = "Mythic", zone = "Z" },
			C = { rarity = "Rare", zone = "Z" },
		}
		assert(Roll.bestOf(rar, mons, { "A", "C", "B" }) == "B")
		assert(Roll.bestOf(rar, mons, { "A", "A" }) == "A")
	end,
}
