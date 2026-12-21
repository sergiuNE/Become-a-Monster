--!strict
-- Farm verzorgen (client): hartjesbalk boven je eigen farmdieren, knoppen Feed en Pet (ProximityPrompt),
-- hartjes als een dier blijer wordt, en het Farm Shop-venster bij het kraampje op je eiland.
-- De server (HomeService) checkt afstand, cooldown en snoep; hier alleen tonen en vragen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)
local M = require(ReplicatedStorage:WaitForChild("FolkStudUI")) :: any

local FarmController = {}
local player = Players.LocalPlayer
local PAL = UiBits.PAL
local levels: { [string]: number } = {}

-- ---------- hartjes ----------
local function burst(root: BasePart)
	for i = 1, 5 do
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(1.6, 1.6)
		bb.StudsOffsetWorldSpace = Vector3.new((i - 3) * 0.7, root.Size.Y / 2 + 1, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = Config.Icons.heart
		img.Parent = bb
		bb.Parent = root
		local up = TweenInfo.new(1.1 + i * 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(bb, up, { StudsOffsetWorldSpace = bb.StudsOffsetWorldSpace + Vector3.new(0, 4, 0) }):Play()
		TweenService:Create(img, up, { ImageTransparency = 1 }):Play()
		task.delay(1.6, function()
			bb:Destroy()
		end)
	end
end

-- ---------- per farmdier: balk + knoppen ----------
local tracked: { [Model]: boolean } = {}

local function setup(m: Model)
	local root = m.PrimaryPart
	if not root or tracked[m] then
		return
	end
	tracked[m] = true
	local kind = m:GetAttribute("Kind") :: string

	local bb = Instance.new("BillboardGui")
	bb.Name = "HappyBar"
	bb.Size = UDim2.fromOffset(120, 34)
	bb.StudsOffsetWorldSpace = Vector3.new(0, root.Size.Y / 2 + 2.5, 0)
	bb.MaxDistance = 60
	bb.Parent = root
	local heart = Instance.new("ImageLabel")
	heart.BackgroundTransparency = 1
	heart.Size = UDim2.fromOffset(34, 34)
	heart.Image = Config.Icons.heart
	heart.ZIndex = 3
	heart.Parent = bb
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(26, 9)
	track.Size = UDim2.fromOffset(90, 16)
	track.BackgroundColor3 = Color3.new(1, 1, 1)
	track.Parent = bb
	UiBits.corner(track, 8)
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Parent = track
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromHex("FF2B8A")
	fill.Parent = track
	UiBits.corner(fill, 8)

	local last = (m:GetAttribute("Happy") :: number?) or 1
	local function refresh()
		local h = (m:GetAttribute("Happy") :: number?) or 1
		TweenService:Create(fill, TweenInfo.new(0.4), { Size = UDim2.fromScale(math.max(h, 0.04), 1) }):Play()
		fill.BackgroundColor3 = if h < 0.3 then Color3.fromHex("8A8AA0") else Color3.fromHex("FF2B8A")
		if h > last + 0.05 then
			burst(root)
		end
		last = h
	end
	refresh()
	m:GetAttributeChangedSignal("Happy"):Connect(refresh)

	local function prompt(action: string, text: string, key: Enum.KeyCode, pad: Enum.KeyCode, offsetY: number)
		local p = Instance.new("ProximityPrompt")
		p.Name = action
		p.ActionText = text
		p.ObjectText = if action == "feed" then Format.short(Config.Farm.feedCost) .. " candy" else ""
		p.KeyboardKeyCode = key
		p.GamepadKeyCode = pad
		p.MaxActivationDistance = Config.Farm.reach - 2
		p.RequiresLineOfSight = false
		p.UIOffset = Vector2.new(0, offsetY)
		p.Parent = root
		p.Triggered:Connect(function()
			Net.get("FarmAction"):FireServer(action, kind)
		end)
	end
	prompt("feed", "Feed", Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0)
	prompt("pet", "Pet", Enum.KeyCode.F, Enum.KeyCode.ButtonY, 70)
	-- name tag (Robux): eigen naam boven je dier
	local np = Instance.new("ProximityPrompt")
	np.Name = "name"
	np.ActionText = "Name"
	np.ObjectText = ("%d Robux"):format(Config.Farm.nameTag.robux)
	np.KeyboardKeyCode = Enum.KeyCode.G
	np.GamepadKeyCode = Enum.KeyCode.ButtonB
	np.MaxActivationDistance = Config.Farm.reach - 2
	np.RequiresLineOfSight = false
	np.UIOffset = Vector2.new(0, 140)
	np.Parent = root
	np.Triggered:Connect(function()
		FarmController.askName(kind)
	end)

	m.AncestryChanged:Connect(function()
		if not m:IsDescendantOf(workspace) then
			tracked[m] = nil
		end
	end)
end

-- ---------- name tag-venster: naam typen, dan betalen ----------
local nameGui: ScreenGui? = nil
local nameKind = ""
local nameBox: TextBox? = nil

function FarmController.askName(kind: string)
	nameKind = kind
	local pg = player:WaitForChild("PlayerGui")
	if not nameGui then
		local gui, win, close = UiBits.window2(pg, "FolkNameTag", 560, 300, "Name Tag", Config.Icons.heart, true)
		close.Activated:Connect(function()
			M.show(gui, false)
		end)
		local box = UiBits.new("TextBox", {
			Name = "NameBox",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(280, 120),
			Size = UDim2.fromOffset(440, 64),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.FredokaOne,
			TextSize = 34,
			TextColor3 = Color3.fromHex("241A3A"),
			PlaceholderText = "Type a name...",
			Text = "",
			ClearTextOnFocus = false,
			ZIndex = 6,
		}, win)
		UiBits.corner(box, 14)
		UiBits.outline(box, 4)
		box:GetPropertyChangedSignal("Text"):Connect(function()
			if #box.Text > Config.Farm.nameTag.maxLength then
				box.Text = string.sub(box.Text, 1, Config.Farm.nameTag.maxLength)
			end
		end)
		local ok = UiBits.gloss(
			win,
			"Buy",
			UDim2.fromOffset(280, 220),
			260,
			66,
			PAL.lime,
			18,
			("%d R$"):format(Config.Farm.nameTag.robux),
			32
		)
		ok.Activated:Connect(function()
			if #box.Text > 0 then
				Net.get("FarmName"):FireServer(nameKind, box.Text)
				M.show(gui, false)
			end
		end)
		nameGui = gui
		nameBox = box
		local ui = require(script.Parent.UiController) :: any
		if ui.register then
			ui.register("FolkNameTag", gui)
		end
	end
	if nameBox then
		nameBox.Text = ""
	end
	M.show(nameGui, true)
end

-- ---------- Farm Shop ----------
local rows: { [string]: { lv: TextLabel, btn: TextButton } } = {}

local function priceOf(item: any): number?
	return item.prices[(levels[item.id] or 0) + 1]
end

local function refreshShop()
	for _, item in Config.Farm.shop do
		local r = rows[item.id]
		if r then
			local lv = levels[item.id] or 0
			local price = priceOf(item)
			r.lv.Text = if #item.prices > 1
				then ("LEVEL %d/%d"):format(lv, #item.prices)
				elseif lv > 0 then "OWNED"
				else ""
			local lbl = r.btn:FindFirstChild("Label", true) :: TextLabel?
			if lbl then
				lbl.Text = if price then Format.short(price) else "DONE!"
			end
			UiBits.setGloss(r.btn, if price then PAL.lime else PAL.green)
			local ic = r.btn:FindFirstChild("Icon", true)
			if ic and ic:IsA("GuiObject") then
				ic.Visible = price ~= nil -- klaar = geen snoepje meer
			end
		end
	end
end

-- ---------- My Animals (eigen hutje): wei links, aquarium rechts ----------
local farmInfo: any = { candidates = {}, animals = {}, max = 0, fishCandidates = {}, fish = {}, fishMax = 0 }
local panels: { [string]: { grid: ScrollingFrame, title: TextLabel } } = {}

local function pretty(id: string): string
	return (id:gsub("(%l)(%u)", "%1 %2"))
end

-- 3D-voorbeeld van een vis (SeaLife staat in ReplicatedStorage); anders een icoon
local function fishArt(card: Frame, name: string, cw: number)
	local lib = ReplicatedStorage:FindFirstChild("SeaLife")
	local src = lib and lib:FindFirstChild(name)
	if src and src:IsA("Model") then
		local vp = UiBits.new("ViewportFrame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(cw / 2, 56),
			Size = UDim2.fromOffset(110, 90),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, card)
		local m = src:Clone()
		m.Parent = vp
		-- alleen zichtbare delen meten: de onzichtbare root kan ver van de vis staan
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, part in m:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				lo = lo:Min(part.Position - part.Size / 2)
				hi = hi:Max(part.Position + part.Size / 2)
			end
		end
		if lo.X == math.huge then
			return
		end
		local center, size = (lo + hi) / 2, hi - lo
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		local dist = math.max(size.X, size.Y, size.Z) * 1.6
		cam.CFrame = CFrame.lookAt(center + Vector3.new(dist * 0.5, dist * 0.15, dist), center)
		cam.Parent = vp
		vp.CurrentCamera = cam
	else
		local icon = (Config.Icons.portraits and Config.Icons.portraits[name]) or Config.Icons.paw
		UiBits.sticker(card, icon, 88, UDim2.fromOffset(cw / 2, 56), 6)
	end
end

-- vult een raster met kaartjes: Add (groen) of Remove (rood)
local function fillGrid(
	key: string,
	names: { string },
	on: { [string]: boolean },
	art: (Frame, string, number) -> (),
	addAct: string,
	removeAct: string,
	empty: string
)
	local p = panels[key]
	if not p then
		return
	end
	for _, c in p.grid:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local cols, cw, ch = 3, 150, 176
	for i, name in names do
		local col, row = (i - 1) % cols, (i - 1) // cols
		local card = UiBits.card(
			p.grid,
			"A" .. name,
			UDim2.fromOffset(8 + col * (cw + 12), 8 + row * (ch + 12)),
			UDim2.fromOffset(cw, ch),
			if on[name] then PAL.lime else PAL.blue,
			4
		)
		art(card, name, cw)
		local label = UiBits.label(card, string.upper(pretty(name)), 15, UDim2.fromOffset(cw / 2, 110), 7)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		local btn = UiBits.gloss(
			card,
			"Toggle",
			UDim2.fromOffset(cw / 2, 146),
			120,
			40,
			if on[name] then PAL.red else PAL.lime,
			12,
			if on[name] then "REMOVE" else "ADD",
			20
		)
		btn.Activated:Connect(function()
			Net.get("FarmAction"):FireServer(if on[name] then removeAct else addAct, name)
		end)
	end
	p.grid.CanvasSize = UDim2.fromOffset(0, 16 + math.ceil(#names / cols) * (ch + 12))
	if #names == 0 then
		local holder = UiBits.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, p.grid)
		local hint = UiBits.label(holder, empty, 22, UDim2.fromScale(0.5, 0.3), 7)
		hint.AnchorPoint = Vector2.new(0.5, 0.5)
	end
end

local function refreshAnimals()
	if not panels.farm then
		return
	end
	local on = {}
	for _, k in farmInfo.animals do
		on[k] = true
	end
	panels.farm.title.Text = ("FARM  %d/%d"):format(#farmInfo.animals, farmInfo.max)
	fillGrid("farm", farmInfo.candidates, on, function(card, name, cw)
		local portrait = Config.Icons.portraits and Config.Icons.portraits[name]
		UiBits.sticker(card, portrait or Config.Icons.paw, 88, UDim2.fromOffset(cw / 2, 56), 6)
	end, "add", "remove", "BONK OR TAME ANIMALS\nTO ADD THEM HERE!")

	local fishOn = {}
	for _, k in farmInfo.fish do
		fishOn[k] = true
	end
	local names = {}
	for _, e in farmInfo.fishCandidates do
		table.insert(names, e.name)
	end
	panels.fish.title.Text = ("AQUARIUM  %d/%d"):format(#farmInfo.fish, farmInfo.fishMax)
	fillGrid("fish", names, fishOn, fishArt, "fishadd", "fishremove", "DEFEAT SHARKS IN THE SEA\nTO ADD THEM HERE!")
end

local function buildShop(pg: Instance): ScreenGui
	local list = Config.Farm.shop
	-- twee kolommen: 9 rijen onder elkaar werden op een telefoon onleesbaar klein
	local h = 90 + math.ceil(#list / 2) * 104
	local gui, win, close = UiBits.window2(pg, "FolkFarmShop", 1240, h, "Farm Shop", Config.Icons.paw, true)
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	for i, item in list do
		local x = 24 + ((i - 1) % 2) * 600
		local y = 64 + ((i - 1) // 2) * 104
		local pal = (PAL :: any)[item.color] or PAL.lime
		local row = UiBits.card(win, "R" .. item.id, UDim2.fromOffset(x, y), UDim2.fromOffset(592, 90), pal, 4)
		local t = UiBits.label(row, string.upper(item.name), 30, UDim2.fromOffset(28, 30), 7)
		t.AnchorPoint = Vector2.new(0, 0.5)
		local lv = UiBits.label(row, "", 20, UDim2.fromOffset(28, 64), 7)
		lv.AnchorPoint = Vector2.new(0, 0.5)
		local btn =
			UiBits.gloss(row, "Buy", UDim2.fromOffset(480, 45), 190, 62, PAL.lime, 18, "0", 30, Config.Icons.candy, 52)
		btn.Activated:Connect(function()
			if priceOf(item) then
				Net.get("FarmAction"):FireServer("buy", item.id)
			end
		end)
		rows[item.id] = { lv = lv, btn = btn }
	end
	refreshShop()
	return gui
end

local function buildAnimals(pg: Instance): ScreenGui
	local W, H = 1100, 620
	local gui, win, close = UiBits.window2(pg, "FolkAnimals", W, H, "My Animals", Config.Icons.paw, true)
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	for idx, key in { "farm", "fish" } do
		local x = 24 + (idx - 1) * 536
		-- witte titel met zwarte rand (leesbaar op het donkere venster)
		local title = UiBits.label(win, "", 30, UDim2.fromOffset(x + 250, 74), 7)
		title.AnchorPoint = Vector2.new(0.5, 0.5)
		local grid = UiBits.new("ScrollingFrame", {
			Name = "Grid_" .. key,
			Position = UDim2.fromOffset(x, 100),
			Size = UDim2.fromOffset(510, H - 124),
			BackgroundColor3 = Color3.fromHex("FFFFFF"),
			BackgroundTransparency = 0.9,
			BorderSizePixel = 0,
			ScrollBarThickness = 10,
			CanvasSize = UDim2.fromOffset(0, 0),
			ZIndex = 4,
		}, win)
		UiBits.corner(grid, 16)
		panels[key] = { grid = grid, title = title }
	end
	refreshAnimals()
	return gui
end

function FarmController.init()
	local pg = player:WaitForChild("PlayerGui")
	local shop = buildShop(pg)
	local animals = buildAnimals(pg)
	Net.get("FarmState").OnClientEvent:Connect(function(s: any)
		if type(s) == "table" and type(s.levels) == "table" then
			levels = s.levels
			farmInfo.candidates = s.candidates or {}
			farmInfo.animals = s.animals or {}
			farmInfo.max = s.max or 0
			farmInfo.fishCandidates = s.fishCandidates or {}
			farmInfo.fish = s.fish or {}
			farmInfo.fishMax = s.fishMax or 0
			refreshShop()
			refreshAnimals()
		end
	end)
	Net.get("FarmAction"):FireServer("state", "")

	local ui = require(script.Parent.UiController) :: any
	local waited = 0
	while not ui.register and waited < 10 do
		waited += task.wait(0.1)
	end
	if ui.register then
		ui.register("FolkFarmShop", shop)
		ui.register("FolkAnimals", animals)
	end

	-- streaming: dieren en het kraampje kunnen later laden, dus elke seconde kijken
	local stallDone: { [Instance]: boolean } = {}
	while true do
		local pets = workspace:FindFirstChild("Pets")
		if pets then
			for _, m in pets:GetChildren() do
				if m:IsA("Model") and not tracked[m] and m:GetAttribute("Owner") == player.UserId then
					setup(m)
				end
			end
		end
		local homes = workspace:FindFirstChild("Homes")
		local mine = homes and homes:FindFirstChild("Home_" .. player.UserId)
		local stall = mine and mine:FindFirstChild("FarmShopStall", true)
		-- tweede kraampje: My Animals (wei en aquarium kiezen)
		local hut = mine and mine:FindFirstChild("AnimalsHut", true)
		if hut and hut:IsA("BasePart") and not stallDone[hut] then
			stallDone[hut] = true
			local hp = Instance.new("ProximityPrompt")
			hp.ActionText = "My Animals"
			hp.KeyboardKeyCode = Enum.KeyCode.E
			hp.GamepadKeyCode = Enum.KeyCode.ButtonX
			hp.MaxActivationDistance = 22
			hp.RequiresLineOfSight = false
			hp.Parent = hut
			-- lihfolk-ignore: connect-in-loop (eenmalig per hutje dankzij stallDone)
			hp.Triggered:Connect(function()
				Net.get("FarmAction"):FireServer("state", "")
				if ui.toggle then
					ui.toggle("FolkAnimals")
				end
			end)
		end
		if stall and stall:IsA("BasePart") and not stallDone[stall] then
			stallDone[stall] = true
			local p = Instance.new("ProximityPrompt")
			p.ActionText = "Farm Shop"
			p.KeyboardKeyCode = Enum.KeyCode.E
			p.GamepadKeyCode = Enum.KeyCode.ButtonX
			p.MaxActivationDistance = 22 -- het kraampje is groot
			p.RequiresLineOfSight = false
			p.Parent = stall
			-- lihfolk-ignore: connect-in-loop (eenmalig per kraampje dankzij stallDone)
			p.Triggered:Connect(function()
				Net.get("FarmAction"):FireServer("state", "") -- nieuwste dierenlijst
				if ui.toggle then
					ui.toggle("FolkFarmShop")
				end
			end)
		end
		task.wait(1)
	end
end

return FarmController
