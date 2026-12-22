--!strict
-- Alles wat je ZIET bij tikken, verslaan, temmen en krachtbollen. Werkt ook zonder geluid:
-- elke tik = witte flits + cijfer, jouw tik = kleine schermschok, verslaan = poef + sterren + confetti.
-- Meldingen (toast) zijn tijdelijk tot deel 5 (Folk Stud UI).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Sfx = require(ReplicatedStorage.Shared.Sfx)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local CombatController = {}

local shakeUntil, shakePower = 0, 0
local gui: ScreenGui

local function shake(power: number, seconds: number)
	shakeUntil = os.clock() + seconds
	shakePower = math.max(shakePower, power)
end

-- Melding in de Folk Stud-stijl: vet lettertype, dikke donkere rand, plopt binnen en zweeft weg.
local UiBits = require(ReplicatedStorage.Shared.UiBits)
local toastY = 0
local function toast(text: string, color: Color3, seconds: number?)
	local v = camera.ViewportSize
	local fit = math.clamp(v.Y / 900, 0.6, 1)
	toastY = (toastY + 1) % 3 -- meerdere meldingen kort na elkaar: onder elkaar
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(0.5, 0, 0.53, toastY * 46 * fit) -- onder de beloningskaart
	holder.Size = UDim2.fromOffset(10, 10)
	holder.BackgroundTransparency = 1
	holder.Parent = gui
	local label = UiBits.label(holder, text, 40, UDim2.fromOffset(0, 0), 5, color)
	local sc = Instance.new("UIScale")
	sc.Scale = 0
	sc.Parent = holder
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = fit }):Play()
	task.delay(seconds or 2.2, function()
		TweenService:Create(holder, TweenInfo.new(0.35), { Position = holder.Position - UDim2.fromOffset(0, 30) })
			:Play()
		TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
		local st = label:FindFirstChildOfClass("UIStroke")
		if st then
			TweenService:Create(st, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		end
		task.wait(0.4)
		holder:Destroy()
	end)
end

local function screenFlash(color: Color3)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 0.55
	f.BorderSizePixel = 0
	f.ZIndex = 0
	f.Parent = gui
	TweenService:Create(f, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	task.delay(0.5, function()
		f:Destroy()
	end)
end

local function anchorAt(pos: Vector3): Part
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.one
	a.Position = pos
	a.Parent = workspace
	return a
end

local function popNumber(pos: Vector3, text: string, color: Color3)
	local a = anchorAt(pos)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(80, 40)
	bb.AlwaysOnTop = true
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color
	t.Text = text
	t.Parent = bb
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Parent = t
	local side = (math.random() - 0.5) * 3
	TweenService:Create(a, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Position = pos + Vector3.new(side, 3.5, 0) })
		:Play()
	TweenService:Create(t, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 })
		:Play()
	TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
		:Play()
	task.delay(0.65, function()
		a:Destroy()
	end)
end

local function flashModel(model: Model)
	local h = Instance.new("Highlight")
	h.FillColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0.1
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	TweenService:Create(h, TweenInfo.new(0.18), { FillTransparency = 1 }):Play()
	task.delay(0.2, function()
		h:Destroy()
	end)
end

