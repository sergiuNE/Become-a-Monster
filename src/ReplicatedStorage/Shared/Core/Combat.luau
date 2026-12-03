--!strict
-- Pure regels voor tikken. Geen Instances, alleen getallen, zodat Lune het kan testen.

local Combat = {}

-- Is een doel raak? Afstand op de grond tot reach, en vooruit binnen de boog.
-- (dx, dz) = doel min speler; (fx, fz) = kijkrichting van de speler.
function Combat.inReach(dx: number, dz: number, fx: number, fz: number, reach: number, arcDot: number): boolean
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist > reach then
		return false
	end
	if dist < 1.5 then
		return true -- tegen je aan staat telt altijd
	end
	local fl = math.sqrt(fx * fx + fz * fz)
	if fl == 0 then
		return false
	end
	return (dx * fx + dz * fz) / (dist * fl) >= arcDot
end

-- Schade van een tik: zwaard maal monsterbonus, minstens 1.
function Combat.damage(swordDamage: number, monsterBonus: number): number
	return math.max(1, math.floor(swordDamage * monsterBonus + 0.5))
end

-- Nieuwe hp na een tik, en of het wezen verslagen is.
function Combat.hit(hp: number, damage: number): (number, boolean)
	local left = math.max(0, hp - damage)
	return left, left == 0
end

function Combat.cooldownOk(last: number?, now: number, cooldown: number): boolean
	return last == nil or now - last >= cooldown
end

-- Volgende zwaard in het upgradepad, of nil als je het beste hebt.
function Combat.nextSword(swords: { { id: string } }, current: string): number?
	for i, s in swords do
		if s.id == current then
			return if i < #swords then i + 1 else nil
		end
	end
	return 1
end

return Combat
