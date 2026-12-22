--!strict
-- Wezens en huisdieren bewegen natuurlijk (alleen Motor6D.Transform van "VisualMotor", lokaal):
--  * draaien: het lijf volgt de looprichting met een veer, i.p.v. in één frame om te klikken
--  * lopen <-> stilstaan: zachte overgang (gewicht w), stapritme volgt de snelheid
--  * leunen: voorover bij optrekken, opzij in bochten
--  * rust: ademen, af en toe rondkijken en een klein sprongetje
--  * duizelig: wiebelen; vleermuis: zweven en fladderen
-- Ver weg = niet animeren (mobiel).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LimbRig = require(ReplicatedStorage.Shared.LimbRig)
local Net = require(ReplicatedStorage.Shared.Net)

local CreatureAnimController = {}

local MAX_DIST = 160

type Entry = {
	motor: Motor6D,
	root: BasePart,
	scale: number,
	flyer: boolean,
	seed: number,
	phase: number,
	w: number, -- 0 = staat stil, 1 = loopt
	yawOff: number, -- visuele draai t.o.v. de romp (veer)
	yawVel: number,
	lastYaw: number,
	lastSpeed: number,
	lean: number,
	roll: number,
	nextIdle: number, -- wanneer de volgende rust-actie start
	idleKind: string?,
	idleT: number,
	glance: number,
	gait: Gait,
	landT: number, -- moment van de laatste landing (natrillen)
	knock: Vector3, -- terugdeinzen na een tik (lokaal, verdwijnt vanzelf)
	knockAt: number,
	limbs: { LimbRig.Limb }?, -- v3: losse armen/benen/staart/vleugels
	limbScan: number,
}

local entries: { [Model]: Entry } = {}

-- Loopje per soort: tempo, hoogte van de hup, zijwaarts kantelen (op de voeten), knikken voor-achter.
type Gait = { rate: number, hop: number, waddle: number, pitch: number, jiggle: boolean? }
local GAITS: { [string]: Gait } = {
	Jelly = { rate = 2.3, hop = 0.34, waddle = 0, pitch = 0.16, jiggle = true }, -- springt, trilt na bij de landing
	LavaJelly = { rate = 2.1, hop = 0.32, waddle = 0, pitch = 0.16, jiggle = true }, -- zelfde hupje als Jelly
	PumpkinPup = { rate = 4.6, hop = 0.1, waddle = 0.07, pitch = 0.12 }, -- vlug draafje
	CandyGolem = { rate = 1.7, hop = 0.035, waddle = 0.17, pitch = 0.05 }, -- zware stampers
	default = { rate = 3, hop = 0.13, waddle = 0.14, pitch = 0.04 },
}

-- Monsters zonder gewone poten hebben hun eigen manier van bewegen:
--   hop = springen als een slijm, float = zweven, swim = zwemmen in de lucht, slither = kronkelen, glide = glijden
local STYLES: { [string]: string } = {
	Slimey = "hop",
	Jelly = "hop",
	LavaJelly = "hop",
	KingSlime = "hop",
	Mimic = "hop",
	Ghosty = "float",
	EyeOrb = "float",
	ChainWisp = "float",
	CrystalOrbit = "float",
	EmberSpirit = "float",
	CandyShark = "swim",
	DuneSerpent = "slither",
	LavaSerpent = "slither",
	SandWorm = "slither",
	CandySnail = "glide",
}

