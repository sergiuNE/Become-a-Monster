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

local function burst(info: any)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.42)
	holder.Size = UDim2.fromOffset(420, 300)
	holder.ZIndex = 30
	holder.Parent = overlay
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = holder
	local rays = Instance.new("ImageLabel")
	rays.BackgroundTransparency = 1
	rays.Image = M.ART.rays
	rays.ImageColor3 = hex("FFE600")
	rays.ImageTransparency = 0.2
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromOffset(210, 120)
	rays.Size = UDim2.fromOffset(420, 420)
	rays.ZIndex = 30
	rays.Parent = holder
	UiBits.sticker(holder, Config.Icons.gift, 150, UDim2.fromOffset(210, 115), 31)
	UiBits.label(holder, info.title or "REWARD!", 54, UDim2.fromOffset(210, -10), 33, hex("FFE600"))
	for i, line in info.items or {} do
		UiBits.label(holder, line, 30, UDim2.fromOffset(210, 210 + (i - 1) * 38), 33, Color3.new(1, 1, 1))
	end
	TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(rays, TweenInfo.new(3, Enum.EasingStyle.Linear), { Rotation = 120 }):Play()
	task.delay(2.6, function()
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
			:Play()
		task.wait(0.3)
		holder:Destroy()
	end)
end

-- ---------- daily ----------
local daily: ScreenGui
local dayCards: { Frame } = {}
local dailyBtn: TextButton