local function emitter(parent: Instance, texture: string, colors: { Color3 }, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	local keys = {}
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(1, #colors - 1), c))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, colors[1]))
	end
	e.Color = ColorSequence.new(keys)
	e.Enabled = false
	e.LightEmission = 0.4
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- ---------- effecten in 8 lagen (TikTok-tip): kern, vorm, donkere tweeling, beweging, contact,
-- brokstukjes, nazweven en licht. Eén functie voor een tik (klein) en een poef (groot).
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local CANDY = {
	Color3.fromRGB(255, 95, 168),
	Color3.fromRGB(255, 205, 40),
	Color3.fromRGB(56, 214, 255),
	Color3.fromRGB(125, 255, 90),
}
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundBelow(pos: Vector3): Vector3?
	local list: { Instance } = {}
	for _, n in { "Creatures", "Pets", "CandyDrops", "PowerOrbs" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	if player.Character then
		table.insert(list, player.Character)
	end
	groundParams.FilterDescendantsInstances = list
	local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), groundParams)
	return hit and hit.Position
end

local function burst(pos: Vector3, color: Color3, size: number, dir: Vector3?)
	local a = anchorAt(pos)
	local att = Instance.new("Attachment")
	att.Parent = a
	-- 4) beweging: de "voorkant" van de bundel wijst in de slagrichting (+Y van de attachment)
	local d = dir and dir.Magnitude > 0.01 and dir.Unit or Vector3.yAxis
	local dirAtt = Instance.new("Attachment")
	dirAtt.CFrame = CFrame.fromMatrix(
		Vector3.zero,
		d:Cross(Vector3.zAxis).Magnitude > 0.01 and d:Cross(Vector3.zAxis).Unit or Vector3.xAxis,
		d
	)
	dirAtt.Parent = a
	-- 1) kern: fel wit bolletje dat in een flits groeit
	local core = Instance.new("Part")
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	core.Color = Color3.fromRGB(255, 252, 230)
	core.Anchored, core.CanCollide, core.CanQuery, core.CastShadow = true, false, false, false
	core.Size = Vector3.one * size * 0.5
	core.Position = pos
	core.Parent = workspace
	TweenService
		:Create(core, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Size = Vector3.one * size * 1.6, Transparency = 1 })
		:Play()
	-- 2) vorm: stervormige burst in de kleur van het wezen
	emitter(att, SPARK, { Color3.new(1, 1, 1), color }, {
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.55), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.25, 0.4),
		Speed = NumberRange.new(size * 9, size * 15),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 6,
		LightEmission = 1,
	}):Emit(math.floor(10 * size))
	-- 3) donkere tweeling: paarse rook net erachter geeft diepte (fel steekt af tegen donker)
	emitter(att, SMOKE, { Color3.fromRGB(70, 40, 110) }, {
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, size * 0.9),
			NumberSequenceKeypoint.new(1, size * 2.2),
		}),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.35, 0.55),
		Speed = NumberRange.new(size * 2, size * 4),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 0,
		ZOffset = -1,
	}):Emit(math.floor(4 * size))
	emitter(dirAtt, SPARK, { Color3.new(1, 1, 1) }, {
		Size = NumberSequence.new(size * 0.18),
		Squash = NumberSequence.new(2.5),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.15, 0.25),
		Speed = NumberRange.new(size * 22, size * 32),
		SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Top,
		LightEmission = 1,
	}):Emit(math.floor(8 * size))
	-- 5) contact: schokgolfring op de grond
	local g = groundBelow(pos)
	if g then
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = color:Lerp(Color3.new(1, 1, 1), 0.4)
		ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CastShadow = true, false, false, false
		ring.Size = Vector3.new(0.15, size, size)
		ring.CFrame = CFrame.new(g + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = 0.3
		ring.Parent = workspace
		TweenService:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
			Size = Vector3.new(0.15, size * 5, size * 5),
			Transparency = 1,
		}):Play()
		task.delay(0.4, function()
			ring:Destroy()
		end)
	end
	-- 6) brokstukjes: snoepkleurige stukjes vallen met zwaartekracht
	emitter(att, SPARK, CANDY, {
		Size = NumberSequence.new(size * 0.3),
		Lifetime = NumberRange.new(0.6, 1),
		Speed = NumberRange.new(size * 8, size * 14),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -60, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-400, 400),
		LightEmission = 0.3,
	}):Emit(math.floor(8 * size))
	-- 7) nazweven: trage glitters die opstijgen en uitdoven
	emitter(att, SPARK, { color, Color3.new(1, 1, 1) }, {
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.25), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.8, 1.3),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 4, 0),
		LightEmission = 1,
	}):Emit(math.floor(6 * size))
	-- 8) licht: korte flits op de omgeving
	local light = Instance.new("PointLight")
	light.Color = color:Lerp(Color3.new(1, 1, 1), 0.5)
	light.Range = size * 10
	light.Brightness = 4
	light.Parent = a
	TweenService:Create(light, TweenInfo.new(0.3), { Brightness = 0 }):Play()
	task.delay(1.6, function()
		a:Destroy()
		core:Destroy()
	end)
