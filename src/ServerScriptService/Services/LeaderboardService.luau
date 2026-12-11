--!strict
-- Ranglijsten met OrderedDataStores (overgenomen van Prison Overdrive). De server schrijft, de client vraagt alleen.
--   candy    = al het snoep dat je ooit verzamelde (stats.candy)
--   monsters = hoeveel verschillende monsters je hebt
-- In Studio werkt dit alleen met "Studio-toegang tot API-services" aan.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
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
	if n >= 1e9 then
		return ("%.1fB"):format(n / 1e9)
	elseif n >= 1e6 then
		return ("%.1fM"):format(n / 1e6)
	elseif n >= 1e3 then
		return ("%.1fK"):format(n / 1e3)
	end
	return tostring(math.floor(n))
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
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.fromScale(0.5, 0.52)
		root.Size = UDim2.fromScale(0.8, 0.74)
		root.BackgroundTransparency = 1
		root.Parent = g
		local t = Instance.new("TextLabel")
		t.Name = "Title"
		t.Size = UDim2.fromScale(1, 0.17)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = Color3.fromRGB(255, 214, 60)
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

local function drawBoards()
	local props = workspace:FindFirstChild("PumpkinTown") and workspace.PumpkinTown:FindFirstChild("Props")
	if not props then
		return
	end
	for i, b in Config.Leaderboards do
		local part = props:FindFirstChild("Leaderboard" .. i)
		if part and part:IsA("BasePart") then
			local root = boardGui(part, b.title)
			for _, c in root:GetChildren() do
				if c.Name == "Row" then
					c:Destroy()
				end
			end
			local list = listFor(b.id)
			for r = 1, math.min(#list, 6) do
				local e = list[r]
				local row = Instance.new("TextLabel")
				row.Name = "Row"
				row.Position = UDim2.fromScale(0, 0.18 + (r - 1) * 0.137)
				row.Size = UDim2.fromScale(1, 0.125)
				row.BackgroundTransparency = 1
				row.Font = Enum.Font.FredokaOne
				row.TextScaled = true
				row.TextXAlignment = Enum.TextXAlignment.Left
				row.TextColor3 = if r == 1
					then Color3.fromRGB(255, 214, 60)
					elseif r == 2 then Color3.fromRGB(220, 230, 255)
					elseif r == 3 then Color3.fromRGB(255, 170, 110)
					else Color3.new(1, 1, 1)
				row.Text = ("%d. %s  -  %s"):format(r, string.sub(e.name, 1, 16), fmtNum(e.value))
				local st = Instance.new("UIStroke")
				st.Thickness = 3
				st.LineJoinMode = Enum.LineJoinMode.Bevel
				st.Parent = row
				row.Parent = root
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
