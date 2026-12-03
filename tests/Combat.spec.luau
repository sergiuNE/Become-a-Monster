local Combat = require("../src/ReplicatedStorage/Shared/Core/Combat")

local SWORDS = { { id = "WoodenSword" }, { id = "CandyCane" }, { id = "Lollipop" } }

return {
	["a target exactly at reach straight ahead is a hit"] = function()
		assert(Combat.inReach(0, 10, 0, 1, 10, 0.2))
	end,
	["a target just past reach is a miss"] = function()
		assert(not Combat.inReach(0, 10.01, 0, 1, 10, 0.2))
	end,
	["a target behind you is a miss, even close by"] = function()
		-- Kinderen draaien veel; achter je tikken voelt als valsspelen voor de ander.
		assert(not Combat.inReach(0, -4, 0, 1, 10, 0.2))
	end,
	["a target pressed against you is always a hit"] = function()
		assert(Combat.inReach(0, -1, 0, 1, 10, 0.2))
	end,
	["damage is never below 1"] = function()
		assert(Combat.damage(1, 0.1) == 1)
	end,
	["damage scales with the monster bonus"] = function()
		assert(Combat.damage(4, 1.5) == 6)
	end,
	["hp never goes negative and 0 means defeated"] = function()
		local hp, done = Combat.hit(3, 10)
		assert(hp == 0 and done)
		local hp2, done2 = Combat.hit(5, 2)
		assert(hp2 == 3 and not done2)
	end,
	["cooldown blocks a second swing too soon"] = function()
		assert(Combat.cooldownOk(nil, 0, 0.35))
		assert(not Combat.cooldownOk(1, 1.2, 0.35))
		assert(Combat.cooldownOk(1, 1.35, 0.35))
	end,
	["next sword walks the path and stops at the best"] = function()
		assert(Combat.nextSword(SWORDS, "WoodenSword") == 2)
		assert(Combat.nextSword(SWORDS, "Lollipop") == nil)
		assert(Combat.nextSword(SWORDS, "Unknown") == 1)
	end,
}