end

-- Verslaan: grote poef met witte wolk (vorm) bovenop de 8 lagen.
local function poof(pos: Vector3, color: Color3, big: boolean)
	local n = if big then 3 else 2.2
	burst(pos, color, n, Vector3.yAxis)
	local a = anchorAt(pos)
	local att = Instance.new("Attachment")
	att.Parent = a
	emitter(att, SMOKE, { Color3.new(1, 1, 1) }, {
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2 * n), NumberSequenceKeypoint.new(1, 4.5 * n) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(6 * n, 12 * n),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 6,
	}):Emit(math.floor(12 * n))
	task.delay(1.2, function()
		a:Destroy()
	end)
end

-- Raak! Kleine burst in de slagrichting.
local function sparks(pos: Vector3, color: Color3, dir: Vector3?)
	burst(pos, color, 1.5, dir)
end

-- Camera-stoot bij een tik: heel kort inzoomen (voelt als een "klap").
local baseFov: number? = nil
local function fovPunch()
	baseFov = baseFov or camera.FieldOfView
	local b = baseFov :: number
	camera.FieldOfView = b - 4
	TweenService:Create(camera, TweenInfo.new(0.18, Enum.EasingStyle.Back), { FieldOfView = b }):Play()
end

-- Combo: snel na elkaar tikken telt op ("x2", "x3"...), groter en warmer bij elke stap.
local combo, lastHitAt = 0, 0
local function comboPop(n: number)
	local colors = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 225, 80),
		Color3.fromRGB(255, 150, 40),
		Color3.fromRGB(255, 70, 110),
	}
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.62, 0.42)
	label.Size = UDim2.fromOffset(260, 70)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Rotation = -8
	label.TextColor3 = colors[math.min(n - 1, #colors)]
	label.Text = "x" .. n .. (if n >= 5 then " COMBO!" else "")
	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Parent = label
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3 + math.min(n, 8) * 0.05
	sc.Parent = label
	label.Parent = gui
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 0.9 + math.min(n, 8) * 0.06 }):Play()
	task.delay(0.55, function()
		TweenService:Create(label, TweenInfo.new(0.25), { TextTransparency = 1, Rotation = 4 }):Play()
		TweenService:Create(st, TweenInfo.new(0.25), { Transparency = 1 }):Play()
		task.delay(0.3, function()
			label:Destroy()
		end)
	end)
end

-- Zwaai: de greep (RightGrip) maakt een grote hakboog, met een wit spoor op het lemmet.
-- Om en om: rechte hak en schuine zwaai, zodat snel tikken niet saai oogt.
-- Lokaal op elke client, dus iedereen ziet elkaars zwaai.
local swinging: { [Tool]: boolean } = {}
local function slash(tool: Tool)
	if swinging[tool] then
		return
	end
	local char = tool.Parent
	local hand = char and char:FindFirstChild("RightHand")
	local grip = hand and hand:FindFirstChild("RightGrip") :: Weld?
	if not grip then
		return
	end
	swinging[tool] = true
	local trail = tool:FindFirstChild("SwingTrail", true) :: Trail?
	local base = grip.C0
	local n = ((tool:GetAttribute("SwingN") :: number?) or 0) + 1
	tool:SetAttribute("SwingN", n)
	local side = if n % 2 == 0 then 0.9 else 0
	local function to(cf: CFrame, secs: number, style: Enum.EasingStyle)
		local tw = TweenService:Create(grip, TweenInfo.new(secs, style, Enum.EasingDirection.Out), { C0 = cf })
		tw:Play()
		tw.Completed:Wait()
	end
	to(base * CFrame.Angles(1.5, side, 0.3), 0.08, Enum.EasingStyle.Quad) -- optillen (aanloop)
	if trail then
		trail.Enabled = true
	end
	to(base * CFrame.Angles(-1.7, -side, -0.45), 0.09, Enum.EasingStyle.Quad) -- hak
	if trail then
		trail.Enabled = false
	end
	to(base, 0.18, Enum.EasingStyle.Back) -- terug
	if grip.Parent then
		grip.C0 = base
	end
	swinging[tool] = nil
