local Rewards = require("../src/ReplicatedStorage/Shared/Core/Rewards")

local H = 3600
return {
	["first daily ever is day 1"] = function()
		local ok, streak = Rewards.daily(0, 0, 1000, 20 * H, 48 * H, 7)
		assert(ok and streak == 1)
	end,
	["daily too soon is refused with the time left"] = function()
		local ok, _, left = Rewards.daily(1000, 3, 1000 + 10 * H, 20 * H, 48 * H, 7)
		assert(not ok and left == 10 * H)
	end,
	["daily next day continues the streak"] = function()
		local ok, streak = Rewards.daily(1000, 3, 1000 + 21 * H, 20 * H, 48 * H, 7)
		assert(ok and streak == 4)
	end,
	["daily after day 7 wraps to day 1"] = function()
		local _, streak = Rewards.daily(1000, 7, 1000 + 21 * H, 20 * H, 48 * H, 7)
		assert(streak == 1)
	end,
	["daily after too long away resets to day 1"] = function()
		-- Kinderen die een weekend weg zijn beginnen opnieuw, maar verliezen niets wat ze al hebben.
		local _, streak = Rewards.daily(1000, 5, 1000 + 50 * H, 20 * H, 48 * H, 7)
		assert(streak == 1)
	end,
	["free spin wins over extra spins"] = function()
		local kind = Rewards.spinSource(0, 3, 5 * H, 4 * H)
		assert(kind == "free")
	end,
	["extra spin is used while free is cooling down"] = function()
		local kind, left = Rewards.spinSource(1000, 2, 1000 + H, 4 * H)
		assert(kind == "extra" and left == 3 * H)
	end,
	["second free spin in the same period"] = function()
		-- twee gratis spins per periode: na de eerste is de tweede nog gratis, na de tweede niet meer
		assert(Rewards.spinSource(1000, 0, 1000 + H, 4 * H, 1, 2) == "free")
		assert(Rewards.spinSource(1000, 0, 1000 + H, 4 * H, 2, 2) == "none")
	end,
	["no spins left says how long"] = function()
		local kind, left = Rewards.spinSource(1000, 0, 1000 + H, 4 * H)
		assert(kind == "none" and left == 3 * H)
	end,
	["weighted pick hits every segment at its edges"] = function()
		assert(Rewards.pick({ 1, 1, 2 }, 0) == 1)
		assert(Rewards.pick({ 1, 1, 2 }, 0.26) == 2)
		assert(Rewards.pick({ 1, 1, 2 }, 0.99) == 3)
	end,
}
