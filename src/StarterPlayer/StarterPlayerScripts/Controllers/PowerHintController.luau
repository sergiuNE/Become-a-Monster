--!strict
-- Kracht-uitleg zonder woorden. Krijg je een nieuwe kracht (monster aangetrokken of krachtbol),
-- dan verschijnt onderaan een kaart: je monster doet de kracht voor, en bij krachten met een knop
-- tikt een handje op de juiste knop voor jouw toestel (spatie / springknop gsm / A op console).
--   extraJumps  (BroomHop, Fly): tik, tik   -> monster springt twee keer
--   fallSpeed   (Float, Glide):  ingedrukt  -> monster zweeft langzaam naar beneden
--   jumpHeight  (Bounce):        tik        -> een hele hoge sprong
--   walkSpeed   (Roll, Sprint..): geen knop -> monster schiet vooruit met snelheidsstreepjes
--   pickupRadius (Magnet):       geen knop  -> snoepjes vliegen naar je monster
-- Daarnaast eenmalig per sessie: heb je 2+ monsters, dan wijst het handje naar Monsters en dan EQUIP,
-- zodat je ziet hoe je een ander monster (en dus een andere kracht) kiest.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local PowerHintController = {}

local hex = Color3.fromHex
local CYCLES = 3 -- zo vaak speelt de demo, daarna verdwijnt de kaart

local function tween(
	o: Instance,
	t: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
)
	local tw =
		TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- welk toestel: bepaalt welke knop we tekenen
local function device(): string
	-- PreferredInput (nieuw in Roblox) zegt welk toestel de speler echt gebruikt; oudere checks als reserve
	local ok, pref = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if ok and pref then
		local n = tostring(pref)
		if n:find("Gamepad") then
			return "pad"
		elseif n:find("Touch") then
			return "touch"
		elseif n:find("Keyboard") then
			return "keys"
		end
	end
	local last = UserInputService:GetLastInputType()
	if last.Name:find("Gamepad") then
		return "pad"
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "touch"
	end
	return "keys"
end

local function kindOf(power: string): string?
	local s = Config.PowerStats[power]
	if not s then
		return nil
	end
	if s.extraJumps and s.extraJumps > 0 then
		return "hop"
	elseif s.fallSpeed then
		return "glide"
	elseif s.jumpHeight then
		return "bounce"
	elseif s.pickupRadius then
		return "magnet"
	elseif s.walkSpeed then
		return "speed"
	end
	return nil
end

-- tekent de knop (zonder tekst): lange spatiebalk, ronde springknop, of A-knop
local function makeButton(parent: Instance, kind: string): GuiObject
	local dev = device()
	local b
	if dev == "keys" then
		b = UiBits.new("Frame", {
			Name = "Key",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(170, 52),
			BackgroundColor3 = hex("FFFFFF"),
			ZIndex = 6,
		}, parent)
		UiBits.corner(b, 12)
		UiBits.outline(b, 4)
		-- de lip onderaan: zo zie je dat het een toets is
		local lip = UiBits.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.new(1, -8, 0, 10),
			BackgroundColor3 = hex("C9C3D9"),
			BorderSizePixel = 0,
			ZIndex = 6,
		}, b)
		UiBits.corner(lip, 6)
	else
		b = UiBits.new("Frame", {
			Name = "Key",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(86, 86),
			BackgroundColor3 = if dev == "pad" then hex("19C93A") else hex("FFFFFF"),
			BackgroundTransparency = if dev == "pad" then 0 else 0.15,
			ZIndex = 6,
		}, parent)
		UiBits.corner(b, 43)
		UiBits.outline(b, 4)
		if dev == "pad" then
			UiBits.label(b, "A", 46, UDim2.fromScale(0.5, 0.5), 7).AnchorPoint = Vector2.new(0.5, 0.5)
		else
			-- springknop op gsm: pijl omhoog
			UiBits.new("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(54, 54),
				Rotation = -45, -- het pijl-icoon wijst van zichzelf rechtsboven
				BackgroundTransparency = 1,
				Image = Config.Icons.arrow,
				ImageColor3 = hex("3A2A5A"),
				ZIndex = 7,
			}, b)
		end
	end
	b:SetAttribute("Kind", kind)
	return b
end

