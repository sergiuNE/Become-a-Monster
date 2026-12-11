--!strict
-- Farm verzorgen (client): hartjesbalk boven je eigen farmdieren, knoppen Feed en Pet (ProximityPrompt),
-- hartjes als een dier blijer wordt, en het Farm Shop-venster bij het kraampje op je eiland.
-- De server (HomeService) checkt afstand, cooldown en snoep; hier alleen tonen en vragen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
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
		p.ObjectText = if action == "feed" then ("%d candy"):format(Config.Farm.feedCost) else ""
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

	m.AncestryChanged:Connect(function()
		if not m:IsDescendantOf(workspace) then
			tracked[m] = nil
		end
	end)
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
				lbl.Text = if price then tostring(price) else "DONE!"
			end
			UiBits.setGloss(r.btn, if price then PAL.lime else PAL.green)
			local ic = r.btn:FindFirstChild("Icon", true)
			if ic and ic:IsA("GuiObject") then
				ic.Visible = price ~= nil -- klaar = geen snoepje meer
			end
		end
	end
end

-- ---------- My Animals: welke dieren lopen op je wei ----------
local animalPanel: ScrollingFrame
local animalTitle: TextLabel
local farmInfo: any = { candidates = {}, animals = {}, max = 0 }

local function pretty(id: string): string
	return (id:gsub("(%l)(%u)", "%1 %2"))
end

local function refreshAnimals()
	if not animalPanel then
		return
	end
	for _, c in animalPanel:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local on = {}
	for _, k in farmInfo.animals do
		on[k] = true
	end
	animalTitle.Text = ("MY ANIMALS %d/%d"):format(#farmInfo.animals, farmInfo.max)
	local cols, cw, ch = 3, 150, 176
	for i, kind in farmInfo.candidates do
		local col, row = (i - 1) % cols, (i - 1) // cols
		local card = UiBits.card(
			animalPanel,
			"A" .. kind,
			UDim2.fromOffset(8 + col * (cw + 12), 8 + row * (ch + 12)),
			UDim2.fromOffset(cw, ch),
			if on[kind] then PAL.lime else PAL.blue,
			4
		)
		local portrait = Config.Icons.portraits and Config.Icons.portraits[kind]
		UiBits.sticker(card, portrait or Config.Icons.paw, 88, UDim2.fromOffset(cw / 2, 56), 6)
		local name = UiBits.label(card, string.upper(pretty(kind)), 15, UDim2.fromOffset(cw / 2, 110), 7)
		name.AnchorPoint = Vector2.new(0.5, 0.5)
		local btn = UiBits.gloss(
			card,
			"Toggle",
			UDim2.fromOffset(cw / 2, 146),
			120,
			40,
			if on[kind] then PAL.red else PAL.lime,
			12,
			if on[kind] then "REMOVE" else "ADD",
			20
		)
		btn.Activated:Connect(function()
			Net.get("FarmAction"):FireServer(if on[kind] then "remove" else "add", kind)
		end)
	end
	local nRows = math.ceil(#farmInfo.candidates / cols)
	animalPanel.CanvasSize = UDim2.fromOffset(0, 16 + nRows * (ch + 12))
	if #farmInfo.candidates == 0 then
		local hint =
			UiBits.label(animalPanel, "BONK OR TAME ANIMALS\nTO ADD THEM HERE!", 22, UDim2.fromScale(0.5, 0.3), 7)
		hint.AnchorPoint = Vector2.new(0.5, 0.5)
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Parent = animalPanel
		hint.Parent = holder
		holder.Size = UDim2.fromScale(1, 1)
	end
end

local function buildShop(pg: Instance): ScreenGui
	local list = Config.Farm.shop
	local h = math.max(90 + #list * 104, 560)
	local gui, win, close = UiBits.window2(pg, "FolkFarmShop", 1160, h, "Farm Shop", Config.Icons.paw, true)
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	for i, item in list do
		local y = 64 + (i - 1) * 104
		local pal = (PAL :: any)[item.color] or PAL.lime
		local row = UiBits.card(win, "R" .. item.id, UDim2.fromOffset(24, y), UDim2.fromOffset(592, 90), pal, 4)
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
	-- rechts: My Animals
	animalTitle = UiBits.label(win, "MY ANIMALS", 30, UDim2.fromOffset(890, 70), 7, Color3.fromHex("241A3A"))
	animalTitle.AnchorPoint = Vector2.new(0.5, 0.5)
	animalPanel = UiBits.new("ScrollingFrame", {
		Name = "Animals",
		Position = UDim2.fromOffset(640, 96),
		Size = UDim2.fromOffset(500, h - 120),
		BackgroundColor3 = Color3.fromHex("241A3A"),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		ScrollBarThickness = 10,
		CanvasSize = UDim2.fromOffset(0, 0),
		ZIndex = 4,
	}, win)
	UiBits.corner(animalPanel, 16)
	refreshShop()
	refreshAnimals()
	return gui
end

function FarmController.init()
	local pg = player:WaitForChild("PlayerGui")
	local shop = buildShop(pg)
	Net.get("FarmState").OnClientEvent:Connect(function(s: any)
		if type(s) == "table" and type(s.levels) == "table" then
			levels = s.levels
			farmInfo.candidates = s.candidates or {}
			farmInfo.animals = s.animals or {}
			farmInfo.max = s.max or 0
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
