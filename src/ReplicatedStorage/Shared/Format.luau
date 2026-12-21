--!strict
-- Getallen kort: 950, 1.5K, 400K, 2.4M. Overal in beeld hetzelfde.

local Format = {}

function Format.short(n: number): string
	local v = math.floor(n)
	for _, u in { { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
		local size = u[1] :: number
		if v >= size then
			-- naar beneden afronden op 1 cijfer: nooit meer tonen dan je hebt
			local t = math.floor(v / size * 10) / 10
			return (string.gsub(("%.1f"):format(t), "%.0$", "")) .. (u[2] :: string)
		end
	end
	return tostring(v)
end

return Format
