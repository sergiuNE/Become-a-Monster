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
	holder.Position = UDim2.new(0.5, 0, 0.38, toastY * 46 * fit)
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

-- Poef: witte wolkjes, gekleurde confetti en sterren, plus een snel groeiende ring.
local function poof(pos: Vector3, color: Color3, big: boolean)
	local a = anchorAt(pos)
	local att = Instance.new("Attachment")
	att.Parent = a
	local n = if big then 2 else 1
	emitter(att, "rbxasset://textures/particles/smoke_main.dds", { Color3.new(1, 1, 1) }, {
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2 * n), NumberSequenceKeypoint.new(1, 4.5 * n) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(6 * n, 12 * n),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 6,
	}):Emit(14 * n)
	emitter(att, "rbxasset://textures/particles/sparkles_main.dds", {
		color,
		Color3.fromRGB(255, 205, 40),
		Color3.fromRGB(56, 214, 255),
		Color3.fromRGB(255, 95, 168),
	}, {
		Size = NumberSequence.new(0.6 * n),
		Lifetime = NumberRange.new(0.8, 1.3),
		Speed = NumberRange.new(14, 26),
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -40, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-300, 300),
	}):Emit(30 * n)

	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Ball
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Transparency = 0.2
	ring.Size = Vector3.one
	ring.Position = pos
	ring.Parent = workspace
	TweenService
		:Create(ring, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = Vector3.one * 8 * n, Transparency = 1 })
		:Play()
	task.delay(1.6, function()
		a:Destroy()
		ring:Destroy()
	end)
end

-- Raak! Vonken en sterretjes op het raakpunt, plus een kort flitsbolletje.
local function sparks(pos: Vector3, color: Color3)
	local a = anchorAt(pos)
	local att = Instance.new("Attachment")
	att.Parent = a
	emitter(att, "rbxasset://textures/particles/sparkles_main.dds", {
		Color3.new(1, 1, 1),
		Color3.fromRGB(255, 225, 90),
		color,
	}, {
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.25, 0.45),
		Speed = NumberRange.new(18, 30),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 5,
		LightEmission = 1,
	}):Emit(16)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.Neon
	ball.Color = Color3.fromRGB(255, 250, 220)
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CastShadow = false
	ball.Size = Vector3.one * 1.2
	ball.Position = pos
	ball.Parent = workspace
	TweenService:Create(ball, TweenInfo.new(0.12), { Size = Vector3.one * 3.2, Transparency = 1 }):Play()
	task.delay(0.6, function()
		a:Destroy()
		ball:Destroy()
	end)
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
			pcall(popNumber, root.Position + Vector3.new(0, root.Size.X, 0), "-" .. damage, Color3.new(1, 1, 1))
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
			pcall(sparks, hit + Vector3.new(0, 1, 0), if def then def.color else Color3.new(1, 1, 1))
		end
		if attacker == player then
			shake(0.25, 0.12)
			fovPunch()
			local now = os.clock()
			combo = if now - lastHitAt <= Config.Combat.comboWindow then combo + 1 else 1
			lastHitAt = now
			if combo >= 2 then
				comboPop(combo)
			end
		end
	end)

	Net.get("CreatureDefeated").OnClientEvent
		:Connect(function(pos: Vector3, kind: string, color: Color3, attacker: Player)
			local big = kind == "CandyGolem"
			pcall(poof, pos, color, big)
			if attacker == player then
				shake(if big then 0.6 else 0.3, if big then 0.35 else 0.18)
			end
		end)

	Net.get("PowerBoost").OnClientEvent:Connect(function(power: string, seconds: number)
		screenFlash(Color3.fromRGB(255, 220, 60))
		toast(string.upper(power) .. " POWER!  " .. seconds .. "s", Color3.fromRGB(255, 220, 60))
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
			toast("Need " .. tostring(price) .. " candy for " .. name, Color3.fromRGB(255, 150, 20))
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
