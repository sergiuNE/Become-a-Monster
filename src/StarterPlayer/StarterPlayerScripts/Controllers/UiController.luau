--!strict
-- Shop en Monster Book, naar de mockups (assets/ui/mockups/v2/shop.webp en monster-book.webp).
--   FolkShop : tabbladen Swords / Potions / Passes. Zwaarden: 4 snoep-zwaarden en 4 premium (Robux).
--              Knop = prijs, EQUIP of EQUIPPED. De server beslist (BuySword / BuyRobuxSword).
--   FolkIndex: zonekaarten links (met x/9), rarity-raster in het midden, grote preview rechts met EQUIP.
-- Ook het open/dicht-systeem van alle schermen (register/toggle), één scherm tegelijk.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local M = require(ReplicatedStorage:WaitForChild("FolkStudUI")) :: any
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local PAL = UiBits.PAL
local player = Players.LocalPlayer
local UiController = {}

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local hex = Color3.fromHex
local INK = hex("241A3A")

local RARITY_ORDER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
local RARITY_PAL = {
	Common = PAL.mint,
	Uncommon = PAL.lime,
	Rare = PAL.sky,
	Epic = PAL.violet,
	Legendary = PAL.sun,
	Mythic = PAL.red2,
}
local ZONE_PAL = {
	PumpkinTown = PAL.tangerine,
	CrystalCaves = PAL.violet,
	SunnyDunes = PAL.sun,
	FrostyPeaks = PAL.sky,
	LavaLand = PAL.red2,
	CandyCastle = { hex("FF8AD8"), hex("FF3FB4"), hex("A8106E") },
}

local state: any = { owned = {}, swords = { WoodenSword = true }, candy = 0 }

-- "PumpkinKing" -> "Pumpkin King"
local function pretty(id: string): string
	return (string.gsub(id, "(%l)(%u)", "%1 %2"))
end

local function fmt(n: number): string
	if n >= 1e6 then
		return (string.gsub(("%.1fM"):format(n / 1e6), "%.0M", "M"))
	elseif n >= 1e3 then
		return (string.gsub(("%.1fK"):format(n / 1e3), "%.0K", "K"))
	end
	return tostring(n)
end

local function palOf(c: Color3): { Color3 }
	return { c:Lerp(WHITE, 0.3), c, c:Lerp(BLACK, 0.55) }
end

-- ---------- beweging: stralen draaien, art zweeft (alleen als het scherm open is) ----------
local movers: { { obj: GuiObject, gui: ScreenGui, kind: string, base: UDim2, phase: number } } = {}

