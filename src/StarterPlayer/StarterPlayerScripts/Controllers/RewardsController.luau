--!strict
-- Schermen voor de beloningen (zelfde opbouw als Prison Overdrive, in Folk Stud-stijl):
--   FolkDaily  : 7 dagkaarten, vandaag goud met CLAIM, gehaalde dagen met vinkje
--   FolkSpin   : draairad; de server kiest en bewaart de prijs, de client draait alleen
--   FolkCodes  : code invullen
--   FolkQuests : dagelijkse quests (kit M.quests)
--   FolkTop    : ranglijsten
-- Plus: groot beloningsscherm (RewardBurst) en korte meldingen (Notify).
-- HUD-badges: zet attributen DailyReady/SpinReady/QuestReady op de speler (alleen lokaal).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local M = require(ReplicatedStorage:WaitForChild("FolkStudUI")) :: any
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Rewards = require(ReplicatedStorage.Shared.Core.Rewards)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local RewardsController = {}
local PAL = UiBits.PAL
local hex = Color3.fromHex

local state: any = {}
local clockOffset = 0 -- serverTijd - os.time() van de client

local function now(): number
	return os.time() + clockOffset
end

local function fmtTime(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 3600 then
		return ("%dh %02dm"):format(sec // 3600, (sec % 3600) // 60)
	end
	return ("%d:%02d"):format(sec // 60, sec % 60)
end

local overlay: ScreenGui

-- ---------- meldingen en groot beloningsscherm ----------
local function toast(text: string, kind: string?)
	local col = if kind == "warn" then hex("FF8A00") elseif kind == "good" then hex("8CFF00") else Color3.new(1, 1, 1)
	local l = UiBits.label(overlay, text, 30, UDim2.new(0.5, 0, 0, 190), 20, col)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.5
	sc.Parent = l
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2.2, function()
		TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(l.UIStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		task.wait(0.35)
		l:Destroy()
	end)
end

-- Beloningskaart: donkere kaart midden-boven met het juiste icoon (snoep, boost, zwaard, monster),
-- titel en regels erin. Schaalt mee met het scherm, staat boven open menu's, één tegelijk.
local burstQueue: { any } = {}
local bursting = false

local function iconFor(info: any): string
	if info.icon then
		return info.icon
	end
	local text = string.lower(table.concat(info.items or {}, " "))
	for _, sw in Config.Swords do
		if string.find(text, string.lower(sw.name), 1, true) then
			return Config.SwordModels.icon[sw.id] or Config.Icons.shop
		end
	end
	for name in Config.Monsters do
		if Config.Icons.portraits[name] and string.find(text, string.lower(name), 1, true) then
			return Config.Icons.portraits[name]
		end
	end
	if string.find(text, "2x", 1, true) or string.find(text, "boost", 1, true) then
		return Config.Icons.potion
	elseif string.find(text, "candy", 1, true) then
		return Config.Icons.candyPile
	end
	return Config.Icons.chest
end

local function showBurst(info: any)
	bursting = true
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.4)
	holder.Size = UDim2.fromOffset(460, 150)
	holder.ZIndex = 30
	holder.Parent = overlay
	-- zelfde schaal als de HUD: op gsm kleiner
	local fit = Instance.new("UIScale")
	fit.Scale = math.clamp(overlay.AbsoluteSize.Y / 1000, 0.55, 1)
	fit.Parent = holder
	local pop = Instance.new("Frame")
	pop.Name = "Pop"
	pop.BackgroundTransparency = 1
	pop.Size = UDim2.fromScale(1, 1)
	pop.ZIndex = 30
	pop.Parent = holder
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = pop
	local card = UiBits.dark(pop, "Card", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), 31, 0.08)
	UiBits.corner(card, 26)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(hex("4B2A8C"), hex("231445"))
	grad.Parent = card
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.BackgroundTransparency = 0
	local rays = Instance.new("ImageLabel")
	rays.BackgroundTransparency = 1
	rays.Image = M.ART.rays
	rays.ImageColor3 = hex("FFE600")
	rays.ImageTransparency = 0.45
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromOffset(80, 75)
	rays.Size = UDim2.fromOffset(230, 230)
	rays.ZIndex = 31
	rays.Parent = pop
	UiBits.sticker(pop, iconFor(info), 112, UDim2.fromOffset(80, 75), 33)
	local title = UiBits.label(pop, info.title or "REWARD!", 40, UDim2.fromOffset(160, 44), 34, hex("FFE600"))
	title.AnchorPoint = Vector2.new(0, 0.5)
	UiBits.fit(title, function()
		return 280
	end)
	for i, line in info.items or {} do
		if i > 2 then
			break
		end
		local l = UiBits.label(pop, line, 28, UDim2.fromOffset(160, 86 + (i - 1) * 34), 34, Color3.new(1, 1, 1))
		l.AnchorPoint = Vector2.new(0, 0.5)
		UiBits.fit(l, function()
			return 280
		end)
	end
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(rays, TweenInfo.new(2.4, Enum.EasingStyle.Linear), { Rotation = 90 }):Play()
	task.delay(2.2, function()
		TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
			:Play()
		task.wait(0.22)
		holder:Destroy()
		bursting = false
		local nextInfo = table.remove(burstQueue, 1)
		if nextInfo then
			showBurst(nextInfo)
		end
	end)
end

local function burst(info: any)
	if bursting then
		if #burstQueue < 4 then
			table.insert(burstQueue, info)
		end
		return
	end
	showBurst(info)
end

-- ---------- daily (mockup v2/daily.webp) ----------
local daily: ScreenGui
local dayCards: { any } = {}
local dailyBtn: TextButton
local todayText: TextLabel
local todayBox: Frame

local function dayIcon(day: any): string
	if day.spins and not day.candy then
		return Config.Icons.spin
	elseif day.boost and day.candy < 1000 then
		return Config.Icons.potion
	end
	return Config.Icons.candy
end

local function dayText(day: any): string
	return "+" .. Format.short(day.candy) .. " Candy"
end

local function buildDaily(pg: Instance)
	local gui, win, close = UiBits.window2(pg, "FolkDaily", 1000, 560, "Daily Gifts", Config.Icons.gift, true)
	daily = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	UiBits.label(win, "Login 7 days for amazing rewards!", 30, UDim2.fromOffset(500, 70), 6, Color3.new(1, 1, 1))
	local days = Config.Daily.days
	for i, day in days do
		local big = i == #days
		local w = if big then 170 else 120
		local x = 26 + (i - 1) * 132 + (if big then 0 else 0)
		local card = UiBits.card(
			win,
			"Day" .. i,
			UDim2.fromOffset(x, 108),
			UDim2.fromOffset(w, 250),
			if big then PAL.purple else PAL.blue,
			4
		)
		UiBits.label(card, "Day " .. i, 28, UDim2.fromOffset(w / 2, 26), 7)
		local icon = UiBits.sticker(
			card,
			if big then Config.Icons.gift else dayIcon(day),
			if big then 110 else 78,
			UDim2.fromOffset(w / 2, 104),
			6
		)
		UiBits.label(
			card,
			if big then "Epic Chest!" else dayText(day),
			if big then 26 else 20,
			UDim2.fromOffset(w / 2, 168),
			7
		)
		if day.spins or day.boost then
			UiBits.label(
				card,
				(if day.spins then "+" .. day.spins .. " Spin " else "") .. (if day.boost then "2x" else ""),
				17,
				UDim2.fromOffset(w / 2, 192),
				7,
				hex("FFE14A")
			)
		end
		local pillF = UiBits.new("Frame", {
			Name = "Pill",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(w / 2, 222),
			Size = UDim2.fromOffset(w - 20, 34),
			BackgroundColor3 = hex("19A23A"),
			ZIndex = 6,
			Visible = false,
		}, card)
		UiBits.corner(pillF, 12)
		UiBits.new("UIStroke", { Thickness = 3, Color = hex("0A4A1A") }, pillF)
		UiBits.label(pillF, "Claimed", 20, UDim2.fromScale(0.5, 0.5), 7)
		local check = UiBits.label(card, "✓", 80, UDim2.fromOffset(w / 2, 92), 9, hex("8CFF00"))
		check.Visible = false
		dayCards[i] = { card = card, pill = pillF, check = check, icon = icon }
	end
	-- vandaag-vak (goud) met CLAIM
	todayBox = UiBits.card(win, "Today", UDim2.fromOffset(300, 384), UDim2.fromOffset(400, 160), PAL.sun, 4)
	UiBits.label(todayBox, "Today's Reward:", 26, UDim2.fromOffset(200, 26), 7)
	todayText = UiBits.label(todayBox, "", 34, UDim2.fromOffset(200, 64), 7)
	dailyBtn = UiBits.gloss(todayBox, "Claim", UDim2.fromOffset(200, 120), 320, 62, PAL.mint, 18, "CLAIM!", 40)
	dailyBtn.Activated:Connect(function()
		Net.get("ClaimDaily"):FireServer()
	end)
	-- vak van vandaag stuitert zachtjes
	local sc = UiBits.new("UIScale", {}, todayBox)
	task.spawn(function()
		while true do
			if gui.Enabled and player:GetAttribute("DailyReady") then
				TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Sine), { Scale = 1.04 }):Play()
				task.wait(0.45)
				TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Sine), { Scale = 1 }):Play()
			end
			task.wait(0.5)
		end
	end)