local function buildDaily(pg: Instance)
	local gui, win, close = UiBits.window(pg, "FolkDaily", 900, 360, "Daily Gifts", Config.Icons.gift)
	daily = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	for i, day in Config.Daily.days do
		local x = 22 + (i - 1) * 124
		local big = i == #Config.Daily.days
		local card = UiBits.card(
			win,
			"Day" .. i,
			UDim2.fromOffset(x, 50),
			UDim2.fromOffset(112, 200),
			if big then PAL.purple else PAL.blue,
			3
		)
		UiBits.label(card, "Day " .. i, 24, UDim2.fromOffset(56, 22), 6)
		UiBits.sticker(card, Config.Icons.gift, if big then 84 else 70, UDim2.fromOffset(56, 92), 5)
		local reward = "+" .. day.candy
		UiBits.label(card, reward, 22, UDim2.fromOffset(56, 148), 6, hex("FFE600"))
		if day.spins or day.boost then
			UiBits.label(
				card,
				(if day.spins then "+" .. day.spins .. " SPIN " else "") .. (if day.boost then "2X" else ""),
				16,
				UDim2.fromOffset(56, 174),
				6
			)
		end
		local check = UiBits.label(card, "✓", 70, UDim2.fromOffset(56, 92), 8, hex("8CFF00"))
		check.Name = "Check"
		check.Visible = false
		dayCards[i] = card
	end
	dailyBtn = UiBits.button(win, "Claim", UDim2.fromOffset(450, 305), 300, 64, PAL.lime, nil, "CLAIM!", 34)
	dailyBtn.Activated:Connect(function()
		Net.get("ClaimDaily"):FireServer()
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
		streak = 0 -- reeks begint opnieuw
	end
	for i, card in dayCards do
		local done = i <= streak and not (ok and nextDay == 1)
		local today = ok and i == nextDay
		local pal = if today then PAL.gold elseif done then PAL.green elseif i == #C.days then PAL.purple else PAL.blue
		UiBits.setCardColor(card, pal)
		card.Check.Visible = done
	end
	if ok then
		dailyBtn.Label.Text = "CLAIM DAY " .. nextDay .. "!"
		UiBits.setButtonColor(dailyBtn, PAL.lime)
	else
		dailyBtn.Label.Text = "NEXT IN " .. fmtTime(left)
		UiBits.setButtonColor(dailyBtn, PAL.blue)
	end
	player:SetAttribute("DailyReady", ok)
end

-- ---------- draairad (mockup v2/spin.webp) ----------
local spinGui: ScreenGui
local wheel: ImageLabel
local wheelLabels: { TextLabel } = {}
local lights: { Frame } = {}
local spinBtn: TextButton
local superBtn: TextButton
local freeInfo: TextLabel
local oddsText: TextLabel
local spinning = false

local function setWheel(kind: string)
	local segs = if kind == "super" then Config.SuperSpin.segments else Config.Spin.segments
	wheel.Image = if kind == "super" then Config.Icons.superWheel else Config.Icons.wheel
	for i, l in wheelLabels do
		l.Text = segs[i] and segs[i].label or ""
		l.TextSize = if #l.Text > 6 then 22 else 30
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
		local l = UiBits.label(wheel, "", 30, UDim2.new(0.5, math.sin(a) * R * 0.66, 0.5, -math.cos(a) * R * 0.66), 7)
		l.Rotation = (i - 1) * 360 / n
		wheelLabels[i] = l
	end
	-- rode naaf en pijl
	local hub = UiBits.gloss(win, "Hub", UDim2.fromOffset(cx, cy), 78, 78, PAL.red2, 39)
	hub.Active = false
	hub.AutoButtonColor = false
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
		"SUPER  R$ " .. Config.SuperSpin.robux,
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
	oddsText = UiBits.label(win, "SUPER ODDS: " .. table.concat(parts, " | "), 13, UDim2.fromOffset(320, 682), 6)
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
		if not spinning then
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
	local kind, left =
		Rewards.spinSource(state.lastFreeSpin or 0, state.extraSpins or 0, now(), Config.Spin.freeCooldown)
	local extra = state.extraSpins or 0
	local lbl = spinBtn:FindFirstChild("Label") :: TextLabel
	if kind == "free" then
		lbl.Text = "FREE SPIN!"
		freeInfo.Text = if extra > 0 then ("+%d EXTRA SPINS"):format(extra) else ""
		UiBits.setGloss(spinBtn, PAL.sun)
	elseif kind == "extra" then
		lbl.Text = "SPIN! (x" .. extra .. ")"
		freeInfo.Text = "FREE IN " .. fmtTime(left)
		UiBits.setGloss(spinBtn, PAL.sun)
	else
		lbl.Text = "NO SPINS"
		freeInfo.Text = "FREE IN " .. fmtTime(left)
		UiBits.setGloss(spinBtn, PAL.sky)
	end
	local blocked = player:GetAttribute("PaidSpinsBlocked") == true
	superBtn.Visible = not blocked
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
	tw:Play()
	tw.Completed:Wait()
	spinning = false
	burst({ title = if kind == "super" then "SUPER WIN!" else "YOU WON!", items = { text } })
	refreshSpin()
end

-- ---------- codes ----------
local codes: ScreenGui
local codeResult: TextLabel

local function buildCodes(pg: Instance)
	local gui, win, close = UiBits.window(pg, "FolkCodes", 560, 280, "Codes", Config.Icons.codes)
	codes = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	local boxBack = UiBits.new("Frame", {
		Position = UDim2.fromOffset(30, 60),
		Size = UDim2.fromOffset(500, 70),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
	}, win)
	UiBits.corner(boxBack, 14)
	UiBits.outline(boxBack)
	local box = UiBits.new("TextBox", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		FontFace = UiBits.FONT,
		TextSize = 32,
		PlaceholderText = "ENTER CODE",
		PlaceholderColor3 = hex("9A9A9A"),
		Text = "",
		TextColor3 = hex("1A1A1A"),
		ClearTextOnFocus = false,
		ZIndex = 4,
	}, boxBack)
	codeResult = UiBits.label(win, "", 22, UDim2.fromOffset(280, 150), 5)
	local btn = UiBits.button(win, "Redeem", UDim2.fromOffset(280, 215), 280, 62, PAL.lime, nil, "REDEEM", 32)
	btn.Activated:Connect(function()
		if #box.Text > 0 then
			Net.get("RedeemCode"):FireServer(box.Text)
		end
	end)
