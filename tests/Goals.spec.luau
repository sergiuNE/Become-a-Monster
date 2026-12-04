local Goals = require("../src/ReplicatedStorage/Shared/Core/Goals")

return {
	["stat goal counts the lifetime stat"] = function()
		local have, need = Goals.progress({ kind = "stat", stat = "defeated", need = 3 }, { stats = { defeated = 2 } })
		assert(have == 2 and need == 3)
	end,
	["progress never goes past the goal"] = function()
		-- de balk mag niet over 100% lopen als je al veel verder bent
		local have = Goals.progress({ kind = "stat", stat = "candy", need = 25 }, { stats = { candy = 16000 } })
		assert(have == 25)
	end,
	["found counts different monsters, not copies"] = function()
		local have = Goals.progress({ kind = "found", need = 3 }, { owned = { Slimey = 5, Ghosty = 1, Bony = 0 } })
		assert(have == 2)
	end,
	["sword goal is done once you own the sword"] = function()
		assert(not Goals.done({ kind = "sword", id = "CandyCane" }, { swords = { WoodenSword = true } }))
		assert(Goals.done({ kind = "sword", id = "CandyCane" }, { swords = { CandyCane = true } }))
	end,
	["missing data is zero progress, not an error"] = function()
		local have = Goals.progress({ kind = "stat", stat = "brewed", need = 1 }, {})
		assert(have == 0)
	end,
}
