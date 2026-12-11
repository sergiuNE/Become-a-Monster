--!strict
-- Grote momenten, naar de mockups (assets/ui/mockups/v2/potion-reveal.webp en zone-unlock-tutorial.webp):
--   Drankje: scherm wordt donker, fles schudt ("SHAKE!", "RATTLE!", belletjes), BOOM met flits en
--            vliegende blokjes, dan het nieuwe monster met banner, rarity en "NEW!".
--   Zone   : "CRYSTAL CAVES UNLOCKED!" met stralen en blokjes, GO NOW zet de pijlen op de grond
--            naar de nieuwe zone (TutorialController, attribuut GuideZone).
--   Plus een poef-effect als je transformeert.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local M = require(ReplicatedStorage:WaitForChild("FolkStudUI")) :: any
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local PAL = UiBits.PAL
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local player = Players.LocalPlayer
local BrewController = {}

local RARITY_PAL = {
	Common = PAL.mint,
	Uncommon = PAL.lime,
	Rare = PAL.sky,
	Epic = PAL.violet,
	Legendary = PAL.sun,
	Mythic = PAL.red2,
}
local ZONE_COLOR = {
	PumpkinTown = hex("FF9A1A"),
	CrystalCaves = hex("C77DFF"),
	SunnyDunes = hex("FFD23A"),
	FrostyPeaks = hex("5FD4FF"),
	LavaLand = hex("FF4A2A"),
	CandyCastle = hex("FF6FD0"),
}
local BRICK =
	{ hex("FF3B3B"), hex("FFB000"), hex("3BD13B"), hex("1E9BFF"), hex("B455FF"), hex("FF5FC8"), hex("FFE14A") }

local gui: ScreenGui
local stage: Frame
local busy = false

local function pretty(id: string): string
	return string.upper((string.gsub(id, "(%l)(%u)", "%1 %2")))
end

local function tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- tekst die met een veer binnenkomt
local function pop(parent: Instance, text: string, size: number, pos: UDim2, color: Color3?, rot: number?): TextLabel
	local l = UiBits.label(parent, text, size, pos, 30, color)
	l.Rotation = rot or 0
	local sc = UiBits.new("UIScale", { Scale = 0 }, l)
	tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	return l
end

local function rays(parent: Instance, size: number, color: Color3, z: number): ImageLabel
	local r = UiBits.new("ImageLabel", {
		Name = "Rays",
		BackgroundTransparency = 1,
		Image = M.ART.rays,
		ImageColor3 = color,
		ImageTransparency = 0.15,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(640, 330),
		Size = UDim2.fromOffset(size, size),
		ZIndex = z,
	}, parent)
	local sc = UiBits.new("UIScale", { Scale = 0 }, r)
	tween(sc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not r.Parent then
			conn:Disconnect()
			return
		end
		r.Rotation = (r.Rotation + dt * 25) % 360
	end)
	return r
end

-- speelgoedblokjes die uit het midden vliegen
local function bricks(parent: Instance, n: number, from: Vector2)
	for _ = 1, n do
		local w = math.random(16, 28)
		local b = UiBits.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(from.X, from.Y),
			Size = UDim2.fromOffset(w, math.floor(w * 0.7)),
			BackgroundColor3 = BRICK[math.random(1, #BRICK)],
			Rotation = math.random(0, 360),
			ZIndex = 25,
		}, parent)
		UiBits.corner(b, 4)
		UiBits.new("UIStroke", { Thickness = 2.5, Color = hex("1A1226") }, b)
		-- nop bovenop
		local stud = UiBits.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.05),
			Size = UDim2.fromOffset(math.floor(w * 0.45), 6),
			BackgroundColor3 = b.BackgroundColor3,
			ZIndex = 25,
		}, b)
		UiBits.corner(stud, 3)
		local a = math.random() * math.pi * 2
		local dist = math.random(260, 620)
		local to = from + Vector2.new(math.cos(a) * dist, math.sin(a) * dist * 0.75 + 120)
		local t = 0.9 + math.random() * 0.6
		tween(b, t, { Position = UDim2.fromOffset(to.X, to.Y), Rotation = b.Rotation + math.random(-400, 400) })
		task.delay(t * 0.6, function()
			tween(b, t * 0.4, { BackgroundTransparency = 1 })
			tween(stud, t * 0.4, { BackgroundTransparency = 1 })
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then
				tween(st, t * 0.4, { Transparency = 1 })
			end
		end)
		task.delay(t + 0.1, function()
			b:Destroy()
		end)
	end