local function addMover(obj: GuiObject, gui: ScreenGui, kind: string)
	table.insert(movers, { obj = obj, gui = gui, kind = kind, base = obj.Position, phase = #movers * 0.7 })
end

local function rays(parent: Instance, gui: ScreenGui, pos: UDim2, size: number, z: number, color: Color3?)
	local r = UiBits.new("ImageLabel", {
		Name = "Rays",
		BackgroundTransparency = 1,
		Image = M.ART.rays,
		ImageColor3 = color or WHITE,
		ImageTransparency = 0.3,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(size, size),
		ZIndex = z,
	}, parent)
	addMover(r, gui, "spin")
	return r
end

-- kaarten ploppen één na één binnen als het scherm opent
local function cascade(gui: ScreenGui, items: { GuiObject })
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not gui.Enabled then
			return
		end
		for i, it in items do
			local sc = it:FindFirstChild("In") :: UIScale?
			if sc and it.Visible then
				-- kort en snel: alles staat er binnen ~0,4 s (langer voelde als flikkeren)
				sc.Scale = 0.7
				task.delay(math.min(0.015 * i, 0.2), function()
					TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				end)
			end
		end
	end)
end

-- gloss-knop: icoon tonen/verbergen en de tekst mee centreren
local function setBtn(b: TextButton, text: string, pal: { Color3 }, showIcon: boolean)
	local lbl = b:FindFirstChild("Label") :: TextLabel?
	local icon = b:FindFirstChild("Icon") :: Frame?
	if lbl then
		lbl.Text = text
		local base = lbl:GetAttribute("BaseX") :: number?
		if not base then
			base = lbl.Position.X.Offset
			lbl:SetAttribute("BaseX", base)
		end
		local x = if showIcon and icon then base :: number else b.Size.X.Offset / 2
		lbl.Position = UDim2.new(0, x, lbl.Position.Y.Scale, lbl.Position.Y.Offset)
	end
	if icon then
		icon.Visible = showIcon
	end
	UiBits.setGloss(b, pal)
end

-- ======================================================================
-- SHOP
-- ======================================================================
local shop: ScreenGui
local swordBtns: { [string]: TextButton } = {}
local pages: { [string]: Frame } = {}
local tabs: { [string]: TextButton } = {}

local function showPage(name: string)
	for k, p in pages do
		p.Visible = k == name
	end
	for k, t in tabs do
		TweenService:Create(t, TweenInfo.new(0.18, Enum.EasingStyle.Back), {
			Position = UDim2.fromOffset(if k == name then 1094 else 1102, t.Position.Y.Offset),
		}):Play()
		local sc = t:FindFirstChild("Pop") :: UIScale?
		if sc then
			sc.Scale = if k == name then 1.06 else 0.94
		end
	end
	-- ook bij wisselen ploppen de kaarten opnieuw
	local p = pages[name]
	if p then
		local i = 0
		for _, c in p:GetChildren() do
			local sc = c:FindFirstChild("In") :: UIScale?
			if sc then
				i += 1
				sc.Scale = 0.7
				task.delay(math.min(0.015 * i, 0.2), function()
					TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				end)
			end
		end
	end
end

local function glint(card: Frame)
	local st = card:FindFirstChild("Outline") :: UIStroke?
	if not st then
		st = card:FindFirstChildOfClass("UIStroke")
	end
	if not st then
		return
	end
	local stroke = st :: UIStroke
	task.spawn(function()
		while card.Parent do
			if shop.Enabled then
				TweenService:Create(stroke, TweenInfo.new(0.5), { Color = hex("FFE14A"), Thickness = 6 }):Play()
				task.wait(0.55)
				TweenService:Create(stroke, TweenInfo.new(0.5), { Color = BLACK, Thickness = 4 }):Play()
				task.wait(1.6)
			else
				task.wait(0.5)
			end
		end
	end)
end

local function swordCard(page: Frame, s: any, cx: number, cy: number): Frame
	local card = UiBits.card(page, s.id, UDim2.fromOffset(cx, cy), UDim2.fromOffset(232, 252), palOf(s.color), 4)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	UiBits.new("UIScale", { Name = "In" }, card)
	rays(card, shop, UDim2.fromOffset(116, 110), 230, 5, WHITE)
	UiBits.label(card, string.upper(s.name), 22, UDim2.fromOffset(116, 24), 8)
	local art =
		UiBits.sticker(card, Config.SwordModels.icon[s.id] or Config.Icons.shop, 150, UDim2.fromOffset(116, 108), 6)
	for _, img in art:GetChildren() do
		(img :: ImageLabel).Rotation = 35
	end
	addMover(art, shop, "bob")
	UiBits.label(card, "DAMAGE: x" .. s.damage, 22, UDim2.fromOffset(116, 186), 8)
	local btn =
		UiBits.gloss(card, "Buy", UDim2.fromOffset(116, 222), 196, 50, PAL.mint, 16, "-", 28, Config.Icons.candy, 40)
	btn.Activated:Connect(function()
		if s.robux and not state.swords[s.id] then
			Net.get("BuyRobuxSword"):FireServer(s.id)
		else
			Net.get("BuySword"):FireServer(s.id)
		end
	end)
	swordBtns[s.id] = btn
	if s.id == "FrostFang" then
		glint(card)
	end
	return card
end

local function buildShop(pg: Instance)
	local gui, win = UiBits.window2(pg, "FolkShop", 1210, 650, "Shop", Config.SwordModels.icon.CandyCane)
	shop = gui
	local close = gui:FindFirstChild("Close", true) :: TextButton
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	local cards: { GuiObject } = {}

	-- Swords
	local sw = UiBits.new("Frame", { Name = "Swords", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, win)
	pages.Swords = sw
	local candyI, robuxI = 0, 0
	for _, s in Config.Swords do
		local row, col
		if s.robux then
			robuxI += 1
			row, col = 2, robuxI
		else
			candyI += 1
			row, col = 1, candyI
		end
		if col <= 4 then
			table.insert(cards, swordCard(sw, s, 24 + 116 + (col - 1) * 252, if row == 1 then 190 else 520))
		end
	end
	local banner = UiBits.card(sw, "Premium", UDim2.fromOffset(510, 355), UDim2.fromOffset(340, 42), PAL.sun, 6)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	UiBits.label(banner, "PREMIUM SWORDS  R$", 24, UDim2.fromOffset(170, 19), 8)

	-- Potions (brouwen gebeurt in de Potion Lab)
	local po = UiBits.new(
		"Frame",
		{ Name = "Potions", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false },
		win
	)
	pages.Potions = po
	for i, z in Config.Zones do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local card = UiBits.card(
			po,
			"P" .. z.id,
			UDim2.fromOffset(24 + 160 + col * 336, 172 + row * 308),
			UDim2.fromOffset(318, 288),
			ZONE_PAL[z.id] or PAL.sky,
			4
		)
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		UiBits.new("UIScale", { Name = "In" }, card)
		rays(card, shop, UDim2.fromOffset(159, 120), 230, 5, WHITE)
		UiBits.label(card, string.upper(pretty(z.potion)), 24, UDim2.fromOffset(159, 26), 8)
		local art = UiBits.sticker(card, Config.Icons.potion, 130, UDim2.fromOffset(159, 118), 6)
		addMover(art, shop, "bob")
		UiBits.label(card, pretty(z.id), 20, UDim2.fromOffset(159, 192), 8)
		local btn = UiBits.gloss(
			card,
			"Go",
			UDim2.fromOffset(159, 246),
			250,
			52,
			PAL.mint,
			16,
			"GO BREW!",
			24,
			Config.Icons.candy,
			38
		)
		-- brouwen gebeurt bij de ketel van dat eiland: GO brengt je erheen (vriend-feedback)
		local function have(): boolean
			return z.id == "PumpkinTown" or player:GetAttribute("Zone_" .. z.id) == true
		end
		local function refreshBtn()
			setBtn(
				btn,
				if have() then fmt(z.potionPrice) .. "  GO BREW!" else "LOCKED",
				if have() then PAL.mint else PAL.violet,
				have()
			)
		end
		refreshBtn()
		player:GetAttributeChangedSignal("Zone_" .. z.id):Connect(refreshBtn)
		btn.Activated:Connect(function()
			if have() then
				Net.get("GoTo"):FireServer("cauldron", z.id)
				M.show(gui, false)
			end
		end)
		table.insert(cards, card)
	end

	-- Passes
	local pa = UiBits.new(
		"Frame",
		{ Name = "Passes", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false },
		win
	)
	pages.Passes = pa
	-- 6 kaarten: Super Spin, de 4 Robux-passes en de Lucky Potion
	local passCards = {
		{
			key = "SuperSpin",
			name = "LUCKY SPIN",
			desc = "Epic swords and monsters!",
			icon = Config.Icons.superWheel,
			pal = PAL.violet,
			robux = Config.SuperSpin.robux,
		},
	}
	for _, ps in Config.Passes do
		table.insert(passCards, {
			key = ps.id,
			name = string.upper(ps.name),
			desc = ps.desc,
			icon = Config.Icons.boosts[ps.id],
			pal = ({
				DoubleCandy = PAL.red2,
				DoubleSpeed = PAL.sky,
				DoublePower = PAL.tangerine,
				CandyMagnet = PAL.mint,
			})[ps.id] or PAL.sky,
			robux = ps.robux,
			pass = ps,
		})
	end
	table.insert(passCards, {
		key = "LuckyPotion",
		name = "LUCKY BOOST",
		desc = "Next brew rolls 3 times!",
		icon = Config.Icons.boosts.LuckyPotion,
		pal = PAL.lime,
		robux = Config.LuckyPotion.robux,
	})
	-- Mag de Lucky Boost niet (betaalde kans), dan staat op dezelfde plek een vaste Robux-aankoop: de grid blijft 3 x 2
	for _, sw in Config.Swords do
		if sw.id == "FrostFang" then
			table.insert(passCards, {
				key = "FrostFang",
				name = string.upper(sw.name),
				desc = "Sword with x" .. sw.damage .. " damage!",
				icon = Config.SwordModels.icon[sw.id],
				pal = PAL.sky,
				robux = sw.robux,
				slot = #passCards, -- de plek van de Lucky Boost
			})
		end
	end
	for i, pc in passCards do
		local n = (pc :: any).slot or i
		local col, row = (n - 1) % 3, (n - 1) // 3
		local card = UiBits.card(
			pa,
			"P" .. pc.key,
			UDim2.fromOffset(24 + 160 + col * 336, 172 + row * 308),
			UDim2.fromOffset(318, 288),
			pc.pal,
			4
		)
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		UiBits.new("UIScale", { Name = "In" }, card)
		rays(card, shop, UDim2.fromOffset(159, 112), 230, 5, hex("FFE14A"))
		UiBits.label(card, pc.name, 26, UDim2.fromOffset(159, 26), 8)
		local art = UiBits.sticker(card, pc.icon, 128, UDim2.fromOffset(159, 112), 6)
		addMover(art, shop, if pc.key == "SuperSpin" then "slowspin" else "bob")
		UiBits.label(card, pc.desc, 18, UDim2.fromOffset(159, 192), 8)
		local btn = UiBits.gloss(card, "Buy", UDim2.fromOffset(159, 246), 250, 52, PAL.mint, 16, "R$ " .. pc.robux, 26)
		btn.Activated:Connect(function()
			if pc.key == "SuperSpin" then
				UiController.toggle("FolkSpin")
			elseif pc.key == "LuckyPotion" then
				Net.get("BuyLuckyPotion"):FireServer()
			elseif pc.key == "FrostFang" then
				Net.get(if state.swords.FrostFang then "BuySword" else "BuyRobuxSword"):FireServer("FrostFang")
			elseif pc.pass then
				if player:GetAttribute("Pass_" .. pc.pass.id) then
					return
				end
				if pc.pass.gamePassId > 0 then
					game:GetService("MarketplaceService"):PromptGamePassPurchase(player, pc.pass.gamePassId)
				else
					setBtn(btn, "SOON!", PAL.violet, false)
					task.delay(1.5, function()
						setBtn(btn, "R$ " .. pc.robux, PAL.mint, false)
					end)
				end
			end
		end)
		-- bezit tonen: "OWNED" in plaats van de prijs; Lucky Potion toont hoeveel je er hebt
		local function refreshOwned()
			if pc.pass then
				if player:GetAttribute("Pass_" .. pc.pass.id) then
					setBtn(btn, "OWNED", PAL.sun, false)
				end
			elseif pc.key == "LuckyPotion" then
				local n = (player:GetAttribute("LuckyBrews") :: number?) or 0
				setBtn(btn, "R$ " .. pc.robux .. (if n > 0 then "  (" .. n .. ")" else ""), PAL.mint, false)
			elseif pc.key == "SuperSpin" then
				setBtn(btn, "OPEN WHEEL", PAL.sun, false)
			end
		end
		if pc.pass then
			player:GetAttributeChangedSignal("Pass_" .. pc.pass.id):Connect(refreshOwned)
		elseif pc.key == "LuckyPotion" then
			player:GetAttributeChangedSignal("LuckyBrews"):Connect(refreshOwned)
		end
		refreshOwned()
		if pc.key == "FrostFang" then
			local function apply()
				card.Visible = player:GetAttribute("PaidSpinsBlocked") ~= false
				setBtn(
					btn,
					if state.swords.FrostFang then "OWNED" else "R$ " .. pc.robux,
					if state.swords.FrostFang then PAL.sun else PAL.mint,
					false
				)
			end
			player:GetAttributeChangedSignal("PaidSpinsBlocked"):Connect(apply)
			Net.get("StateSync").OnClientEvent:Connect(function()
				task.defer(apply) -- na de handler die state bijwerkt
			end)
			apply()
		elseif pc.key == "LuckyPotion" then
			-- betaalde kans: niet tonen voor accounts waar dat niet mag (de server weigert het ook)
			local function applyBlocked()
				card.Visible = player:GetAttribute("PaidSpinsBlocked") == false
			end
			player:GetAttributeChangedSignal("PaidSpinsBlocked"):Connect(applyBlocked)
			applyBlocked()
		end
		table.insert(cards, card)
	end

	-- tabs rechts
	local tabDefs = {
		{ "Swords", PAL.sky, Config.SwordModels.icon.StarBlade },
		{ "Potions", PAL.violet, Config.Icons.potion },
		{ "Passes", PAL.sun, Config.Icons.gift },
	}
	for i, t in tabDefs do
		local b = UiBits.gloss(
			win,
			"Tab" .. t[1],
			UDim2.fromOffset(1102, 70 + (i - 1) * 150),
			150,
			130,
			t[2],
			22,
			string.upper(t[1]),
			22,
			t[3],
			70
		)
		local lbl = b:FindFirstChild("Label") :: TextLabel?
		local icon = b:FindFirstChild("Icon") :: Frame?
		if lbl then
			lbl.Position = UDim2.fromOffset(75, 100)
		end
		if icon then
			icon.Position = UDim2.fromOffset(75, 50)
		end
		b.Activated:Connect(function()
			showPage(t[1])
		end)
		tabs[t[1]] = b
	end
	cascade(gui, cards)
	showPage("Swords")
	-- bij openen: de pagina die de knop vroeg (Shop = snoep, R$ Store = Passes), daarna weer Swords
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then
			local want = player:GetAttribute("ShopPage") :: string?
			showPage(if want and pages[want] then want else "Swords")
			player:SetAttribute("ShopPage", nil)
		end
	end)
end

local function refreshShop()
	if not shop then
		return
	end
	for _, s in Config.Swords do
		local b = swordBtns[s.id]
		if b then
			if state.sword == s.id then
				setBtn(b, "EQUIPPED", PAL.sun, false)
			elseif state.swords[s.id] then
				setBtn(b, "EQUIP", PAL.sky, false)
			elseif s.robux then
				setBtn(b, "R$ " .. s.robux, PAL.mint, false)
			else
				setBtn(b, fmt(s.price or 0), PAL.mint, true)
			end
		end
	end
end

-- ======================================================================
-- MONSTER BOOK
-- ======================================================================
local book: ScreenGui
local zoneCards: { [string]: any } = {}
local tiles: { any } = {}
local grid: ScrollingFrame
local pv: any = {}
local selZone = "PumpkinTown"
local selMon: string? = nil

local function zoneMonsters(zid: string): { string }
	local list = {}
	for name, def in Config.Monsters do
		if def.zone == zid then
			table.insert(list, name)
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = RARITY_ORDER[Config.Monsters[a].rarity] or 9, RARITY_ORDER[Config.Monsters[b].rarity] or 9
		return if ra == rb then a < b else ra < rb
	end)
	return list
