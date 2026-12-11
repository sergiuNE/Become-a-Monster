--!strict
-- Pure regels voor het "volgend doel" (Config.Goals). Geen Instances, zodat Lune het kan testen.
-- Een doel: { kind = "stat" | "found" | "sword" | "boss" | "zone", stat?, id?, need }.
-- data: { stats = {..}, owned = {..}, swords = {..} } (zoals in DataService/StateSync).

local Goals = {}

-- Geeft (have, need), have afgekapt op need.
function Goals.progress(goal: any, data: any): (number, number)
	local need = goal.need or 1
	local have = 0
	if goal.kind == "stat" then
		have = (data.stats and data.stats[goal.stat]) or 0
	elseif goal.kind == "found" then
		for _, n in data.owned or {} do
			if n > 0 then
				have += 1
			end
		end
	elseif goal.kind == "sword" then
		have = if data.swords and data.swords[goal.id] then 1 else 0
		need = 1
	elseif goal.kind == "boss" then
		have = if data.bosses and data.bosses[goal.id] then 1 else 0
		need = 1
	elseif goal.kind == "zone" then
		have = if data.zones and data.zones[goal.id] then 1 else 0
		need = 1
	end
	return math.min(have, need), need
end

function Goals.done(goal: any, data: any): boolean
	local have, need = Goals.progress(goal, data)
	return have >= need
end

return Goals
