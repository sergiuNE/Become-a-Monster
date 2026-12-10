--!strict
-- Level uit XP (puur, geen Instances). Level 1 bij 0 XP; elk level kost Config.Xp.growth keer meer dan het vorige.
local Config = require(script.Parent.Config)

local Levels = {}

-- XP nodig om van level n naar n+1 te gaan
function Levels.cost(n: number): number
	return math.floor(Config.Xp.base * Config.Xp.growth ^ (n - 1))
end

function Levels.levelFor(xp: number): number
	local level, need = 1, Levels.cost(1)
	while xp >= need and level < Config.Xp.maxLevel do
		xp -= need
		level += 1
		need = Levels.cost(level)
	end
	return level
end

-- (xp binnen dit level, xp nodig voor het volgende)
function Levels.progress(xp: number): (number, number)
	local level, need = 1, Levels.cost(1)
	while xp >= need and level < Config.Xp.maxLevel do
		xp -= need
		level += 1
		need = Levels.cost(level)
	end
	return xp, need
end

return Levels
