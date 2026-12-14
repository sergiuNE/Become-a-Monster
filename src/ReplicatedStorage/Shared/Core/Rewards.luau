--!strict
-- Pure regels voor daily, spin en quests. Alleen getallen, zodat Lune het kan testen.

local Rewards = {}

-- Mag je de daily claimen? Geeft (ok, nieuweStreak, wachtSeconden).
-- Te lang weg (resetAfter) = opnieuw dag 1. Na de laatste dag = weer dag 1.
function Rewards.daily(
	lastDaily: number,
	streak: number,
	now: number,
	cooldown: number,
	resetAfter: number,
	days: number
): (boolean, number, number)
	local elapsed = now - lastDaily
	if lastDaily > 0 and elapsed < cooldown then
		return false, streak, cooldown - elapsed
	end
	if lastDaily == 0 or elapsed >= resetAfter then
		return true, 1, 0
	end
	return true, streak % days + 1, 0
end

-- Gratis spin klaar? Geeft (soort, wachtSeconden): "free", "extra" of "none".
-- freeUsed/perCycle: meerdere gratis spins per periode (standaard 1, zoals vroeger).
function Rewards.spinSource(
	lastFree: number,
	extra: number,
	now: number,
	cooldown: number,
	freeUsed: number?,
	perCycle: number?
): (string, number)
	local left = cooldown - (now - lastFree)
	if left <= 0 then
		return "free", 0
	end
	local per = perCycle or 1
	if (freeUsed or per) < per then
		return "free", left
	end
	if extra > 0 then
		return "extra", left
	end
	return "none", left
end

-- Kies een vak met gewichten; r in [0, 1).
function Rewards.pick(weights: { number }, r: number): number
	local total = 0
	for _, w in weights do
		total += w
	end
	local x = r * total
	for i, w in weights do
		x -= w
		if x < 0 then
			return i
		end
	end
	return #weights
end

-- Dagnummer (UTC) voor dagelijkse quests.
function Rewards.dayOf(now: number): number
	return now // 86400
end

return Rewards