end

local function overlay(alpha: number): Frame
	-- open menu's eerst dicht, zodat het grote moment alleen staat
	pcall(function()
		local ui = require(script.Parent.UiController) :: any
		if ui.toggle then
			ui.toggle("")
		end
	end)
	local dim = UiBits.new("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = hex("0A0614"),
		BackgroundTransparency = 1,
		ZIndex = 1,
	}, gui)
	tween(dim, 0.25, { BackgroundTransparency = alpha })
	return dim
end

-- alles in de stage weg, en het donker vervaagt
local function clear(dim: Frame)
	for _, c in stage:GetChildren() do
		if not c:IsA("UIScale") then
			c:Destroy()
		end
	end
	-- alle donkere lagen weg, niet alleen deze: twee schermen tegelijk (bv. zone vrij + drankje)
	-- delen de stage, en hierboven zijn de knoppen van het andere scherm al opgeruimd
	for _, d in dim.Parent and dim.Parent:GetChildren() or {} do
		if d.Name == "Dim" and d:IsA("Frame") then
			tween(d, 0.3, { BackgroundTransparency = 1 })
			task.delay(0.35, function()
				d:Destroy()
			end)
		end
	end
end

-- ---------- drankje ----------
local function notEnough()
	local l = pop(stage, "Not enough candy!", 44, UDim2.fromOffset(640, 230), hex("FF5A4A"))
	task.delay(1.3, function()
		tween(l, 0.25, { TextTransparency = 1 })
		task.delay(0.3, function()
			l:Destroy()
		end)
	end)
end

