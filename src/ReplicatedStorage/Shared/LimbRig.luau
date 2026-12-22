--!strict
-- Losse ledematen van een v3-monster (Body, ArmL, ArmR, LegL, LegR, LegFL/FR/BL/BR, Tail, WingL/R, Jaw),
-- plus Legs/Feet (alle poten in een stuk: schuifelen), Head (knikken en rondkijken) en genummerde poten (LegFR2).
-- rig(): koppelt elk lid met een Motor6D "Limb" aan het lijf, met het scharnier op de juiste plek
--        (benen en armen bovenaan, staart en vleugels aan de kant van het lijf).
-- pose(): zet elke frame de Transform: benen en armen zwaaien tegengesteld, staart zwiept, vleugels slaan.
-- Server roept rig() aan, de client animeert (Transform is lokaal en kost de server niets).

local LimbRig = {}

-- step: +1 of -1, welke poten samen naar voren gaan
export type Limb = { motor: Motor6D, kind: string, side: number, back: boolean, len: number, step: number, z: number }

-- "JungleKing_ArmL" -> "ArmL"
local function partName(n: string): string
	return string.match(n, "([%a%d]+)$") or n
end

function LimbRig.kindOf(n: string): (string?, number, boolean)
	local p = partName(n)
	if p == "Legs" or p == "Feet" then
		return "Legs", 0, false
	end
	if p == "Head" then
		return "Head", 0, false
	end
	local kind = string.match(p, "^(%a-)[FB]?[LR]%d*$") or string.match(p, "^(Tail)%d*$") or string.match(p, "^(Jaw)$")
	if kind ~= "Arm" and kind ~= "Leg" and kind ~= "Wing" and kind ~= "Tail" and kind ~= "Jaw" then
		return nil, 0, false
	end
	local side = if string.find(p, "L%d*$") then -1 elseif string.find(p, "R%d*$") then 1 else 0
	local back = string.find(p, "B[LR]%d*$") ~= nil
	return kind, side, back
end

function LimbRig.isBody(n: string): boolean
	return partName(n) == "Body"
end

-- Scharnierpunt in wereldruimte.
local function jointOf(part: BasePart, kind: string, body: BasePart): Vector3
	local cf, sz = part.CFrame, part.Size
	if kind == "Leg" or kind == "Legs" then
		return (cf * CFrame.new(0, sz.Y * 0.42, 0)).Position
	end
	if kind == "Head" then
		-- nek: onderkant van het hoofd, aan de kant van het lijf
		return (cf * CFrame.new(0, -sz.Y * 0.4, 0)).Position
	end
	if kind == "Arm" then
		-- schouder: het punt van de arm dat het dichtst bij het lijf ligt (armen staan vaak schuin of opzij),
		-- iets naar binnen zodat de arm niet om zijn eigen midden draait
		local rel = cf:PointToObjectSpace(body.Position + Vector3.new(0, body.Size.Y * 0.25, 0))
		local h = sz / 2
		local p = Vector3.new(math.clamp(rel.X, -h.X, h.X), math.clamp(rel.Y, -h.Y, h.Y), math.clamp(rel.Z, -h.Z, h.Z))
		return cf:PointToWorldSpace(p * 0.85)
	end
	if kind == "Jaw" then
		return (cf * CFrame.new(0, sz.Y * 0.3, sz.Z * 0.4)).Position
	end
	-- staart/vleugel: het punt van de doos dat het dichtst bij het midden van het lijf ligt
	local rel = cf:PointToObjectSpace(body.Position)
	local h = sz / 2
	local p = Vector3.new(math.clamp(rel.X, -h.X, h.X), math.clamp(rel.Y, -h.Y, h.Y), math.clamp(rel.Z, -h.Z, h.Z))
	return cf:PointToWorldSpace(p)
end

-- Koppelt alle ledematen in `container` aan `body`. Bestaande lassen op de ledematen worden vervangen.
-- facing: kijkrichting van het monster (de mesh zelf kan gedraaid zijn), anders die van het lijf.
function LimbRig.rig(container: Instance, body: BasePart, facing: CFrame?): number
	local n = 0
	local rot = (facing or body.CFrame).Rotation
	for _, d in container:GetDescendants() do
		if d:IsA("BasePart") and d ~= body then
			local kind = LimbRig.kindOf(d.Name)
			if kind then
				for _, w in d:GetChildren() do
					if w:IsA("WeldConstraint") or w:IsA("Weld") then
						w:Destroy()
					end
				end
				local j = CFrame.new(jointOf(d, kind, body)) * rot
				local m = Instance.new("Motor6D")
				m.Name = "Limb"
				m.Part0 = body
				m.Part1 = d
				m.C0 = body.CFrame:ToObjectSpace(j)
				m.C1 = d.CFrame:ToObjectSpace(j)
				m.Parent = d
				n += 1
			end
		end
	end
	-- ogen horen bij het hoofd: als het hoofd knikt, gaan ze mee
	local head: BasePart? = nil
	for _, d in container:GetDescendants() do
		if d:IsA("BasePart") and partName(d.Name) == "Head" then
			head = d
		end
	end
	if head then
		for _, d in container:GetDescendants() do
			if d:IsA("BasePart") and string.find(partName(d.Name), "^Eye") then
				for _, w in d:GetChildren() do
					if w:IsA("WeldConstraint") or w:IsA("Weld") then
						w:Destroy()
					end
				end
				-- ook lassen vanaf het lijf naar het oog weghalen
				for _, w in body:GetChildren() do
					if w:IsA("WeldConstraint") and (w.Part1 == d or w.Part0 == d) then
						w:Destroy()
					end
				end
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = head
				wc.Part1 = d
				wc.Parent = d
			end
		end
	end
	return n