end

local function refreshDaily()
	if not daily then
		return
	end
	local C = Config.Daily
	local ok, nextDay, left =
		Rewards.daily(state.lastDaily or 0, state.dailyStreak or 0, now(), C.cooldown, C.resetAfter, #C.days)
	local streak = state.dailyStreak or 0
	if ok and nextDay == 1 then
		streak = 0
	end
	for i, d in dayCards do
		local done = i <= streak
		local today = ok and i == nextDay
		local pal = if done then PAL.mint elseif today then PAL.sun elseif i == #C.days then PAL.purple else PAL.sky
		UiBits.setCardColor(d.card, pal)
		d.pill.Visible = done
		d.check.Visible = done
	end
	local show = if ok then nextDay else math.min((state.dailyStreak or 0) % #C.days + 1, #C.days)
	todayText.Text = dayText(C.days[show])
	local lbl = dailyBtn:FindFirstChild("Label") :: TextLabel
	if ok then
		lbl.Text = "CLAIM!"
		UiBits.setGloss(dailyBtn, PAL.mint)
	else
		lbl.Text = "NEXT IN " .. fmtTime(left)
		UiBits.setGloss(dailyBtn, PAL.sky)
	end
	player:SetAttribute("DailyReady", ok)
end

-- ---------- draairad (mockup v2/spin.webp) ----------
local spinGui: ScreenGui
local wheel: ImageLabel
local wheelLabels: { TextLabel } = {}
local lights: { Frame } = {}
local spinBtn: TextButton
local paidMode = false -- gratis spins op: de spinknop koopt een Lucky Spin
local superBtn: TextButton
local freeInfo: TextLabel
local oddsText: TextLabel
local spinning = false

local wheelIcons: { ImageLabel } = {}

-- plaatje per vak van het rad: snoep (meer snoep = hoop, kist), boost, extra spins, zwaard, monster-schild
local function segIcon(seg: any): string
	local I = Config.Icons
	if seg.kind == "candy" then
		return if seg.amount >= 2000 then I.chest elseif seg.amount >= 250 then I.candyPile else I.candy
	elseif seg.kind == "boost" then
		return I.boosts.DoubleCandy
	elseif seg.kind == "spins" then
		return I.spin
	elseif seg.kind == "sword" then
		return Config.SwordModels.icon[seg.id] or I.shop
	elseif seg.kind == "monster" then
		return I.rarityShield[seg.rarity] or I.book
	end
	return I.gift
end

local function setWheel(kind: string)
	local segs = if kind == "super" then Config.SuperSpin.segments else Config.Spin.segments
	wheel.Image = if kind == "super" then Config.Icons.superWheel else Config.Icons.wheel
	for i, l in wheelLabels do
		local seg = segs[i]
		l.Text = seg and seg.label or ""
		l.TextSize = if #l.Text > 6 then 16 else 22
		if wheelIcons[i] then
			wheelIcons[i].Image = if seg then segIcon(seg) else ""
		end
	end
end

local function buildSpin(pg: Instance)
	local gui, win, close = UiBits.window2(pg, "FolkSpin", 640, 700, "Spin Wheel", Config.Icons.spin, true)
	spinGui = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	local cx, cy, R = 320, 300, 230
	-- rand met lampjes die rondlopen
	local rim = UiBits.new("Frame", {
		Name = "Rim",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(R * 2 + 56, R * 2 + 56),
		BackgroundColor3 = hex("C8102E"),
		ZIndex = 3,
	}, win)
	UiBits.corner(rim, R + 28)
	UiBits.new("UIStroke", { Thickness = 5, Color = hex("120C1E") }, rim)
	UiBits.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("FF4A4A"), hex("A8001E")) }, rim)
	for i = 1, 24 do
		local a = math.rad((i - 1) * 15)
		local dot = UiBits.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * (R + 14), 0.5, -math.cos(a) * (R + 14)),
			Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = hex("FFE14A"),
			ZIndex = 4,
		}, rim)
		UiBits.corner(dot, 8)
		lights[i] = dot
	end
	wheel = UiBits.new("ImageLabel", {
		Name = "Wheel",
		BackgroundTransparency = 1,
		Image = Config.Icons.wheel,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(R * 2, R * 2),
		ZIndex = 5,
	}, win)
	local n = 8
	for i = 1, n do
		local a = math.rad((i - 1) * 360 / n)
		-- groot plaatje buiten in het vak, klein getal eronder (naar het midden toe)
		local icon = UiBits.new("ImageLabel", {
			Name = "SegIcon" .. i,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * R * 0.7, 0.5, -math.cos(a) * R * 0.7),
			Size = UDim2.fromOffset(74, 74),
			Rotation = (i - 1) * 360 / n,
			ZIndex = 7,
		}, wheel)
		wheelIcons[i] = icon
		local l = UiBits.label(wheel, "", 22, UDim2.new(0.5, math.sin(a) * R * 0.44, 0.5, -math.cos(a) * R * 0.44), 7)
		-- onderste helft omdraaien, anders staat de tekst ondersteboven ("009" i.p.v. "600")
		local deg = (i - 1) * 360 / n
		l.Rotation = if deg > 90 and deg < 270 then deg + 180 else deg
		wheelLabels[i] = l
	end
	-- gouden naaf met een snoepje, en pijl
	local hub =
		UiBits.gloss(win, "Hub", UDim2.fromOffset(cx, cy), 84, 84, PAL.sun, 42, nil, nil, Config.Icons.candy, 62, false)
	hub.Active = false
	hub.AutoButtonColor = false
	-- stralenkrans achter het wiel, draait langzaam
	local glow = UiBits.new("ImageLabel", {
		Name = "Glow",
		BackgroundTransparency = 1,
		Image = Config.Icons.burst,
		ImageColor3 = hex("FFE14A"),
		ImageTransparency = 0.6,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(R * 2 + 170, R * 2 + 170),
		ZIndex = 2,
	}, win)
	TweenService
		:Create(glow, TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
		:Play()
	UiBits.new("ImageLabel", {
		Name = "Pointer",
		BackgroundTransparency = 1,
		Image = Config.Icons.pointer,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(cx, cy - R - 46),
		Size = UDim2.fromOffset(76, 76),
		ZIndex = 9,
	}, win)
	spinBtn = UiBits.gloss(win, "SpinBtn", UDim2.fromOffset(170, 612), 270, 76, PAL.sun, 22, "FREE SPIN!", 34)
	superBtn = UiBits.gloss(
		win,
		"SuperBtn",
		UDim2.fromOffset(470, 612),
		270,
		76,
		PAL.violet,
		22,
		"LUCKY  R$ " .. Config.SuperSpin.robux,
		32
	)
	freeInfo = UiBits.label(win, "", 22, UDim2.fromOffset(170, 670), 6, hex("FF8A00"))
	-- kansen van de Super Spin (verplicht bij betaald geluk)
	local total = 0
	for _, sg in Config.SuperSpin.segments do
		total += sg.weight
	end
	local parts = {}
	for _, sg in Config.SuperSpin.segments do
		table.insert(parts, ("%s %d%%"):format(sg.label, math.floor(sg.weight / total * 100 + 0.5)))
	end
	oddsText = UiBits.label(win, "LUCKY SPIN ODDS: " .. table.concat(parts, " | "), 13, UDim2.fromOffset(320, 682), 6)
	oddsText.Visible = false
	superBtn.MouseEnter:Connect(function()
		oddsText.Visible = true
		freeInfo.Visible = false
	end)
	superBtn.MouseLeave:Connect(function()
		oddsText.Visible = false
		freeInfo.Visible = true
	end)
	spinBtn.Activated:Connect(function()
		if spinning then
			return
		end
		if paidMode then
			Net.get("BuySuperSpin"):FireServer() -- gratis spins op: Lucky Spin kopen
		else
			setWheel("normal")
			Net.get("Spin"):FireServer()
		end
	end)
	superBtn.Activated:Connect(function()
		if not spinning then
			Net.get("BuySuperSpin"):FireServer()
		end
	end)
	setWheel("normal")
	-- lampjes lopen rond (sneller tijdens het draaien)
	task.spawn(function()
		local k = 0
		while true do
			task.wait(if spinning then 0.05 else 0.18)
			if gui.Enabled then
				k += 1
				for i, d in lights do
					d.BackgroundColor3 = if (i + k) % 3 == 0 then hex("FFFFFF") else hex("FFC21A")
				end
			end
		end
	end)
end

local function refreshSpin()
	if not spinBtn or spinning then
		return
	end
	local kind, left = Rewards.spinSource(
		state.lastFreeSpin or 0,
		0, -- geen gespaarde spins meer
		now(),
		Config.Spin.freeCooldown,
		state.freeUsed or 0,
		Config.Spin.freePerCycle
	)
	local extra = 0
	local lbl = spinBtn:FindFirstChild("Label") :: TextLabel
	-- gratis spins op: de grote knop wordt de Lucky Spin (Robux), behalve waar betaald geluk niet mag
	paidMode = kind == "none" and player:GetAttribute("PaidSpinsBlocked") ~= true
	if kind == "free" then
		local per = Config.Spin.freePerCycle or 1
		local leftFree = if now() - (state.lastFreeSpin or 0) >= Config.Spin.freeCooldown
			then per
			else per - (state.freeUsed or 0)
		lbl.Text = if leftFree > 1 then ("FREE SPIN! (x%d)"):format(leftFree) else "FREE SPIN!"
		freeInfo.Text = if extra > 0 then ("+%d EXTRA SPINS"):format(extra) else ""
		UiBits.setGloss(spinBtn, PAL.sun)
	elseif kind == "extra" then
		lbl.Text = "SPIN! (x" .. extra .. ")"
		freeInfo.Text = "FREE IN " .. fmtTime(left)
		UiBits.setGloss(spinBtn, PAL.sun)
	elseif paidMode then
		lbl.Text = "SPIN  R$ " .. Config.SuperSpin.robux
		-- kinderen tikken dezelfde grote knop door: duidelijk maken dat dit geld kost en een ouder moet kijken
		freeInfo.Text = "ASK A PARENT! FREE IN " .. fmtTime(left)
		UiBits.setGloss(spinBtn, PAL.violet)
	else
		lbl.Text = "NO SPINS"
		freeInfo.Text = "FREE IN " .. fmtTime(left)
		UiBits.setGloss(spinBtn, PAL.sky)
	end
	local blocked = player:GetAttribute("PaidSpinsBlocked") == true
	-- geen gratis spin meer: de grote knop koopt al een Lucky Spin, dus geen tweede knop ernaast
	superBtn.Visible = not blocked and not paidMode
	player:SetAttribute("SpinReady", kind ~= "none")
end

local function playSpin(index: number, text: string, kind: string?)
	spinning = true
	setWheel(if kind == "super" then "super" else "normal")
	if not spinGui.Enabled then
		local ui = require(script.Parent.UiController) :: any
		ui.toggle("FolkSpin")
	end
	local lbl = spinBtn:FindFirstChild("Label") :: TextLabel
	lbl.Text = "..."
	local n = 8
	local base = wheel.Rotation - (wheel.Rotation % 360)
	local target = base
		+ 360 * (if kind == "super" then 7 else 5)
		+ (360 - (index - 1) * 360 / n)
		+ math.random(-12, 12)
	local tw = TweenService:Create(
		wheel,
		TweenInfo.new(if kind == "super" then 5 else 4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{
			Rotation = target,
		}
	)
	-- tikje elke keer dat er een vak langs de wijzer gaat (snel in het begin, traag op het einde)
	local Sfx = require(ReplicatedStorage.Shared.Sfx)
	local lastSeg = math.floor(wheel.Rotation / (360 / n))
	local tick = game:GetService("RunService").RenderStepped:Connect(function()
		local seg = math.floor(wheel.Rotation / (360 / n))
		if seg ~= lastSeg then
			lastSeg = seg
			Sfx.play("spin_tick", nil, 0.08)
		end
	end)
	tw:Play()
	tw.Completed:Wait()
	tick:Disconnect()
	Sfx.play("spin_win")
	spinning = false
	burst({ title = if kind == "super" then "SUPER WIN!" else "YOU WON!", items = { text } })
	refreshSpin()
end

-- ---------- codes (mockup v2/codes-top-settings.webp) ----------
local codes: ScreenGui
local codeResult: TextLabel

local function buildCodes(pg: Instance)
	local gui, win, close = UiBits.window2(pg, "FolkCodes", 520, 330, "Codes", Config.Icons.codes, true)
	codes = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	local boxBack = UiBits.new("Frame", {
		Position = UDim2.fromOffset(40, 70),
		Size = UDim2.fromOffset(440, 76),
		BackgroundColor3 = hex("241A3A"),
		ZIndex = 3,
	}, win)
	UiBits.corner(boxBack, 16)
	UiBits.new("UIStroke", { Thickness = 4, Color = hex("120C1E") }, boxBack)
	local box = UiBits.new("TextBox", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		FontFace = UiBits.FONT,
		TextSize = 34,
		PlaceholderText = "ENTER CODE...",
		PlaceholderColor3 = hex("7A7092"),
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		ClearTextOnFocus = false,
		ZIndex = 4,
	}, boxBack)
	codeResult = UiBits.label(win, "", 22, UDim2.fromOffset(260, 172), 5)
	local btn = UiBits.gloss(win, "Redeem", UDim2.fromOffset(260, 250), 300, 76, PAL.mint, 38, "REDEEM", 40)
	btn.Activated:Connect(function()
		if #box.Text > 0 then
			Net.get("RedeemCode"):FireServer(box.Text)
		end
	end)
end

-- ---------- quests (mockup v2/quests.webp) ----------
local quests: ScreenGui
local questRows: { [string]: any } = {}

local function buildQuests(pg: Instance)
	local list = Config.Quests
	local h = 84 + #list * 118
	local gui, win, close = UiBits.window2(pg, "FolkQuests", 760, h, "Daily Quests", Config.Icons.quests)
	quests = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	local pals = { PAL.tangerine, PAL.sky, PAL.lime, PAL.violet, PAL.red2 }
	for i, q in list do
		local y = 64 + (i - 1) * 118
		local row = UiBits.card(
			win,
			"Q" .. q.id,
			UDim2.fromOffset(24, y),
			UDim2.fromOffset(712, 104),
			pals[(i - 1) % #pals + 1],
			4
		)
		local icon = if q.stat == "defeated"
			then Config.SwordModels.icon.CandyCane
			elseif q.stat == "brewed" then Config.Icons.potion
			elseif q.stat == "tamed" then Config.Icons.paw
			elseif q.stat == "spins" then Config.Icons.spin
			else Config.Icons.candy
		UiBits.sticker(row, icon, 82, UDim2.fromOffset(56, 50), 6)
		local t = UiBits.label(row, string.upper(q.title), 28, UDim2.fromOffset(112, 30), 7)
		t.AnchorPoint = Vector2.new(0, 0.5)
		local track = UiBits.new("Frame", {
			Position = UDim2.fromOffset(112, 54),
			Size = UDim2.fromOffset(380, 30),
			BackgroundColor3 = hex("241A3A"),
			BackgroundTransparency = 0.25,
			ZIndex = 6,
		}, row)
		UiBits.corner(track, 15)
		local fill = UiBits.new("Frame", {
			Size = UDim2.fromScale(0.05, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 6,
		}, track)
		UiBits.corner(fill, 15)
		-- groen terwijl je bezig bent, goud als je kunt claimen (zie refreshQuests)
		UiBits.new(
			"UIGradient",
			{ Name = "Grad", Rotation = 90, Color = ColorSequence.new(hex("7DFF6A"), hex("19C93A")) },
			fill
		)
		local count = UiBits.label(track, "0/" .. q.need, 20, UDim2.fromScale(0.5, 0.5), 8)
		UiBits.label(row, "+" .. Format.short(q.candy), 28, UDim2.fromOffset(600, 26), 7, hex("FFE14A"))
		UiBits.sticker(row, Config.Icons.candy, 40, UDim2.fromOffset(668, 26), 7)
		local btn = UiBits.gloss(row, "Btn", UDim2.fromOffset(620, 70), 150, 48, PAL.sky, 14, "GO", 26)
		btn.Activated:Connect(function()
			local st = btn:GetAttribute("State")
			if st == "ready" then
				Net.get("ClaimQuest"):FireServer(q.id)
			elseif st == "go" then
				M.show(gui, false)
				-- GO: pijlen naar waar je de quest doet (TutorialController leest GoalHint), of het wiel open
				local hint = ({ candy = "candy", defeated = "creature", tamed = "creature", brewed = "cauldron" })[q.stat]
				if q.stat == "spins" and spinGui then
					M.show(spinGui, true)
				elseif hint then
					player:SetAttribute("GoalHint", hint)
					player:SetAttribute("GoalHintUntil", os.clock() + 20)
				end
			end
		end)
		questRows[q.id] = { fill = fill, count = count, btn = btn, need = q.need }
	end
end

local function refreshQuests()
	if not quests then
		return
	end
	local today = state.today or {}
	local fresh = today.day == (now() // 86400)
	local ready = false
	for _, q in Config.Quests do
		local r = questRows[q.id]
		local have = if fresh then math.min(today[q.stat] or 0, q.need) else 0
		local claimed = fresh and state.claimedQuests and state.claimedQuests[q.id]
		local st = if claimed then "done" elseif have >= q.need then "ready" else "go"
		ready = ready or st == "ready"
		r.count.Text = have .. "/" .. q.need
		TweenService:Create(r.fill, TweenInfo.new(0.3), { Size = UDim2.fromScale(math.max(have / q.need, 0.05), 1) })
			:Play()
		local grad = r.fill:FindFirstChild("Grad") :: UIGradient?
		if grad then
			grad.Color = if have >= q.need
				then ColorSequence.new(hex("FFE14A"), hex("FFB000"))
				else ColorSequence.new(hex("7DFF6A"), hex("19C93A"))
		end
		r.btn:SetAttribute("State", st)
		local lbl = r.btn:FindFirstChild("Label") :: TextLabel
		if st == "done" then
			lbl.Text = "✓ DONE"
			UiBits.setGloss(r.btn, PAL.lime)
		elseif st == "ready" then
			lbl.Text = "CLAIM"
			UiBits.setGloss(r.btn, PAL.mint)
		else
			lbl.Text = "GO"
			UiBits.setGloss(r.btn, PAL.sky)
		end
	end
	player:SetAttribute("QuestReady", ready)
end

-- ---------- ranglijst ----------
local top: ScreenGui
local topCols: { [string]: { any } } = {}
local topMine: { [string]: TextLabel } = {}

local function buildTop(pg: Instance)
	local gui, win, close = UiBits.window2(pg, "FolkTop", 760, 620, "Top Players", Config.Icons.trophy, true)
	top = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	-- goud, zilver, brons; de rest donker
	local medal = { PAL.sun, { hex("E8EEF5"), hex("AEB9C6") }, { hex("F2A46A"), hex("C8682E") } }
	local heads = { PAL.red2, PAL.violet }
	for c, b in Config.Leaderboards do
		local x = 26 + (c - 1) * 360
		local head =
			UiBits.card(win, "Head" .. c, UDim2.fromOffset(x, 62), UDim2.fromOffset(348, 50), heads[(c - 1) % 2 + 1], 4)
		UiBits.label(head, b.title, 26, UDim2.fromScale(0.5, 0.5), 7)
		local rows = {}
		for i = 1, 10 do
			local y = 122 + (i - 1) * 42
			local row = UiBits.new("Frame", {
				Name = "Row" .. i,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(348, 36),
				BackgroundColor3 = if i <= 3 then hex("FFF6D8") else hex("FFFFFF"),
				ZIndex = 4,
			}, win)
			UiBits.corner(row, 12)
			UiBits.new("UIStroke", { Thickness = 2.5, Color = hex("241A3A") }, row)
			local pal = medal[i] or { hex("4A3F66"), hex("241A3A") }
			local badge = UiBits.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(20, 18),
				Size = UDim2.fromOffset(if i <= 3 then 40 else 32, if i <= 3 then 40 else 32),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 6,
			}, row)
			UiBits.corner(badge, 20)
			UiBits.new("UIGradient", { Color = ColorSequence.new(pal[1], pal[2]), Rotation = 90 }, badge)
			UiBits.new("UIStroke", { Thickness = 3, Color = hex("241A3A") }, badge)
			UiBits.label(badge, tostring(i), if i <= 3 then 22 else 18, UDim2.fromScale(0.5, 0.5), 7)
			local name = UiBits.label(row, "---", 20, UDim2.fromOffset(48, 18), 6, hex("241A3A"))
			name.AnchorPoint = Vector2.new(0, 0.5)
			local st = name:FindFirstChildOfClass("UIStroke")
			if st then
				st.Thickness = 0
			end
			local value =
				UiBits.label(row, "", 20, UDim2.fromOffset(336, 18), 6, if i <= 3 then hex("D9660A") else hex("148A30"))
			value.AnchorPoint = Vector2.new(1, 0.5)
			local vst = value:FindFirstChildOfClass("UIStroke")
			if vst then
				vst.Thickness = 0
			end
			rows[i] = { name = name, value = value }
		end
		topCols[b.id] = rows
		local mine =
			UiBits.card(win, "Mine" .. c, UDim2.fromOffset(x + 44, 548), UDim2.fromOffset(260, 46), PAL.mint, 4)
		topMine[b.id] = UiBits.label(mine, "YOU: -", 24, UDim2.fromScale(0.5, 0.5), 7)
	end
end

-- ---------- settings ----------
local function slider(win: Frame, y: number, title: string, pal: { Color3 }, onChange: (number) -> ())
	UiBits.label(win, title, 30, UDim2.fromOffset(260, y), 6, hex("241A3A")):FindFirstChildOfClass("UIStroke").Color =
		Color3.new(1, 1, 1)
	local track = UiBits.new("Frame", {
		Position = UDim2.fromOffset(40, y + 26),
		Size = UDim2.fromOffset(440, 30),
		BackgroundColor3 = hex("241A3A"),
		ZIndex = 5,
	}, win)
	UiBits.corner(track, 15)
	local fill =
		UiBits.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5 }, track)
	UiBits.corner(fill, 15)
	UiBits.new("UIGradient", { Color = ColorSequence.new(pal[1], pal[2]) }, fill)
	local knob = UiBits.gloss(track, "Knob", UDim2.fromScale(1, 0.5), 46, 46, pal, 23)
	local dragging = false
	local UIS = game:GetService("UserInputService")
	local function setFrac(f: number)
		f = math.clamp(f, 0, 1)
		fill.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.fromScale(f, 0.5)
		onChange(f)
	end
	local function fromX(x: number)
		setFrac((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1))
	end
	knob.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = true
		end
	end)
	track.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromX(io.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(io)
		if
			dragging
			and (io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch)
		then
			fromX(io.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local settingsGui: ScreenGui
local function buildSettings(pg: Instance)
	local Sfx = require(ReplicatedStorage.Shared.Sfx)
	local gui, win, close = UiBits.window2(pg, "FolkSettings2", 520, 400, "Settings", Config.Icons.settings, true)
	settingsGui = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	slider(win, 70, "MUSIC", PAL.lime, function(f)
		Sfx.setVolume("Music", f)
	end)
	slider(win, 170, "SFX", PAL.sky, function(f)
		Sfx.setVolume("Effects", f)
	end)
	local replay = UiBits.gloss(win, "Replay", UDim2.fromOffset(260, 320), 380, 70, PAL.sun, 35, "REPLAY TUTORIAL", 30)
	replay.Activated:Connect(function()
		M.show(gui, false)
		player:SetAttribute("TutorialStep", 1)
	end)
end

-- ---------- playtime-cadeaus (TikTok-tip: beloon spelers tot een uur lang) ----------
local gifts: ScreenGui
local giftCards: { { card: Frame, btn: TextButton, done: TextLabel } } = {}

local function giftText(g: any): string
	if g.candy and (g.spins or g.boost) then
		return "Mega Gift!"
	elseif g.candy then
		return "+" .. Format.short(g.candy) .. " Candy"
	elseif g.spins then
		return "+" .. g.spins .. " Spin" .. (if g.spins > 1 then "s" else "")
	end
	return "2x Candy " .. g.boost // 60 .. "m"
end

local function giftIcon(g: any): string
	if g.candy and (g.spins or g.boost) then
		return Config.Icons.gift
	elseif g.candy then
		return Config.Icons.candy
	elseif g.spins then
		return Config.Icons.spin
	end
	return Config.Icons.potion
end

local function buildGifts(pg: Instance)
	local gui, win, close = UiBits.window2(pg, "FolkGifts", 780, 640, "Playtime Gifts", Config.Icons.gift, true)
	gifts = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	UiBits.label(win, "Play longer, get more gifts!", 28, UDim2.fromOffset(390, 66), 6, Color3.new(1, 1, 1))
	for i, g in Config.Playtime.gifts do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local big = i == #Config.Playtime.gifts
		local card = UiBits.card(
			win,
			"Gift" .. i,
			UDim2.fromOffset(30 + col * 245, 100 + row * 175),
			UDim2.fromOffset(230, 162),
			if big then PAL.purple else PAL.sky,
			4
		)
		UiBits.label(card, g.minutes .. " MIN", 22, UDim2.fromOffset(115, 20), 7)
		UiBits.sticker(card, giftIcon(g), if big then 70 else 58, UDim2.fromOffset(52, 78), 6)
		UiBits.label(card, giftText(g), 20, UDim2.fromOffset(150, 70), 7)
		local btn = UiBits.gloss(card, "Claim", UDim2.fromOffset(115, 130), 200, 42, PAL.sky, 14, "", 24)
		local idx = i
		btn.Activated:Connect(function()
			Net.get("ClaimPlaytime"):FireServer(idx)
		end)
		local done = UiBits.label(card, "✓", 70, UDim2.fromOffset(52, 78), 9, hex("8CFF00"))
		done.Visible = false
		giftCards[i] = { card = card, btn = btn, done = done }
	end
end

-- elke halve seconde: tijden, CLAIM-knoppen, badge en HUD-teller bijwerken
local function refreshGifts()
	local start = player:GetAttribute("PlaytimeStart") :: number?
	if not start or not gifts then
		return
	end
	local claimed = {}
	for n in string.gmatch((player:GetAttribute("GiftsClaimed") :: string?) or "", "%d+") do
		claimed[tonumber(n) :: number] = true
	end
	local played = workspace:GetServerTimeNow() - start
	local ready, nextLeft = false, math.huge
	for i, g in Config.Playtime.gifts do
		local c = giftCards[i]
		local left = g.minutes * 60 - played
		local lbl = c.btn:FindFirstChild("Label", true) :: TextLabel?
		c.done.Visible = claimed[i] == true
		c.btn.Visible = not claimed[i]
		if claimed[i] then
			UiBits.setCardColor(c.card, PAL.mint)
		elseif left <= 0 then
			ready = true
			UiBits.setCardColor(c.card, PAL.sun)
			UiBits.setGloss(c.btn, PAL.mint)
			if lbl then
				lbl.Text = "CLAIM!"
			end
		else
			nextLeft = math.min(nextLeft, left)
			UiBits.setGloss(c.btn, PAL.sky)
			if lbl then
				lbl.Text = string.format("%d:%02d", left // 60, math.floor(left % 60))
			end
		end
	end
	player:SetAttribute("GiftReady", ready)
	player:SetAttribute(
		"GiftTimer",
		if ready
			then "Claim!"
			elseif nextLeft < math.huge then string.format("%d:%02d", nextLeft // 60, math.floor(nextLeft % 60))
			else "Gifts"
	)
end

-- andere controllers (event) tonen dezelfde beloningskaart
function RewardsController.showCard(info: any)
	burst(info)
end

function RewardsController.init()
	local pg = player:WaitForChild("PlayerGui")
	overlay = UiBits.new(
		"ScreenGui",
		{ Name = "RewardFx", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60 },
		pg
	)
	buildDaily(pg)
	buildSpin(pg)
	buildCodes(pg)
	buildTop(pg)
	buildQuests(pg)
	buildSettings(pg)
	buildGifts(pg)
	task.spawn(function()
		while true do
			refreshGifts()
			task.wait(0.5)
		end
	end)

	-- in het gedeelde open/dicht-systeem van de HUD zetten
	local ui = require(script.Parent.UiController) :: any
	local waited = 0
	while not ui.register and waited < 10 do -- UiController start tegelijk; wacht tot hij klaar is
		waited += task.wait(0.1)
	end
	for name, g in
		{
			FolkDaily = daily,
			FolkSpin = spinGui,
			FolkCodes = codes,
			FolkQuests = quests,
			FolkTop = top,
			FolkSettings = settingsGui,
			FolkGifts = gifts,
		}
	do
		ui.register(name, g)
	end
	top:GetPropertyChangedSignal("Enabled"):Connect(function()
		if top.Enabled then
			Net.get("RequestLeaderboard"):FireServer()
		end
	end)

	Net.get("StateSync").OnClientEvent:Connect(function(s: any)
		state = s
		if s.serverTime then
			clockOffset = s.serverTime - os.time()
		end
		refreshDaily()
		refreshSpin()
		refreshQuests()
	end)
	Net.get("SpinResult").OnClientEvent:Connect(function(index: number, text: string, kind: string?)
		task.spawn(playSpin, index, text, kind)
	end)
	Net.get("RewardBurst").OnClientEvent:Connect(burst)
	Net.get("Notify").OnClientEvent:Connect(toast)
	Net.get("CodeResult").OnClientEvent:Connect(function(ok: boolean, text: string)
		codeResult.Text = text
		codeResult.TextColor3 = if ok then hex("8CFF00") else hex("FF5A3C")
		if ok then
			burst({ title = "CODE!", items = { text } })
		end
	end)
	Net.get("LeaderboardData").OnClientEvent:Connect(function(cache: any, mine: any)
		for _, b in Config.Leaderboards do
			local list = cache[b.id] or {}
			for i, r in topCols[b.id] do
				local e = list[i]
				r.name.Text = if e then e.name else "---"
				r.value.Text = if e then Format.short(e.value) else ""
			end
			topMine[b.id].Text = "YOU: " .. Format.short(mine and mine[b.id] or 0)
		end
	end)
	-- tellers (daily/spin-tijd) elke seconde bijwerken
	task.spawn(function()
		while true do
			task.wait(1)
			refreshDaily()
			refreshSpin()
		end
	end)
	Net.get("StateRequest"):FireServer()
end

return RewardsController