end

local function found(name: string): boolean
	return (state.owned[name] or 0) > 0
end

local function setArt(sticker: Frame, image: string, black: boolean)
	for _, img in sticker:GetChildren() do
		local il = img :: ImageLabel
		il.Image = image
		if il.Name == "Art" then
			il.ImageColor3 = if black then hex("15101F") else WHITE
		end
	end
end

local function bonusOf(name: string): number
	local def = Config.Monsters[name]
	local rb, zb = 1, 1
	for _, r in Config.Rarities do
		if r.id == def.rarity then
			rb = r.bonus
		end
	end
	for _, z in Config.Zones do
		if z.id == def.zone then
			zb = z.bonus
		end
	end
	return rb * zb
end

local function refreshPreview()
	local name = selMon
	if not name or not Config.Monsters[name] then
		return
	end
	local def = Config.Monsters[name]
	local have = found(name)
	UiBits.setCardColor(pv.card, RARITY_PAL[def.rarity] or PAL.mint)
	setArt(pv.art, Config.Icons.portraits[name] or Config.Icons.book, not have)
	pv.q.Visible = not have and Config.Icons.portraits[name] == nil
	pv.art.Visible = have or Config.Icons.portraits[name] ~= nil
	pv.name.Text = if have then string.upper(pretty(name)) else "???"
	pv.rarity.Text = string.upper(def.rarity)
	pv.power.Text = "POWER: " .. if have then pretty(def.power) else "???"
	pv.bonus.Text = "CANDY: x" .. bonusOf(name)
	if state.equipped == name then
		setBtn(pv.btn, "EQUIPPED", PAL.sun, false)
	elseif have then
		setBtn(pv.btn, "EQUIP", PAL.sky, false)
	else
		setBtn(pv.btn, "NOT FOUND", PAL.violet, false)
	end