-- een wijzende vinger (emoji), tikt van boven op de knop; ankerpunt = vingertop
local function finger(parent: Instance, size: number): TextLabel
	local f = UiBits.new("TextLabel", {
		Name = "Finger",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Text = "\u{1F447}",
		TextScaled = true,
		ZIndex = 20,
	}, parent)
	return f
end

local showing = false
local lastShown: { [string]: number } = {}

local function showCard(power: string)
	local kind = kindOf(power)
	if not kind or showing then
		return
	end
	if lastShown[power] and os.clock() - lastShown[power] < 120 then
		return
	end
	lastShown[power] = os.clock()
	showing = true

	local pg = player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "PowerHint"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 14
	gui.IgnoreGuiInset = true
	gui.Parent = pg

	-- een knop (kist, ketel, poort) of een venster gaat voor: dan even weg, zodat niets over elkaar valt
	task.spawn(function()
		while gui.Parent do
			gui.Enabled = not player:GetAttribute("PromptBusy")
				and not player:GetAttribute("MenuOpen")
				and player:GetAttribute("Power") == power -- intussen een andere kracht: oude uitleg weg
			task.wait(0.1)
		end
	end)

	local hasKey = kind == "hop" or kind == "glide" or kind == "bounce"
	local W = if hasKey then 470 else 260
	local card = UiBits.dark(gui, "Card", UDim2.new(0.5, -W / 2, 1, -215), UDim2.fromOffset(W, 190), 5, 0.08)
	UiBits.corner(card, 24)
	-- kleine schermen (gsm liggend): kaart kleiner, zodat de knoppen zichtbaar blijven
	local cam = workspace.CurrentCamera
	local fitScale = if cam and cam.ViewportSize.Y < 520 then 0.5 else 0.72
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -96)
	local scale = UiBits.new("UIScale", { Scale = 0 }, card)
	tween(scale, 0.35, { Scale = fitScale }, Enum.EasingStyle.Back)

	-- het monster (of bij een krachtbol: het icoon van het wezen niet bekend, dan het boek)
	local monster = player:GetAttribute("Monster") :: string?
	local art = (monster and Config.Icons.portraits[monster]) or Config.Icons.book
	local stage = UiBits.new("Frame", {
		Position = UDim2.fromOffset(20, 10),
		Size = UDim2.fromOffset(220, 170),
		BackgroundTransparency = 1,
		ClipsDescendants = false,
		ZIndex = 5,
	}, card)
	local floorY = 132
	local mon = UiBits.sticker(stage, art, 96, UDim2.fromOffset(110, floorY - 48), 6)
	-- schaduwtje op de grond: wordt kleiner als het monster hoog is
	local shadow = UiBits.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(110, floorY + 6),
		Size = UDim2.fromOffset(70, 12),
		BackgroundColor3 = hex("000000"),
		BackgroundTransparency = 0.6,
		ZIndex = 5,
	}, stage)
	UiBits.corner(shadow, 6)

	local key: GuiObject? = nil
	local hand: TextLabel? = nil
	local keyTop = 0
	if hasKey then
		key = makeButton(card, kind)
		local k = key :: GuiObject
		k.Position = UDim2.fromOffset(350, 112)
		keyTop = 112 - k.Size.Y.Offset / 2
		local f = finger(card, 72)
		f.Position = UDim2.fromOffset(352, keyTop - 14)
		hand = f
		-- één woord onder de knop: één keer drukken, twee keer, of ingedrukt houden
		local word = if kind == "glide" then "HOLD" elseif kind == "hop" then "TAP TAP" else "TAP"
		local w = UiBits.label(card, word, 30, UDim2.fromOffset(350, 172), 8, hex("FFE14A"))
		w.Name = "HowLabel"
	end

	local function at(y: number): UDim2
		return UDim2.fromOffset(110, y - 48)
	end
	local function press(down: boolean)
		local h = hand
		local k = key
		if h then
			tween(h, 0.08, { Position = UDim2.fromOffset(352, if down then keyTop + 6 else keyTop - 14) })
		end
		if k then
			tween(
				k,
				0.08,
				{ Size = if down then (k.Size - UDim2.fromOffset(8, 8)) else (k.Size + UDim2.fromOffset(8, 8)) }
			)
		end
	end
	local function shadowFor(y: number)
		local lift = math.clamp((floorY - y) / 120, 0, 1)
		tween(shadow, 0.2, { Size = UDim2.fromOffset(70 - lift * 40, 12 - lift * 6) })
	end

	task.spawn(function()
		for _ = 1, CYCLES do
			if kind == "hop" then
				task.wait(0.35)
				press(true)
				tween(mon, 0.28, { Position = at(floorY - 55) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				shadowFor(floorY - 55)
				task.wait(0.1)
				press(false)
				task.wait(0.2)
				press(true) -- tweede tik in de lucht
				tween(mon, 0.28, { Position = at(floorY - 105), Rotation = 360 }, Enum.EasingStyle.Quad)
				shadowFor(floorY - 105)
				task.wait(0.1)
				press(false)
				task.wait(0.25)
				tween(mon, 0.45, { Position = at(floorY) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				shadowFor(floorY)
				task.wait(0.5)
				mon.Rotation = 0
			elseif kind == "glide" then
				task.wait(0.35)
				press(true) -- ingedrukt houden
				tween(mon, 0.3, { Position = at(floorY - 100) })
				shadowFor(floorY - 100)
				task.wait(0.32)
				-- langzaam naar beneden met een zwierje
				tween(
					mon,
					1.6,
					{ Position = at(floorY), Rotation = 8 },
					Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut
				)
				shadowFor(floorY)
				task.wait(1.6)
				press(false)
				mon.Rotation = 0
				task.wait(0.4)
			elseif kind == "bounce" then
				task.wait(0.35)
				press(true)
				tween(mon, 0.4, { Position = at(floorY - 120) })
				shadowFor(floorY - 120)
				task.wait(0.12)
				press(false)
				task.wait(0.3)
				tween(mon, 0.45, { Position = at(floorY) }, Enum.EasingStyle.Bounce)
				shadowFor(floorY)
				task.wait(0.8)
			elseif kind == "speed" then
				-- vooruit schieten met snelheidsstreepjes erachter
				local lines = {}
				for i = 1, 3 do
					local l = UiBits.new("Frame", {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromOffset(60, floorY - 70 + i * 20),
						Size = UDim2.fromOffset(0, 6),
						BackgroundColor3 = hex("FFFFFF"),
						ZIndex = 5,
					}, stage)
					UiBits.corner(l, 3)
					table.insert(lines, l)
				end
				tween(mon, 0.25, { Position = UDim2.fromOffset(170, floorY - 48), Rotation = 10 })
				for i, l in lines do
					tween(l, 0.25, {
						Size = UDim2.fromOffset(50 + i * 12, 6),
						Position = UDim2.fromOffset(120, floorY - 70 + i * 20),
					})
				end
				task.wait(0.6)
				for _, l in lines do
					tween(l, 0.2, { BackgroundTransparency = 1 })
				end
				tween(mon, 0.5, { Position = at(floorY), Rotation = 0 }, Enum.EasingStyle.Back)
				task.wait(0.7)
				for _, l in lines do
					l:Destroy()
				end
			elseif kind == "magnet" then
				for i = 1, 3 do
					local c = UiBits.new("ImageLabel", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset(if i == 2 then 20 else 200, floorY - 40 - i * 22),
						Size = UDim2.fromOffset(40, 40),
						BackgroundTransparency = 1,
						Image = Config.Icons.candy,
						ZIndex = 7,
					}, stage)
					task.delay(0.15 * i, function()
						tween(
							c,
							0.45,
							{ Position = UDim2.fromOffset(110, floorY - 50), Size = UDim2.fromOffset(10, 10) },
							Enum.EasingStyle.Back,
							Enum.EasingDirection.In
						)
						task.wait(0.5)
						c:Destroy()
						local s = mon:FindFirstChildOfClass("UIScale") or UiBits.new("UIScale", {}, mon)
						s.Scale = 1.15
						tween(s, 0.2, { Scale = 1 })
					end)
				end
				task.wait(1.6)
			end
		end
		tween(scale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.3)
		gui:Destroy()
		showing = false
	end)
end

-- ---------- eenmalig: zo kies je een ander monster ----------
local taughtEquip = false

local function bounceHandAt(gui: ScreenGui, target: GuiObject, untilFn: () -> boolean, maxTime: number)
	local hand = finger(gui, 84)
	local t0 = os.clock()
	while os.clock() - t0 < maxTime and not untilFn() and target.Parent do
		local bob = math.abs(math.sin((os.clock() - t0) * 5)) * 14
		local mid = target.AbsolutePosition + target.AbsoluteSize / 2
		if mid.X > gui.AbsoluteSize.X * 0.6 then
			-- knop rechts in een rij (Shop/Monsters/Spin): vinger links ervan, wijst naar rechts
			hand.Text = "\u{1F449}"
			hand.AnchorPoint = Vector2.new(1, 0.5)
			hand.Position = UDim2.fromOffset(target.AbsolutePosition.X - 6 - bob, mid.Y)
		else
			hand.Text = "\u{1F447}"
			hand.AnchorPoint = Vector2.new(0.5, 1)
			hand.Position = UDim2.fromOffset(mid.X, target.AbsolutePosition.Y - 6 - bob)
		end
		hand.Visible = target.Visible
		task.wait()
	end
	hand:Destroy()
end

local function teachEquip()
	if taughtEquip then
		return
	end
	taughtEquip = true
	local pg = player:WaitForChild("PlayerGui")
	local hud = pg:FindFirstChild("Hud")
	local btn = hud and hud:FindFirstChild("BtnMonsters", true) :: GuiObject? -- lihfolk-ignore: findfirstchild-chain (hud gecontroleerd)
	local book = pg:FindFirstChild("FolkIndex") :: ScreenGui? -- lihfolk-ignore: findfirstchild-chain (nil-check hieronder)
	if not btn or not book then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "EquipHint"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	-- AbsolutePosition van knoppen (HUD én vensters) telt vanaf onder de bovenbalk: dus geen IgnoreGuiInset
	gui.IgnoreGuiInset = false
	gui.Parent = pg
	-- 1) handje op de Monsters-knop tot het boek open is
	bounceHandAt(gui, btn, function()
		return book.Enabled
	end, 15)
	-- 2) handje op EQUIP tot er geklikt is (Monster verandert) of 10 s voorbij
	if book.Enabled then
		local equip = book:FindFirstChild("Equip", true) :: GuiObject? -- lihfolk-ignore: findfirstchild-chain (book gecontroleerd)
		local before = player:GetAttribute("Monster")
		if equip then
			bounceHandAt(gui, equip, function()
				return player:GetAttribute("Monster") ~= before or not book.Enabled
			end, 10)
		end
	end
	gui:Destroy()
end

function PowerHintController.init()
	-- bij het inloggen: je huidige kracht één keer tonen (na het laadscherm)
	task.delay(10, function()
		local p = player:GetAttribute("Power") :: string?
		-- tijdens de tutorial niet: dan staat er al genoeg op het scherm
		if p and not player:GetAttribute("TutorialStep") then
			showCard(p)
		end
	end)
	player:GetAttributeChangedSignal("Power"):Connect(function()
		local p = player:GetAttribute("Power") :: string?
		if p then
			-- even wachten: na brouwen staat eerst de reveal in beeld
			task.delay(1.2, function()
				if player:GetAttribute("Power") == p then
					showCard(p)
				end
			end)
		end
	end)
	-- hoeveel monsters heb je: uit StateSync (zelfde bron als het monsterboek)
	local ownedCount = 0
	Net.get("StateSync").OnClientEvent:Connect(function(st: any)
		if type(st) == "table" and type(st.owned) == "table" then
			local n = 0
			for _, c in st.owned do
				if type(c) == "number" and c > 0 then
					n += 1
				end
			end
			ownedCount = n
		end
	end)
	Net.get("BrewResult").OnClientEvent:Connect(function(_name, _rarity, isNew)
		if not isNew then
			return
		end
		-- tweede monster of meer: na de krachtkaart tonen hoe je wisselt
		task.delay(Config.Brew.revealSeconds + 9, function()
			if ownedCount >= 2 then
				teachEquip()
			end
		end)
	end)
end

-- voor Studio-tests (execute_luau): kaart en equip-uitleg direct tonen
PowerHintController.showCard = showCard
PowerHintController.teachEquip = teachEquip

return PowerHintController
