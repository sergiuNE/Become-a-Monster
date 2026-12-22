--!strict
-- Ranglijsten met OrderedDataStores (overgenomen van Prison Overdrive). De server schrijft, de client vraagt alleen.
--   candy    = al het snoep dat je ooit verzamelde (stats.candy)
--   monsters = hoeveel verschillende monsters je hebt
-- In Studio werkt dit alleen met "Studio-toegang tot API-services" aan.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)

local LeaderboardService = {}
local stores: { [string]: OrderedDataStore } = {}
local cache: { [string]: { { name: string, value: number } } } = {}
local names: { [number]: string } = {}
local lastWritten: { [Player]: { [string]: number } } = {}
local lastRequest: { [Player]: number } = {}
local warned = false

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		names[userId] = if ok and n then n else ("Player" .. userId)
	end
	return names[userId]
end

local function valueOf(player: Player, id: string): number?
	local d = DataService.get(player)
	if not d then
		return nil
	end
	if id == "candy" then
		return math.floor(d.stats.candy or 0)
	end
	local n = 0
	for _, c in d.owned do
		if c > 0 then
			n += 1
		end
	end
	return n
end

local function writeOne(player: Player, id: string)
	-- testen in Studio mag de echte ranglijst nooit veranderen
	if RunService:IsStudio() then
		return
	end
	local v = valueOf(player, id)
	if not v then
		return
	end
	lastWritten[player] = lastWritten[player] or {}
	if lastWritten[player][id] == v then
		return
	end
	local ok, err = pcall(function()
		stores[id]:SetAsync(tostring(player.UserId), v)
	end)
	if ok then
		lastWritten[player][id] = v
	elseif not warned then
		warned = true
		warn("[Leaderboard] schrijven mislukt: " .. tostring(err))
	end
end

local function refresh()
	for _, b in Config.Leaderboards do
		local ok, pages = pcall(function()
			return stores[b.id]:GetSortedAsync(false, 10)
		end)
		if ok and pages then
			local list = {}
			for _, e in pages:GetCurrentPage() do
				local uid = tonumber(e.key)
				if uid then
					table.insert(list, { name = nameOf(uid), value = e.value })
				end
			end
			cache[b.id] = list
		end
		task.wait(1)
	end
end

-- ---------- borden op het plein (Leaderboard1 = snoep, Leaderboard2 = monsters) ----------
local function fmtNum(n: number): string
	return Format.short(n)
end

-- Lijst voor een bord: de echte ranglijst, of (Studio zonder API / nog leeg) de spelers in deze server.
local function listFor(id: string): { { name: string, value: number } }
	local list = cache[id]
	if list and #list > 0 then
		return list
	end
	local live = {}
	for _, p in Players:GetPlayers() do
		local v = valueOf(p, id)
		if v then
			table.insert(live, { name = p.DisplayName, value = v })
		end
	end
	table.sort(live, function(a, b)
		return a.value > b.value
	end)
	return live
end

local function boardGui(part: BasePart, title: string): Frame
	local gui = part:FindFirstChild("BoardGui") :: SurfaceGui?
	if not gui then
		local g = Instance.new("SurfaceGui")
		g.Name = "BoardGui"
		-- kant van het bord die naar het plein (midden van de stad) kijkt
		local toCenter = (Vector3.new(0, part.Position.Y, 0) - part.Position).Unit
		g.Face = if part.CFrame.LookVector:Dot(toCenter) > 0 then Enum.NormalId.Front else Enum.NormalId.Back
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 40
		g.LightInfluence = 0
		g.Brightness = 1.2
		g.Parent = part
		local root = Instance.new("Frame")
		root.Name = "Root"
		root.Size = UDim2.fromScale(1, 1)
		root.BackgroundTransparency = 1
		root.Parent = g
		local t = Instance.new("TextLabel")
		t.Name = "Title"
		-- maten volgen het model: balk bovenaan voor de titel, donker vlak eronder voor de rijen
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.fromScale(0.5, 0.135)
		t.Size = UDim2.fromScale(0.84, 0.1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Text = title
		local st = Instance.new("UIStroke")
		st.Thickness = 4
		st.LineJoinMode = Enum.LineJoinMode.Bevel
		st.Parent = t
		t.Parent = root
		gui = g
	end
	return (gui :: SurfaceGui):FindFirstChild("Root") :: Frame
end

local ROW_TOP, ROW_H, ROWS = 0.25, 0.08, 6
local ROW_COLORS = { Color3.fromRGB(255, 214, 60), Color3.fromRGB(220, 230, 255), Color3.fromRGB(255, 170, 110) }

local function cell(root: Frame, name: string, r: number, x: number, w: number, align: Enum.TextXAlignment): TextLabel
	local old = root:FindFirstChild(name .. r)
	if old then
		return old :: TextLabel
	end
	local l = Instance.new("TextLabel")
	l.Name = name .. r
	l.Position = UDim2.fromScale(x, ROW_TOP + (r - 1) * ROW_H)
	l.Size = UDim2.fromScale(w, ROW_H)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextSize = 50 -- overal even groot
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.TextXAlignment = align
	l.TextColor3 = ROW_COLORS[r] or Color3.new(1, 1, 1)
	l.Text = ""
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.LineJoinMode = Enum.LineJoinMode.Bevel
	st.Parent = l
	l.Parent = root
	return l
end

local function drawBoards()
	local props = workspace:FindFirstChild("PumpkinTown") and workspace.PumpkinTown:FindFirstChild("Props")
	if not props then
		return
	end
	for i, b in Config.Leaderboards do
		local part = props:FindFirstChild("Leaderboard" .. i)
		if part and part:IsA("BasePart") then
			local root = boardGui(part, b.title)
			local list = listFor(b.id)
			-- rijen hergebruiken (niet weggooien en opnieuw maken): zo knippert het bord niet
			for r = 1, ROWS do
				local e = list[r]
				cell(root, "Name", r, 0.1, 0.58, Enum.TextXAlignment.Left).Text = if e
					then ("%d. %s"):format(r, e.name)
					else ""
				cell(root, "Value", r, 0.68, 0.22, Enum.TextXAlignment.Right).Text = if e then fmtNum(e.value) else ""
			end
		end
	end
end

function LeaderboardService.init()
	for _, b in Config.Leaderboards do
		stores[b.id] = DataStoreService:GetOrderedDataStore(b.store)
	end
	Net.get("RequestLeaderboard").OnServerEvent:Connect(function(player)
		if os.clock() - (lastRequest[player] or 0) < 2 then
			return
		end
		lastRequest[player] = os.clock()
		-- eigen waarde meteen meesturen, ook als de lijst nog leeg is
		local mine = {}
		for _, b in Config.Leaderboards do
			mine[b.id] = valueOf(player, b.id)
		end
		Net.get("LeaderboardData"):FireClient(player, cache, mine)
	end)
	Players.PlayerRemoving:Connect(function(p)
		for _, b in Config.Leaderboards do
			writeOne(p, b.id)
		end
		lastWritten[p] = nil
		lastRequest[p] = nil
	end)
	-- borden meteen vullen (met de spelers van nu), en elke 20 s bijwerken
	task.spawn(function()
		while true do
			task.wait(20)
			pcall(drawBoards)
		end
	end)
	task.spawn(function()
		task.wait(8)
		while true do
			for _, p in Players:GetPlayers() do
				for _, b in Config.Leaderboards do
					writeOne(p, b.id)
					task.wait(0.2)
				end
			end
			refresh()
			pcall(drawBoards)
			task.wait(75)
		end
	end)
end

return LeaderboardService