end

function LimbRig.collect(container: Instance): { Limb }
	local out: { Limb } = {}
	for _, d in container:GetDescendants() do
		if d:IsA("Motor6D") and d.Name == "Limb" and d.Part1 then
			local kind, side = LimbRig.kindOf((d.Part1 :: BasePart).Name)
			if kind then
				-- links/rechts en voor/achter uit de echte plek halen: de namen in de modellen kloppen niet altijd
				local at = d.C0.Rotation:Inverse() * d.C0.Position
				if side ~= 0 and math.abs(at.X) > 0.05 then
					side = if at.X > 0 then 1 else -1
				end
				table.insert(out, {
					motor = d,
					kind = kind,
					side = side,
					back = at.Z > 0,
					len = (d.Part1 :: BasePart).Size.Y,
					step = side,
					z = at.Z,
				})
			end
		end
	end
	-- poten om en om: per kant van voor naar achter wisselen (4 poten = diagonaal draven, 8 = spinnenloop)
	table.sort(out, function(a, b)
		return a.z < b.z
	end)
	local seen = { [-1] = 0, [0] = 0, [1] = 0 }
	for _, l in out do
		if l.kind == "Leg" then
			l.step = l.side * (if seen[l.side] % 2 == 0 then 1 else -1)
			seen[l.side] += 1
		end
	end
	return out
end

-- Lengte van de poten (0 = geen losse poten): zo kiest de client een stap die past bij de snelheid.
function LimbRig.legLength(limbs: { Limb }): number
	local n = 0
	for _, l in limbs do
		if l.kind == "Leg" then
			n = math.max(n, l.len)
		end
	end
	return n
end

-- phase: stapritme, w: 0 stil .. 1 lopen, now: tijd, attack: 0..1 slag (armen naar voren),
-- swing: hoe ver de poten zwaaien (radialen), air: 0..1 in de lucht (poten ingetrokken, armen omhoog)
function LimbRig.pose(
	limbs: { Limb },
	phase: number,
	w: number,
	now: number,
	attack: number?,
	swing: number?,
	air: number?
)
	local atk = attack or 0
	local reach = swing or 0.7
	local fly = air or 0
	local ground = 1 - fly
	for _, l in limbs do
		local t: CFrame
		if l.kind == "Leg" then
			-- naar voren zwaaien met de voet van de grond, naar achter met de voet op de grond
			local a = math.sin(phase) * reach * w * l.step * ground + fly * (if l.back then -0.7 else 0.6)
			local lift = math.max(0, math.cos(phase) * l.step) * w * ground
			t = CFrame.new(0, lift * l.len * 0.14, 0) * CFrame.Angles(a + lift * 0.12, 0, 0)
		elseif l.kind == "Arm" then
			local a = -math.sin(phase) * reach * 0.75 * w * l.side * ground - fly * 0.9
			local idle = math.sin(now * 1.8 + l.side) * 0.05 * (1 - w)
			-- slaan: arm omhoog en naar voren
			local hit = -atk * 1.4
			t = CFrame.Angles(a + idle + hit, 0, l.side * (0.04 + 0.03 * math.sin(now * 2)))
		elseif l.kind == "Tail" then
			t = CFrame.Angles(math.sin(now * 2.2) * 0.08, math.sin(now * 3 + phase) * (0.25 + 0.2 * w), 0)
		elseif l.kind == "Wing" then
			local flap = math.sin(now * (5 + 3 * w + 5 * fly)) * (0.2 + 0.25 * w + 0.4 * fly)
			t = CFrame.Angles(0, 0, flap * l.side)
		elseif l.kind == "Legs" then
			-- alle poten in een stuk: snel heen en weer schuifelen
			t = CFrame.Angles(math.sin(phase) * reach * 0.6 * w * ground + fly * 0.4, 0, 0)
		elseif l.kind == "Head" then
			-- knikken op het ritme, in rust rustig rondkijken
			t = CFrame.Angles(math.sin(phase * 2) * 0.08 * w, math.sin(now * 0.7) * 0.25 * (1 - w), 0)
		else -- Jaw
			t = CFrame.Angles(-math.max(0, math.sin(now * 1.3)) * 0.12 - atk * 0.4, 0, 0)
		end
		l.motor.Transform = t
	end
end

return LimbRig