local function reveal(name: string, rarity: string, isNew: boolean)
	busy = true
	local pal = RARITY_PAL[rarity] or PAL.mint
	local dim = overlay(0.3)
	local center = Vector2.new(640, 330)

	-- 1. fles komt binnen en schudt
	local bottle = UiBits.sticker(stage, Config.Icons.potion, 230, UDim2.fromOffset(center.X, center.Y), 20)
	local bsc = UiBits.new("UIScale", { Scale = 0 }, bottle)
	tween(bsc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.35, function()
		pop(stage, "SHAKE!", 56, UDim2.fromOffset(360, 250), WHITE, -12)
	end)
	task.delay(0.65, function()
		pop(stage, "RATTLE!", 56, UDim2.fromOffset(920, 230), WHITE, 9)
	end)
	-- belletjes
	for i = 1, 12 do
		task.delay(0.2 + i * 0.07, function()
			local s = math.random(12, 26)
			local bub = UiBits.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(center.X + math.random(-60, 60), center.Y - 40),
				Size = UDim2.fromOffset(s, s),
				BackgroundColor3 = pal[1],
				BackgroundTransparency = 0.15,
				ZIndex = 19,
			}, stage)
			UiBits.corner(bub, s)
			UiBits.new("UIStroke", { Thickness = 2, Color = WHITE, Transparency = 0.3 }, bub)
			tween(bub, 0.8, {
				Position = UDim2.fromOffset(bub.Position.X.Offset + math.random(-40, 40), center.Y - 150),
				BackgroundTransparency = 1,
			})
			task.delay(0.85, function()
				bub:Destroy()
			end)
		end)
	end
	local shake = true
	task.spawn(function()
		local k = 0
		while shake and bottle.Parent do
			k += 1
			local amp = math.min(k / 6, 1)
			bottle.Rotation = math.random(-14, 14) * amp
			bottle.Position = UDim2.fromOffset(center.X + math.random(-7, 7) * amp, center.Y + math.random(-5, 5) * amp)
			bsc.Scale = 1 + k * 0.012
			task.wait(0.045)
		end
	end)

	-- 2. BOOM
	task.wait(1.15)
	shake = false
	bottle:Destroy()
	for _, c in stage:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	local flash = UiBits.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = pal[1]:Lerp(WHITE, 0.6),
		BackgroundTransparency = 0,
		ZIndex = 40,
	}, gui)
	tween(flash, 0.45, { BackgroundTransparency = 1 })
	task.delay(0.5, function()
		flash:Destroy()
	end)
	rays(stage, 900, pal[1], 5)
	bricks(stage, 34, center)
	local boom = UiBits.label(stage, "BOOM!", 130, UDim2.fromOffset(center.X, center.Y), 35)
	local bs = UiBits.new("UIScale", { Scale = 2.6 }, boom)
	tween(bs, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(0.45)
	tween(bs, 0.2, { Scale = 0 })
	task.delay(0.22, function()
		boom:Destroy()
	end)

	-- 3. nieuw monster
	local banner = UiBits.card(stage, "Banner", UDim2.fromOffset(640, 108), UDim2.fromOffset(520, 70), PAL.sun, 22)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	UiBits.label(
		banner,
		if isNew then "NEW MONSTER UNLOCKED!" else "YOU GOT ANOTHER ONE!",
		32,
		UDim2.fromOffset(260, 32),
		24
	)
	local bns = UiBits.new("UIScale", { Scale = 0 }, banner)
	tween(bns, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	local art = UiBits.sticker(
		stage,
		Config.Icons.portraits[name] or Config.Icons.book,
		270,
		UDim2.fromOffset(center.X, center.Y + 10),
		22
	)
	local asc = UiBits.new("UIScale", { Scale = 0 }, art)
	tween(asc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	task.spawn(function()
		local t0 = os.clock()
		while art.Parent do
			art.Position = UDim2.fromOffset(center.X, center.Y + 10 + math.sin((os.clock() - t0) * 2.4) * 8)
			task.wait()
		end
	end)
	pop(stage, pretty(name), 56, UDim2.fromOffset(640, 506), WHITE)
	local pill = UiBits.card(stage, "Rarity", UDim2.fromOffset(640, 560), UDim2.fromOffset(220, 42), pal, 22)
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	UiBits.label(pill, string.upper(rarity), 24, UDim2.fromOffset(110, 19), 24)
	local shield = Config.Icons.rarityShield and Config.Icons.rarityShield[rarity]
	if shield then -- UI v3: glanzend rarity-schild naast de naam
		UiBits.sticker(stage, shield, 74, UDim2.fromOffset(500, 556), 25)
	end
	if isNew then
		pop(stage, "NEW!", 48, UDim2.fromOffset(820, 200), hex("FFE14A"), 14)
	end
	local cool = UiBits.gloss(stage, "Cool", UDim2.fromOffset(640, 630), 260, 66, PAL.mint, 20, "AWESOME!", 34)
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		clear(dim)
		busy = false
	end
	cool.Activated:Connect(close)
	task.delay(math.max(Config.Brew.revealSeconds - 1.7, 1.2), close)
end

-- ---------- zone vrij ----------
local function zoneUnlocked(zoneId: string)
	local dim = overlay(0.35)
	local col = ZONE_COLOR[zoneId] or hex("FFB000")
	rays(stage, 1000, hex("FFE14A"), 5)
	bricks(stage, 40, Vector2.new(640, 260))
	-- UI v3: de illustratie van de nieuwe zone, groot achter de titel
	local banner = Config.Icons.zoneBanner and Config.Icons.zoneBanner[zoneId]
	if banner then
		local img = UiBits.new("ImageLabel", {
			Name = "ZoneBanner",
			Image = banner,
			ScaleType = Enum.ScaleType.Crop,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(640, 290),
			Size = UDim2.fromOffset(0, 0),
			ZIndex = 15,
		}, stage)
		UiBits.corner(img, 26)
		UiBits.new("UIStroke", { Thickness = 6, Color = WHITE }, img)
		tween(img, 0.45, { Size = UDim2.fromOffset(760, 274) }, Enum.EasingStyle.Back)
	end
	local l1 = pop(stage, pretty(zoneId), 96, UDim2.fromOffset(640, 220), col, -3)
	task.delay(0.2, function()
		pop(stage, "UNLOCKED!", 112, UDim2.fromOffset(640, 340), hex("FFE14A"), 2)
	end)
	-- titel wiebelt zachtjes
	task.spawn(function()
		local t0 = os.clock()
		while l1.Parent do
			l1.Rotation = -3 + math.sin((os.clock() - t0) * 3) * 2
			task.wait()
		end
	end)
	local go = UiBits.gloss(stage, "GoNow", UDim2.fromOffset(640, 500), 380, 96, PAL.mint, 30, "GO NOW!", 52)
	local gsc = go:FindFirstChild("Pop") :: UIScale?
	task.spawn(function()
		while go.Parent do
			if gsc then
				tween(gsc, 0.45, { Scale = 1.07 }, Enum.EasingStyle.Sine)
			end
			task.wait(0.5)
			if gsc then
				tween(gsc, 0.45, { Scale = 1 }, Enum.EasingStyle.Sine)
			end
			task.wait(0.5)
		end
	end)
	local later = UiBits.new("TextButton", {
		Name = "Later",
		Text = "later",
		FontFace = UiBits.FONT,
		TextSize = 26,
		TextColor3 = WHITE,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(640, 584),
		Size = UDim2.fromOffset(160, 40),
		ZIndex = 30,
	}, stage)
	UiBits.new("UIStroke", { Thickness = 3, Color = hex("1A1226") }, later)
	go.Activated:Connect(function()
		player:SetAttribute("GuideZone", zoneId)
		clear(dim)
	end)
	later.Activated:Connect(function()
		clear(dim)
	end)
end

local function poof()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local a = Instance.new("Attachment")
	a.Parent = hrp
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(200, 120, 255), Color3.fromRGB(120, 255, 120))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(8, 16)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Enabled = false
	e.Parent = a
	e:Emit(40)
	task.delay(1.5, function()
		a:Destroy()
	end)
end

function BrewController.init()
	gui = UiBits.new("ScreenGui", {
		Name = "BrewReveal",
		ResetOnSpawn = false,
		DisplayOrder = 60,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	-- ontwerp op 1280x720, schaalt mee met elk scherm
	stage = UiBits.new("Frame", {
		Name = "Stage",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1280, 720),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, gui)
	local fit = UiBits.new("UIScale", {}, stage)
	local function refit()
		local v = gui.AbsoluteSize
		if v.X > 10 then
			fit.Scale = math.min(v.X / 1280, v.Y / 720)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()

	Net.get("BrewResult").OnClientEvent:Connect(function(name: string?, rarity: string, isNew: boolean)
		local ok, err = pcall(function()
			if name then
				if not busy then
					reveal(name, rarity, isNew)
				end
			else
				notEnough()
			end
		end)
		if not ok then
			busy = false
			warn("[BrewController] " .. tostring(err))
		end
	end)
	Net.get("ZoneUnlocked").OnClientEvent:Connect(function(zoneId: string)
		local ok, err = pcall(zoneUnlocked, zoneId)
		if not ok then
			warn("[BrewController] " .. tostring(err))
		end
	end)
	player:GetAttributeChangedSignal("Monster"):Connect(function()
		pcall(poof)
	end)
end

return BrewController