end

local function hookTool(tool: Instance)
	if not tool:IsA("Tool") or tool.Name ~= "Sword" or tool:GetAttribute("Hooked") then
		return
	end
	tool:SetAttribute("Hooked", true)
	local last = 0
	tool.Activated:Connect(function()
		local now = os.clock()
		if now - last < Config.Combat.cooldown then
			return
		end
		last = now
		Net.get("SwingRequest"):FireServer()
		task.spawn(slash, tool)
		-- de arm slaat mee: het Animate-script van Roblox speelt de slaanimatie bij een "toolanim" Slash
		-- (zonder dit bewoog bij avatar-monsters zoals de Pumpkin King alleen het zwaard, niet de arm)
		local cue = Instance.new("StringValue")
		cue.Name = "toolanim"
		cue.Value = "Slash"
		cue.Parent = tool
		task.delay(0.3, function()
			cue:Destroy()
		end)
	end)
end

local function dizzy(model: Instance)
	if not model:IsA("Model") then
		return
	end
	model:GetAttributeChangedSignal("Dizzy"):Connect(function()
		if not model:GetAttribute("Dizzy") or not model.PrimaryPart then
			return
		end
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(90, 36)
		bb.StudsOffsetWorldSpace = Vector3.new(0, model.PrimaryPart.Size.X + 1.5, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = model.PrimaryPart
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = "★ ★ ★"
		t.TextColor3 = Color3.fromRGB(255, 220, 60)
		t.Parent = bb
		local s = Instance.new("UIStroke")
		s.Thickness = 2.5
		s.Parent = t
		bb.Parent = model
		TweenService
			:Create(
				t,
				TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Rotation = 12 }
			)
			:Play()
	end)
end