local function yawOf(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

local function track(m: Instance)
	if not m:IsA("Model") then
		return
	end
	task.spawn(function()
		local root = m:WaitForChild("HumanoidRootPart", 5) :: BasePart?
		local motor = root and root:WaitForChild("VisualMotor", 5) :: Motor6D?
		if not root or not motor or not m.Parent then
			return
		end
		entries[m] = {
			motor = motor,
			root = root,
			scale = (m:GetAttribute("AnimScale") :: number?) or 3,
			flyer = string.find(m.Name, "BatBuddy") ~= nil,
			seed = math.random() * 10,
			phase = math.random() * 6,
			w = 0,
			yawOff = 0,
			yawVel = 0,
			lastYaw = yawOf(root.CFrame),
			lastSpeed = 0,
			lean = 0,
			roll = 0,
			nextIdle = os.clock() + 1 + math.random() * 4,
			idleKind = nil,
			idleT = 0,
			glance = 0,
			gait = GAITS[m.Name] or GAITS.default,
			landT = -10,
			knock = Vector3.zero,
			knockAt = -10,
			limbs = nil,
			limbScan = 0,
		}
		m.AncestryChanged:Connect(function()
			if not m:IsDescendantOf(workspace) then
				entries[m] = nil
			end
		end)
	end)
end

local function watch(folderName: string)
	task.spawn(function()
		local f = workspace:WaitForChild(folderName, 30)
		if not f then
			return
		end
		for _, m in f:GetChildren() do
			track(m)
		end
		f.ChildAdded:Connect(track)
	end)
end

local function approach(a: number, b: number, rate: number, dt: number): number
	return a + (b - a) * (1 - math.exp(-rate * dt))
end

-- Spelers in een monster: het morph-model beweegt met dezelfde regels als de dieren.
local function newEntry(root: BasePart, motor: Motor6D, scale: number): Entry
	return {
		motor = motor,
		root = root,
		scale = scale,
		flyer = false,
		seed = math.random() * 10,
		phase = 0,
		w = 0,
		yawOff = 0,
		yawVel = 0,
		lastYaw = yawOf(root.CFrame),
		lastSpeed = 0,
		lean = 0,
		roll = 0,
		nextIdle = os.clock() + 3,
		idleKind = nil,
		idleT = 0,
		glance = 0,
		gait = GAITS.default,
		landT = -10,
		knock = Vector3.zero,
		knockAt = -10,
		limbs = nil,
		limbScan = 0,
	}
end

-- Tik op een wezen: het deinst terug, weg van de aanvaller (zuiver visueel, de server merkt niets).
function CreatureAnimController.knock(model: Model, from: Vector3)
	local e = entries[model]
	if not e then
		return
	end
	local d = e.root.Position - from
	d = Vector3.new(d.X, 0, d.Z)
	e.knock = if d.Magnitude > 0.01 then d.Unit else Vector3.zero
	e.knockAt = os.clock()
end

local function watchCharacter(player: Player, char: Model)
	local function scan()
		local morph = char:FindFirstChild("MonsterMorph")
		local motor = morph and morph:FindFirstChild("MorphMotor", true) :: Motor6D?
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if motor and root then
			local h = (player:GetAttribute("MonsterHeight") :: number?) or 4
			-- grote monsters huppen relatief minder hoog
			-- spelers: duidelijk zichtbaar stappen, relatief aan de grootte van het monster
			local e: any = newEntry(root, motor, h * 0.45)
			e.isPlayer = true
			e.amp = 1.9
			entries[char] = e
		else
			entries[char] = nil
		end
	end
	char.DescendantAdded:Connect(function(d)
		if d.Name == "MorphMotor" then
			task.defer(scan)
		end
	end)
	-- verwijderen en toevoegen van de morph kan in willekeurige volgorde binnenkomen: altijd opnieuw kijken
	char.ChildRemoved:Connect(function(c)
		if c.Name == "MonsterMorph" then
			task.defer(scan)
		end
	end)
	char.ChildAdded:Connect(function(c)
		if c.Name == "MonsterMorph" then
			task.delay(0.2, scan)
		end
	end)
	scan()
end

function CreatureAnimController.init()
	Net.get("Swing").OnClientEvent:Connect(function(p: Player)
		local e = p and p.Character and entries[p.Character]
		if e then
			(e :: any).swingAt = os.clock()
		end
	end)
	watch("Creatures")
	watch("Pets")
	local Players = game:GetService("Players")
	local function hookPlayer(p: Player)
		p.CharacterAdded:Connect(function(c)
			watchCharacter(p, c)
		end)
		if p.Character then
			watchCharacter(p, p.Character)
		end
	end
	Players.PlayerAdded:Connect(hookPlayer)
	for _, p in Players:GetPlayers() do
		hookPlayer(p)
	end
	-- Let op: Motor6D.Transform moet in Stepped (vóór de physics-stap). In RenderStepped wordt het bij een karakter met
	-- Animator genegeerd: dan bewoog er niets, het monster gleed als één blok.
	RunService.Stepped:Connect(function(_, dt)
		dt = math.min(dt, 0.05)
		local cam = workspace.CurrentCamera.CFrame.Position
		local now = os.clock()
		for m, e in entries do
			local root = e.root
			-- grote wezens (bazen) zie je van ver: die blijven langer bewegen
			if (root.Position - cam).Magnitude > MAX_DIST + e.scale * 5 then
				continue
			end
			local s = e.scale
			local v = root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude

			-- 1) draaien met een veer: als de romp omklikt, blijft het lijf eerst achter en draait dan bij
			local yaw = yawOf(root.CFrame)
			local turned = wrap(yaw - e.lastYaw)
			e.lastYaw = yaw
			e.yawOff -= turned
			local k, damp = 60, 11
			e.yawVel += (-k * e.yawOff - damp * e.yawVel) * dt
			e.yawOff = math.clamp(e.yawOff + e.yawVel * dt, -1.2, 1.2)

			-- 2) zachte overgang lopen/stilstaan
			e.w = approach(e.w, if speed > 0.6 then 1 else 0, 7, dt)
			-- 3) leunen: voorover bij optrekken, opzij in bochten
			-- snelheid eerst gladstrijken: elke hik telde als optrekken, waardoor monsters wild kantelden
			local smooth = approach(e.lastSpeed, speed, 6, dt)
			local accel = (smooth - e.lastSpeed) / math.max(dt, 1e-3)
			e.lastSpeed = smooth
			e.lean = approach(e.lean, math.clamp(-accel * 0.004, -0.1, 0.08) - 0.06 * e.w, 6, dt)
			e.roll = approach(e.roll, math.clamp(e.yawVel * 0.06, -0.22, 0.22), 8, dt)

			-- ledematen opnieuw zoeken (ze kunnen later binnenkomen of wisselen bij een ander monster)
			if now - e.limbScan > (if e.limbs and #e.limbs > 0 then 2 else 0.5) then
				e.limbScan = now
				e.limbs = LimbRig.collect(m)
				-- vleugels en geen poten = vliegen (uil, vleermuis, havik, feniks)
				local monster = if (e :: any).isPlayer
					then game:GetService("Players"):GetPlayerFromCharacter(m)
					else nil
				local kindName = if monster then (monster:GetAttribute("Monster") :: string?) or "" else m.Name
				local style = STYLES[kindName]
				if e.limbs and not style then
					local wings, legs = false, false
					for _, l in e.limbs do
						wings = wings or l.kind == "Wing"
						legs = legs or l.kind == "Leg" or l.kind == "Legs"
					end
					if wings and not legs then
						-- in het wild hoog fladderen, als speler vlak boven de grond
						if monster then
							style = "float"
						else
							e.flyer = true
						end
					end
				end
				(e :: any).style = style
				if monster then
					e.gait = if style == "hop" then GAITS.Jelly else GAITS.default;
					(e :: any).amp = if style == "hop" then 1.2 else 1.9
				end
			end

			if m:GetAttribute("Dizzy") then
				e.motor.Transform = CFrame.Angles(math.sin(now * 6) * 0.25, 0, math.cos(now * 6) * 0.25)
				continue
			end

			-- stapritme (per soort)
			local g = e.gait
			local before = math.sin(e.phase)
			-- rustig, natuurlijk stapritme: grote monsters stappen trager, snel rennen wordt geen trillen (max 12)
			local stride = math.clamp(math.sqrt(s / 3), 0.85, 1.7)
			local rate = math.min(g.rate + speed * 0.3, 12) / stride
			-- met poten: de stap past bij de snelheid (staplengte = pootlengte), zodat de voeten niet over de grond glijden
			local legs = if e.limbs then LimbRig.legLength(e.limbs) else 0
			local reach = 0.45 + 0.4 * math.clamp(speed / 30, 0, 1)
			if legs > 0 then
				rate = math.clamp(math.pi * speed / (2 * legs * math.sin(reach)), 3.5, 13)
			end
			e.phase += dt * rate * math.max(e.w, 0.15)
			-- in de lucht (springen, vliegen): poten ingetrokken, armen omhoog; bij de landing even door de knieën
			local airborne = false
			if (e :: any).isPlayer then
				local ph = (m :: Model):FindFirstChildOfClass("Humanoid")
				airborne = ph ~= nil and ph.FloorMaterial == Enum.Material.Air
			end
			local wasAir = (e :: any).air or 0
			local air = approach(wasAir, if airborne then 1 else 0, if airborne then 10 else 16, dt);
			(e :: any).air = air
			if (e :: any).wasAirborne and not airborne then
				(e :: any).touchAt = now
			end
			(e :: any).wasAirborne = airborne
			local td = now - ((e :: any).touchAt or -10)
			local dip = if td < 0.35 then -math.sin(td / 0.35 * math.pi) * s * 0.16 else 0
			local amp = (e :: any).amp or 1
			local hop = (if legs > 0 then math.abs(math.cos(e.phase)) else math.abs(math.sin(e.phase)))
				* s
				* g.hop
				* e.w
				* amp -- spelers (amp 1.9) hupsen duidelijk
			local waddle = math.sin(e.phase) * g.waddle * e.w * amp
			-- knikken: voorover in de sprong, terug bij de landing
			local pitch = -math.cos(e.phase * 2) * g.pitch * e.w * (if legs > 0 then 0.6 else amp)
			if g.jiggle and before * math.sin(e.phase) < 0 and e.w > 0.3 then
				e.landT = now -- door de grond: landing
			end
			local sinceLand = now - e.landT
			local jiggle = if g.jiggle then math.sin(sinceLand * 34) * math.exp(-sinceLand * 7) * 0.12 else 0

			-- 4) rust: ademen, rondkijken, sprongetje
			local idleY, idleYaw = 0, 0
			if e.w < 0.2 then
				idleY = math.sin(now * 2.1 + e.seed) * s * 0.02
				if not e.idleKind and now > e.nextIdle then
					e.idleKind = if math.random() < 0.65 then "glance" else "hop"
					e.idleT = 0
					e.glance = (math.random() < 0.5 and -1 or 1) * (0.5 + math.random() * 0.5)
				end
				if e.idleKind then
					e.idleT += dt
					if e.idleKind == "glance" then
						-- naar opzij kijken, even blijven, terug
						local t = e.idleT / 1.6
						idleYaw = e.glance * math.sin(math.min(t, 1) * math.pi)
						if t >= 1 then
							e.idleKind = nil
						end
					else
						local t = e.idleT / 0.45
						idleY += math.sin(math.min(t, 1) * math.pi) * s * 0.3
						if t >= 1 then
							e.idleKind = nil
						end
					end
					if not e.idleKind then
						e.nextIdle = now + 2 + math.random() * 5
					end
				end
			else
				e.idleKind = nil
			end

			-- spelers in de lucht (springen): niet huppen, iets voorover
			if (e :: any).isPlayer then
				local hum = (m :: Model):FindFirstChildOfClass("Humanoid")
				if hum and hum.FloorMaterial == Enum.Material.Air then
					hop = 0
					idleY = 0
				end
			end
			local y = hop + idleY + dip
			pitch -= air * 0.12 * (if root.AssemblyLinearVelocity.Y > 0 then -1 else 1) -- neus omhoog bij stijgen, omlaag bij vallen
			local roll = e.roll
			if e.flyer then
				-- fladderen: dobberen op het ritme van de vleugels, in bochten overhellen, voorover bij vliegen
				y = s * 1.1 + math.sin(now * 5 + e.seed) * s * 0.18
				waddle = math.sin(now * 11 + e.seed) * 0.06
				roll = math.clamp(e.yawVel * 0.18, -0.5, 0.5)
				pitch = -0.25 * e.w
			end
			-- terugdeinzen na een tik: snel weg, veerkrachtig terug
			local kt = now - e.knockAt
			local push = if kt < 0.6 then math.sin(math.min(kt / 0.12, 1) * math.pi * 0.5) * math.exp(-kt * 6) else 0
			local knockOff = Vector3.zero
			if push > 0.001 then
				knockOff = root.CFrame:VectorToObjectSpace(e.knock) * s * 0.35 * push
				pitch += push * 0.35
			end
			-- slag met het zwaard (Swing van de server): arm omhoog en naar voren, snel terug
			local st = now - ((e :: any).swingAt or -10)
			local swing = if st < 0.35 then math.sin(math.min(st / 0.35, 1) * math.pi) else 0
			if swing > 0 then
				-- het hele monster hakt mee (ook zonder losse armen): voorover en een uitval naar voren
				pitch -= swing * 0.45
				knockOff += Vector3.new(0, 0, -s * 0.22 * swing)
			end
			if e.limbs and #e.limbs > 0 then
				-- bij een tik: armen zwaaien even naar voren (schrikreactie)
				LimbRig.pose(e.limbs, e.phase, e.w, now, math.max(push, swing), reach, air)
				-- benen doen het stappen: het lijf hupt en waggelt minder
				y *= 0.4
				waddle *= if legs > 0 then 0.3 else 0.5
			end
			local style = (e :: any).style
			local wave = 0
			if style == "float" or style == "swim" then
				-- zweven: rustig dobberen, voorover bij vaart, overhellen in de bocht
				y = s * 0.24 + math.sin(now * 2.4 + e.seed) * s * 0.08 + dip
				waddle = math.sin(now * 1.7 + e.seed) * 0.06
				pitch = pitch * 0.2 - (if style == "swim" then 0.02 else 0.12) * e.w
				roll = math.clamp(e.yawVel * 0.14, -0.4, 0.4)
				if style == "swim" then
					wave = math.sin(now * (3 + 4 * e.w)) * (0.08 + 0.16 * e.w)
				end
			elseif style == "slither" then
				-- kronkelen: kop zwaait, lijf schuift er tegenin, nooit los van de grond
				y = dip
				waddle = math.sin(e.phase + 0.8) * 0.06 * e.w
				pitch = pitch * 0.2 + math.sin(now * 1.6 + e.seed) * 0.03
				wave = math.sin(e.phase) * 0.24 * e.w
				knockOff += Vector3.new(math.cos(e.phase) * s * 0.1 * e.w, 0, 0)
			elseif style == "glide" then
				y = dip
				waddle = math.sin(e.phase * 0.5) * 0.03 * e.w
				pitch = math.sin(e.phase) * 0.045 * e.w
			end
			local rot = CFrame.Angles(0, e.yawOff + idleYaw + wave, 0)
				* CFrame.Angles(e.lean + pitch, 0, waddle + roll + jiggle)
			if (e :: any).isPlayer or e.flyer then
				e.motor.Transform = CFrame.new(knockOff + Vector3.new(0, y, 0)) * rot
			else
				-- draaien rond de voeten (niet rond het midden), zodat de voeten niet glijden
				local feet = CFrame.new(0, -s * 0.5, 0)
				e.motor.Transform = CFrame.new(knockOff + Vector3.new(0, y, 0)) * feet * rot * feet:Inverse()
			end
		end
	end)
end

return CreatureAnimController