end

local function refreshBook()
	if not book then
		return
	end
	for _, z in Config.Zones do
		local zc = zoneCards[z.id]
		local list = zoneMonsters(z.id)
		local n = 0
		for _, name in list do
			if found(name) then
				n += 1
			end
		end
		zc.count.Text = n .. "/" .. #list
		zc.fill.Size = UDim2.fromScale(math.max(n / math.max(#list, 1), 0.04), 1)
		local sc = zc.btn:FindFirstChild("Pop") :: UIScale?
		if sc then
			sc.Scale = if z.id == selZone then 1.04 else 1
		end
		zc.sel.Enabled = z.id == selZone
	end
	local list = zoneMonsters(selZone)
	for i, t in tiles do
		local name = list[i]
		t.frame.Visible = name ~= nil
		if name then
			local def = Config.Monsters[name]
			local have = found(name)
			t.name = name
			UiBits.setCardColor(t.frame, RARITY_PAL[def.rarity] or PAL.mint)
			local portrait = Config.Icons.portraits[name]
			setArt(t.art, portrait or Config.Icons.book, not have)
			t.art.Visible = have or portrait ~= nil
			t.q.Visible = not have and portrait == nil
			t.label.Text = if have then string.upper(pretty(name)) else "???"
			t.sel.Enabled = name == selMon
		end
	end
	grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / 3) * 168 + 10)
	refreshPreview()
end

local function buildBook(pg: Instance)
	local gui, win = UiBits.window2(pg, "FolkIndex", 1190, 640, "Monster Book", Config.Icons.book)
	book = gui
	local close = gui:FindFirstChild("Close", true) :: TextButton
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	local cards: { GuiObject } = {}

	-- zonekaarten
	for i, z in Config.Zones do
		local y = 104 + (i - 1) * 90
		local b = UiBits.gloss(win, "Z" .. z.id, UDim2.fromOffset(160, y), 280, 78, ZONE_PAL[z.id] or PAL.sky, 16)
		local name = UiBits.label(b, string.upper(pretty(z.id)), 24, UDim2.fromOffset(16, 24), 8)
		name.AnchorPoint = Vector2.new(0, 0.5)
		local track = UiBits.new("Frame", {
			Position = UDim2.fromOffset(16, 46),
			Size = UDim2.fromOffset(180, 18),
			BackgroundColor3 = INK,
			ZIndex = 8,
		}, b)
		UiBits.corner(track, 9)
		local fill = UiBits.new(
			"Frame",
			{ Size = UDim2.fromScale(0.04, 1), BackgroundColor3 = hex("FFE14A"), ZIndex = 8 },
			track
		)
		UiBits.corner(fill, 9)
		local count = UiBits.label(track, "0/9", 15, UDim2.fromScale(0.5, 0.5), 9)
		-- UI v3: de zone-illustratie als achtergrond van de kaart, met een donkere verloop links voor de tekst
		local banner = Config.Icons.zoneBanner and Config.Icons.zoneBanner[z.id]
		if banner then
			local img = UiBits.new("ImageLabel", {
				Name = "Banner",
				Image = banner,
				ScaleType = Enum.ScaleType.Crop,
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -8, 1, -10),
				ZIndex = 7,
			}, b)
			UiBits.corner(img, 12)
			UiBits.new("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.45),
					NumberSequenceKeypoint.new(0.6, 0),
					NumberSequenceKeypoint.new(1, 0),
				}),
				Color = ColorSequence.new(Color3.fromRGB(150, 150, 150), Color3.new(1, 1, 1)),
			}, img)
		else
			UiBits.sticker(b, Config.Icons.gift, 58, UDim2.fromOffset(240, 36), 8)
		end
		local sel = UiBits.new("UIStroke", {
			Name = "Sel",
			Thickness = 5,
			Color = hex("FFE14A"),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Enabled = false,
		}, b)
		b.Activated:Connect(function()
			selZone = z.id
			selMon = zoneMonsters(z.id)[1]
			refreshBook()
		end)
		zoneCards[z.id] = { btn = b, fill = fill, count = count, sel = sel }
	end

	-- raster
	local back = UiBits.dark(win, "GridBack", UDim2.fromOffset(318, 60), UDim2.fromOffset(504, 560), 3, 0.25)
	grid = UiBits.new("ScrollingFrame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 1, -16),
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, back)
	for i = 1, 12 do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local t = UiBits.card(
			grid,
			"T" .. i,
			UDim2.fromOffset(8 + 75 + col * 160, 6 + 78 + row * 168),
			UDim2.fromOffset(150, 156),
			PAL.mint,
			5
		)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		UiBits.new("UIScale", { Name = "In" }, t)
		local art = UiBits.sticker(t, Config.Icons.book, 108, UDim2.fromOffset(75, 66), 7)
		local q = UiBits.label(t, "?", 70, UDim2.fromOffset(75, 64), 8, hex("15101F"))
		local qs = q:FindFirstChildOfClass("UIStroke")
		if qs then
			qs.Color = WHITE
		end
		local label = UiBits.label(t, "???", 18, UDim2.fromOffset(75, 136), 8)
		local sel = UiBits.new("UIStroke", {
			Name = "Sel",
			Thickness = 6,
			Color = hex("FFE14A"),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Enabled = false,
		}, t)
		local hit = UiBits.new("TextButton", {
			Name = "Hit",
			Text = "",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 9,
		}, t)
		local entry = { frame = t, art = art, q = q, label = label, sel = sel, name = nil :: string? }
		local sc = t:FindFirstChild("In") :: UIScale
		hit.MouseEnter:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.06 }):Play()
		end)
		hit.MouseLeave:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end)
		hit.Activated:Connect(function()
			if entry.name then
				selMon = entry.name
				refreshBook()
			end
		end)
		tiles[i] = entry
		table.insert(cards, t)
	end

	-- preview
	local card = UiBits.card(win, "Preview", UDim2.fromOffset(842, 60), UDim2.fromOffset(324, 560), PAL.mint, 4)
	rays(card, book, UDim2.fromOffset(162, 160), 320, 5, WHITE)
	local art = UiBits.sticker(card, Config.Icons.book, 230, UDim2.fromOffset(162, 160), 6)
	addMover(art, book, "bob")
	local q = UiBits.label(card, "?", 150, UDim2.fromOffset(162, 160), 8, hex("15101F"))
	local qs = q:FindFirstChildOfClass("UIStroke")
	if qs then
		qs.Color = WHITE
	end
	local name = UiBits.label(card, "", 32, UDim2.fromOffset(162, 300), 8)
	local pill = UiBits.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(162, 338),
		Size = UDim2.fromOffset(170, 32),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.2,
		ZIndex = 7,
	}, card)
	UiBits.corner(pill, 16)
	local rarity = UiBits.label(pill, "", 20, UDim2.fromScale(0.5, 0.5), 8, hex("FFE14A"))
	local stats = UiBits.new("Frame", {
		Position = UDim2.fromOffset(18, 366),
		Size = UDim2.fromOffset(288, 86),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.25,
		ZIndex = 7,
	}, card)
	UiBits.corner(stats, 14)
	local power = UiBits.label(stats, "", 22, UDim2.fromOffset(14, 24), 8)
	power.AnchorPoint = Vector2.new(0, 0.5)
	local bonus = UiBits.label(stats, "", 22, UDim2.fromOffset(14, 62), 8, hex("8CFF00"))
	bonus.AnchorPoint = Vector2.new(0, 0.5)
	local btn = UiBits.gloss(card, "Equip", UDim2.fromOffset(162, 500), 270, 70, PAL.sky, 22, "EQUIP", 36)
	btn.Activated:Connect(function()
		if selMon and found(selMon) and state.equipped ~= selMon then
			Net.get("EquipRequest"):FireServer(selMon)
		end
	end)
	pv = { card = card, art = art, q = q, name = name, rarity = rarity, power = power, bonus = bonus, btn = btn }

	cascade(gui, cards)
	selMon = zoneMonsters(selZone)[1]
	refreshBook()