function CombatController.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "CombatFx"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Zwaard koppelen, ook na respawn of een upgrade.
	local function watch(container: Instance)
		for _, c in container:GetChildren() do
			hookTool(c)
		end
		container.ChildAdded:Connect(hookTool)
	end
	watch(player:WaitForChild("Backpack"))
	player.CharacterAdded:Connect(function(char)
		watch(char)
		watch(player:WaitForChild("Backpack"))
	end)
	if player.Character then
		watch(player.Character)
	end

	Net.get("Swing").OnClientEvent:Connect(function(who: Player)
		if who == player or not who.Character then
			return
		end
		local tool = who.Character:FindFirstChild("Sword")
		if tool and tool:IsA("Tool") then
			task.spawn(slash, tool)
		end
	end)

	Net.get("CreatureHit").OnClientEvent:Connect(function(model: Model, damage: number, _frac: number, attacker: Player)
		if not model or not model.Parent then
			return
		end
		pcall(flashModel, model)
		local root = model.PrimaryPart
		local atkRoot = attacker
			and attacker.Character
			and attacker.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			pcall(
				popNumber,
				root.Position + Vector3.new(0, root.Size.X, 0),
				"-" .. Format.short(damage),
				Color3.new(1, 1, 1)
			)
			-- vonken op de kant waar het zwaard raakt, en het wezen deinst terug
			local hit = root.Position
			if atkRoot then
				hit = root.Position + (atkRoot.Position - root.Position).Unit * root.Size.X * 0.5
				pcall(function()
					require(script.Parent.CreatureAnimController).knock(model, atkRoot.Position)
				end)
			end
			local kind = model:GetAttribute("Kind") :: string?
			local def = kind and Config.Creatures[kind]
			pcall(
				sparks,
				hit + Vector3.new(0, 1, 0),
				if def then def.color else Color3.new(1, 1, 1),
				if atkRoot then root.Position - atkRoot.Position else nil
			)
		end
		if attacker == player then
			shake(0.25, 0.12)
			fovPunch()
			local now = os.clock()
			combo = if now - lastHitAt <= Config.Combat.comboWindow then combo + 1 else 1
			lastHitAt = now
			if combo >= 2 then
				comboPop(combo)
				local cs = Sfx.play("combo")
				if cs then
					cs.PlaybackSpeed = 1 + math.min(combo - 2, 8) * 0.06 -- elke stap een beetje hoger
				end
			end
		end
	end)

	Net.get("CreatureDefeated").OnClientEvent
		:Connect(function(pos: Vector3, kind: string, color: Color3, attacker: Player)
			local cdef = Config.Creatures[kind]
			local big = kind == "CandyGolem" or (cdef ~= nil and cdef.boss == true) -- elke baas: grote poef en schok
			pcall(poof, pos, color, big)
			if attacker == player then
				shake(if big then 0.8 else 0.3, if big then 0.5 else 0.18)
				if big then
					screenFlash(Color3.fromRGB(255, 235, 150))
				end
			end
		end)

	Net.get("PowerBoost").OnClientEvent:Connect(function(power: string, seconds: number)
		screenFlash(Color3.fromRGB(255, 220, 60))
		local how = ({
			Fly = "HOLD JUMP TO FLY",
			Glide = "HOLD JUMP TO GLIDE",
			Bounce = "JUMP SUPER HIGH",
			Sprint = "RUN SUPER FAST",
		})[power]
		toast(
			"YOU STOLE " .. string.upper(if power == "Sprint" then "DASH" else power) .. "!",
			Color3.fromRGB(255, 220, 60)
		)
		toast(if how then how .. "  " .. seconds .. "s" else seconds .. "s", Color3.new(1, 1, 1))
	end)

	Net.get("Tamed").OnClientEvent:Connect(function(kind: string)
		screenFlash(Color3.fromRGB(255, 95, 168))
		toast(
			kind .. " is your pet!  +" .. math.floor(Config.Tame.petCandyBonus * 100) .. "% candy",
			Color3.fromRGB(255, 140, 200),
			3
		)
	end)

	Net.get("ShopResult").OnClientEvent:Connect(function(ok: boolean, name: string?, price: number?)
		if ok then
			screenFlash(Color3.fromRGB(91, 227, 26))
			toast((name or "Sword") .. " unlocked!", Color3.fromRGB(140, 255, 90))
		elseif name then
			toast("Need " .. Format.short(price or 0) .. " candy for " .. name, Color3.fromRGB(255, 150, 20))
		else
			toast("You have the best sword!", Color3.fromRGB(255, 220, 60))
		end
	end)

	for _, m in CollectionService:GetTagged("Creature") do
		dizzy(m)
	end
	CollectionService:GetInstanceAddedSignal("Creature"):Connect(dizzy)

	-- Krachtbollen draaien en dobberen; schermschok op de camera.
	local orbs: { [BasePart]: Vector3 } = {}
	for _, o in CollectionService:GetTagged("PowerOrb") do
		orbs[o :: BasePart] = (o :: BasePart).Position
	end
	CollectionService:GetInstanceAddedSignal("PowerOrb"):Connect(function(o)
		if o:IsA("BasePart") then
			orbs[o] = o.Position
		end
	end)
	CollectionService:GetInstanceRemovedSignal("PowerOrb"):Connect(function(o)
		orbs[o :: BasePart] = nil
	end)
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for o, p in orbs do
			o.CFrame = CFrame.new(p + Vector3.new(0, math.sin(t * 3) * 0.5, 0)) * CFrame.Angles(0, t * 2, 0)
		end
		if t < shakeUntil then
			local p = shakePower
			camera.CFrame *= CFrame.new((math.random() - 0.5) * p, (math.random() - 0.5) * p, 0)
		else
			shakePower = 0
		end
	end)
end

return CombatController