end

-- ---------- quests (kit) ----------
local quests: ScreenGui

local function questCfg(): any
	local list = {}
	local cols = { M.COLOR.crimson, M.COLOR.blue, M.COLOR.pink, M.COLOR.green, M.COLOR.gold }
	for i, q in Config.Quests do
		table.insert(list, {
			id = q.id,
			title = q.title,
			desc = q.desc,
			have = 0,
			need = q.need,
			reward = "+" .. q.candy,
			color = cols[(i - 1) % #cols + 1],
			icon = if q.stat == "defeated" then M.ART.sword else Config.Icons.candy,
		})
	end
	return {
		name = "FolkQuests",
		title = "Quests",
		icon = Config.Icons.quests,
		sections = {
			{
				name = "Daily",
				timer = "NEW QUESTS EVERY DAY",
				icon = Config.Icons.quests,
				color = M.COLOR.green,
				quests = list,
			},
		},
	}
end

local function refreshQuests()
	if not quests then
		return
	end
	local today = state.today or {}
	local fresh = today.day == (now() // 86400)
	local ready = false
	for _, q in Config.Quests do
		local have = if fresh then math.min(today[q.stat] or 0, q.need) else 0
		local claimed = fresh and state.claimedQuests and state.claimedQuests[q.id]
		local st = if claimed then "done" elseif have >= q.need then "ready" else "go"
		if st == "ready" then
			ready = true
		end
		pcall(M.setQuest, quests, q.id, have, q.need, st)
	end
	player:SetAttribute("QuestReady", ready)
end

-- ---------- ranglijst ----------
local top: ScreenGui
local topCols: { [string]: { TextLabel } } = {}
local topMine: { [string]: TextLabel } = {}

local function buildTop(pg: Instance)
	local gui, win, close = UiBits.window(pg, "FolkTop", 760, 560, "Top", Config.Icons.trophy)
	top = gui
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	for c, b in Config.Leaderboards do
		local x = 20 + (c - 1) * 370
		local card = UiBits.card(
			win,
			"Board" .. b.id,
			UDim2.fromOffset(x, 50),
			UDim2.fromOffset(350, 490),
			if c == 1 then PAL.pink else PAL.blue,
			3
		)
		UiBits.label(card, b.title, 28, UDim2.fromOffset(175, 26), 6, hex("FFE600"))
		local rows = {}
		for i = 1, 10 do
			local l = UiBits.label(card, i .. ".  ---", 20, UDim2.fromOffset(20, 56 + i * 36), 6)
			l.AnchorPoint = Vector2.new(0, 0.5)
			rows[i] = l
		end
		topCols[b.id] = rows
		topMine[b.id] = UiBits.label(card, "YOU: -", 22, UDim2.fromOffset(175, 462), 6, hex("8CFF00"))
	end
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
	quests = M.quests(pg, questCfg())
	quests.Enabled = false
	M.live(quests, {
		go = function()
			M.show(quests, false)
		end,
		claim = function(id: string)
			Net.get("ClaimQuest"):FireServer(id)
		end,
	})

	-- in het gedeelde open/dicht-systeem van de HUD zetten
	local ui = require(script.Parent.UiController) :: any
	local waited = 0
	while not ui.register and waited < 10 do -- UiController start tegelijk; wacht tot hij klaar is
		waited += task.wait(0.1)
	end
	for name, g in { FolkDaily = daily, FolkSpin = spinGui, FolkCodes = codes, FolkQuests = quests, FolkTop = top } do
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
			for i, l in topCols[b.id] do
				local e = list[i]
				l.Text = if e then (i .. ".  " .. e.name .. "   " .. tostring(e.value)) else (i .. ".  ---")
			end
			topMine[b.id].Text = "YOU: " .. tostring(mine and mine[b.id] or 0)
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
