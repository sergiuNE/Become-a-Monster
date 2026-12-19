--!strict
-- Pure logica voor drankjes: geen Instances, geen Roblox-types (testbaar met Lune).
-- r, r1, r2 zijn willekeurige getallen in [0, 1) die de aanroeper levert.

local Roll = {}

export type Weighted = { id: string, weight: number }
export type MonsterDef = { zone: string, rarity: string, power: string, boss: boolean? }

-- Kiest een id op gewicht. Gewichten hoeven niet op te tellen tot 100.
function Roll.pickWeighted(list: { Weighted }, r: number): string
	local total = 0
	for _, w in list do
		total += w.weight
	end
	assert(total > 0, "geen gewichten")
	local t = r * total
	for _, w in list do
		if t < w.weight then
			return w.id
		end
		t -= w.weight
	end
	return list[#list].id
end

-- Monsters van een zone per rarity, op naam gesorteerd (vaste volgorde = reproduceerbaar).
function Roll.pool(monsters: { [string]: MonsterDef }, zone: string): { [string]: { string } }
	local byRarity: { [string]: { string } } = {}
	for name, def in monsters do
		if def.zone == zone and not def.boss then -- bazen zijn geen drankje-monsters
			byRarity[def.rarity] = byRarity[def.rarity] or {}
			table.insert(byRarity[def.rarity], name)
		end
	end
	for _, names in byRarity do
		table.sort(names)
	end
	return byRarity
end

-- Rolt een monster: eerst rarity (alleen rarities die in de zone bestaan), dan een monster daarbinnen.
function Roll.potion(
	rarities: { Weighted },
	monsters: { [string]: MonsterDef },
	zone: string,
	r1: number,
	r2: number
): string
	local pool = Roll.pool(monsters, zone)
	local present: { Weighted } = {}
	for _, w in rarities do
		if pool[w.id] then
			table.insert(present, w)
		end
	end
	assert(#present > 0, "zone zonder monsters: " .. zone)
	local rarity = Roll.pickWeighted(present, r1)
	local names = pool[rarity]
	return names[math.clamp(math.floor(r2 * #names) + 1, 1, #names)]
end

-- Lucky Potion: van een paar gerolde monsters het zeldzaamste (rarities staan van vaak naar zeldzaam).
function Roll.bestOf(rarities: { Weighted }, monsters: { [string]: MonsterDef }, names: { string }): string
	local rank: { [string]: number } = {}
	for i, w in rarities do
		rank[w.id] = i
	end
	local best = names[1]
	for _, n in names do
		if (rank[monsters[n].rarity] or 0) > (rank[monsters[best].rarity] or 0) then
			best = n
		end
	end
	return best
end

-- Kans (0..1) per monster in een zone, voor de Potion Lab-UI.
function Roll.chances(rarities: { Weighted }, monsters: { [string]: MonsterDef }, zone: string): { [string]: number }
	local pool = Roll.pool(monsters, zone)
	local total = 0
	for _, w in rarities do
		if pool[w.id] then
			total += w.weight
		end
	end
	local out = {}
	for _, w in rarities do
		local names = pool[w.id]
		if names then
			for _, n in names do
				out[n] = w.weight / total / #names
			end
		end
	end
	return out
end

return Roll
