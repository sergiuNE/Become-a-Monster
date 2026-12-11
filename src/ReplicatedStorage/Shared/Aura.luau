--!strict
-- "Reel-look" voor wat zeldzaam of gevaarlijk is: gouden fonkels en een zachte gloed rond het model.
--   boss      : goud + gloed in de kleur van de baas + vonkjes die opstijgen
--   Legendary : gouden fonkels + warme gloed
--   Mythic    : regenboogfonkels + gloed
--   Epic      : een paar paarse fonkels (geen licht, spaart performance)
-- Kleine wezens en Commons krijgen niets: die blijven gewoon schattig.
-- Alleen cosmetica: faalt nooit hard (pcall bij de aanroeper is niet nodig, alles is Instance.new).

local Aura = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local GOLD = Color3.fromRGB(255, 205, 60)

local function emitter(part: BasePart, name: string, color: ColorSequence, rate: number, size: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = SPARKLE
	e.Color = color
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = rate
	e.Lifetime = NumberRange.new(0.9, 1.6)
	e.Speed = NumberRange.new(0.5, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.Parent = part
	return e
end

-- Haalt een eerdere aura weg (bij wisselen van monster).
function Aura.clear(part: BasePart)
	for _, c in part:GetChildren() do
		if string.sub(c.Name, 1, 4) == "Aura" then
			c:Destroy()
		end
	end
end

-- part: het deel waarrond de fonkels verschijnen (best zo groot als het model, bv. de Hitbox).
-- style: "boss" | "Mythic" | "Legendary" | "Epic". tint: kleur van de baas. size: grootte van het wezen.
function Aura.apply(part: BasePart, style: string, tint: Color3?, size: number?)
	Aura.clear(part)
	local s = math.clamp(size or 6, 3, 30)
	if style == "boss" then
		emitter(part, "AuraSparkle", ColorSequence.new(GOLD), 16, math.clamp(s * 0.16, 1, 3.5))
		local embers =
			emitter(part, "AuraEmbers", ColorSequence.new(tint or GOLD, GOLD), 8, math.clamp(s * 0.1, 0.7, 2.2))
		embers.Acceleration = Vector3.new(0, 3, 0)
		embers.SpreadAngle = Vector2.new(25, 25)
		embers.EmissionDirection = Enum.NormalId.Top
		local light = Instance.new("PointLight")
		light.Name = "AuraGlow"
		light.Color = tint or GOLD
		light.Brightness = 1.4
		light.Range = math.clamp(s * 1.3, 10, 40)
		light.Shadows = false
		light.Parent = part
	elseif style == "Mythic" then
		emitter(
			part,
			"AuraSparkle",
			ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 200)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 220, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 230, 90)),
			}),
			14,
			1.1
		)
		local light = Instance.new("PointLight")
		light.Name = "AuraGlow"
		light.Color = Color3.fromRGB(220, 160, 255)
		light.Brightness = 1
		light.Range = 10
		light.Shadows = false
		light.Parent = part
	elseif style == "Legendary" then
		emitter(part, "AuraSparkle", ColorSequence.new(GOLD), 12, 1)
		local light = Instance.new("PointLight")
		light.Name = "AuraGlow"
		light.Color = GOLD
		light.Brightness = 0.8
		light.Range = 9
		light.Shadows = false
		light.Parent = part
	elseif style == "Epic" then
		emitter(part, "AuraSparkle", ColorSequence.new(Color3.fromRGB(200, 120, 255)), 6, 0.8)
	end
end

return Aura