end

-- ======================================================================
function UiController.init()
	local pg = player:WaitForChild("PlayerGui")
	buildShop(pg)
	buildBook(pg)

	-- Openen/sluiten vanuit de HUD: één scherm tegelijk.
	local screens: { [string]: any } = { FolkShop = shop, FolkIndex = book }
	-- andere controllers (beloningen, instellingen) voegen hier hun schermen toe
	function UiController.register(name: string, gui: any)
		screens[name] = gui
	end
	function UiController.toggle(name: string)
		local target = screens[name]
		local opening = target and not target.Enabled
		for k, g in screens do
			if k ~= name and g.Enabled then
				M.show(g, false)
			end
		end
		if target then
			M.show(target, opening)
		end
	end
	UiController.screens = { shop = shop, index = book }

	-- stralen draaien, art zweeft; alleen voor open schermen
	local t0 = os.clock()
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		for _, m in movers do
			if m.gui.Enabled then
				if m.kind == "spin" then
					m.obj.Rotation = (m.obj.Rotation + dt * 18) % 360
				elseif m.kind == "slowspin" then
					m.obj.Rotation = math.sin(t * 0.8) * 8
				else
					m.obj.Position = m.base + UDim2.fromOffset(0, math.sin(t * 2 + m.phase) * 5)
				end
			end
		end
	end)

	Net.get("StateSync").OnClientEvent:Connect(function(s: any)
		state = s
		state.owned = s.owned or {}
		state.swords = s.swords or { WoodenSword = true }
		refreshShop()
		refreshBook()
	end)
	refreshShop()
	Net.get("StateRequest"):FireServer()
end

return UiController
