--!strict
-- Eigen huis: elke speler met een vrijgespeeld huis krijgt een zwevend eiland (kloon van
-- ServerStorage.HomeTemplate) op een vrij plot. Op de wei lopen je getemde dieren, in het aquarium
-- zwemmen vissen en je verdiende haaien-skins. Farmdieren maken snoep, ook als je weg bent (met een plafond).
-- Server beslist alles: kopen, teleporteren, snoep. Getallen in Config.Home.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local CreatureService = require(script.Parent.CreatureService)

local HomeService = {}

type Home = { slot: number, model: Model, center: CFrame, farm: { Model }, farmKey: string }
local homes: { [Player]: Home } = {}
local taken: { [number]: Player } = {}
local folder: Folder
local rng = Random.new()

local function slotCenter(i: number): CFrame
	local C = Config.Home
	local col = (i - 1) % C.columns
	local row = (i - 1) // C.columns
	local x = (col - (C.columns - 1) / 2) * C.spacing
	return CFrame.new(C.origin + Vector3.new(x, 0, row * C.spacing))
end

local function distinctMonsters(d: any): number
	local n = 0
	for _, v in d.owned do
		if v > 0 then
			n += 1
		end
	end
	return n
end

-- farmdieren: getemde soorten, de beste eerst (meeste snoep)
local function farmKinds(d: any): { string }
	local kinds = {}
	for kind, n in d.pets do
		if n > 0 and Config.Creatures[kind] then
			table.insert(kinds, kind)
		end
	end
	table.sort(kinds, function(a, b)
		return Config.Creatures[a].candy > Config.Creatures[b].candy
	end)
	while #kinds > Config.Home.farmMax do
		table.remove(kinds)
	end
	return kinds
end

local function ratePerMinute(d: any): number
	local sum = 0
	for _, kind in farmKinds(d) do
		sum += Config.Creatures[kind].candy
	end
	return sum * Config.Home.candyRate
end

local function hubCFrame(): CFrame
	local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return if sp then sp.CFrame + Vector3.new(0, 4, 0) else CFrame.new(0, 90, 30)
end

local function arriveCFrame(h: Home): CFrame
	local arrive = h.model:FindFirstChild("Arrive") :: BasePart?
	local p = (if arrive then arrive.Position else h.center.Position) + Vector3.new(0, 4, 0)
	-- kijk naar het huis (dat staat aan de -Z-kant van het plot)
	return CFrame.lookAt(p, p + h.center.LookVector)
end

local function teleport(player: Player, cf: CFrame)
	-- eerst de plek laten laden (streaming), anders val je door een eiland dat er nog niet is
	pcall(player.RequestStreamAroundAsync, player, cf.Position, 5)
	local char = player.Character
	if char and char.PrimaryPart then
		char:PivotTo(cf)
	end
end

local function clearFarm(h: Home)
	for _, m in h.farm do
		m:Destroy()
	end
	h.farm = {}
end

-- dieren rondlopen op de wei (Humanoid:MoveTo naar een willekeurig punt in FarmArea)
local function fillFarm(player: Player, h: Home)
	local d = DataService.get(player)
	if not d then
		return
	end
	local kinds = farmKinds(d)
	local key = table.concat(kinds, ",")
	if key == h.farmKey then
		return
	end
	clearFarm(h)
	h.farmKey = key
	local area = h.model:FindFirstChild("FarmArea", true) :: BasePart?
	local pets = workspace:FindFirstChild("Pets") or folder
	if not area then
		return
	end
	for _, kind in kinds do
		local ok, m = pcall(CreatureService.build, kind, Config.Home.petScale, true)
		if not ok or not m then
			continue
		end
		local model = m :: Model
		model.Name = player.Name .. "_Farm_" .. kind
		local function spot(): Vector3
			local s = area.Size
			return (area.CFrame * CFrame.new(rng:NextNumber(-0.5, 0.5) * s.X, 0, rng:NextNumber(-0.5, 0.5) * s.Z)).Position
		end
		model:PivotTo(CFrame.new(spot() + Vector3.new(0, 3, 0)))
		model.Parent = pets
		table.insert(h.farm, model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 6
			task.spawn(function()
				while model.Parent do
					task.wait(rng:NextNumber(2, 6))
					if model.Parent and rng:NextNumber() < 0.7 then
						hum:MoveTo(spot())
					end
				end
			end)
		end
	end
end

local function fillAquarium(player: Player, h: Home)
	local aq = h.model:FindFirstChild("Aquarium")
	local water = aq and aq:FindFirstChild("TankWater") :: BasePart?
	if not (aq and water) then
		return
	end
	local old = aq:FindFirstChild("Swimmers")
	if old then
		old:Destroy()
	end
	local swimmers = Instance.new("Folder")
	swimmers.Name = "Swimmers"
	local d = DataService.get(player)
	local list: { { any } } = {}
	local lib = ReplicatedStorage:FindFirstChild("SeaLife")
	for _, name in Config.Home.aquariumFish do
		local src = lib and lib:FindFirstChild(name)
		if src and src:IsA("Model") then
			table.insert(list, { src, Config.Home.fishSize })
		end
	end
	local sharks = ServerStorage:FindFirstChild("SeaMonsters")
	if d and sharks then
		for kind in d.skins do
			local src = sharks:FindFirstChild(kind)
			if src and src:IsA("Model") then
				table.insert(list, { src, Config.Home.sharkSize })
			end
		end
	end
	for _, e in list do
		local m = e[1]:Clone()
		m:SetAttribute("Kind", e[1].Name)
		m:SetAttribute("Len", e[2])
		-- alleen de root vast; de rest hangt eraan (de client beweegt de root en animeert)
		local root = m.PrimaryPart or m:FindFirstChild("RootPart", true)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = p == root
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
			end
		end
		-- grootte van de zichtbare delen (de onzichtbare root kan ver van de vis staan)
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				lo = lo:Min(p.Position - p.Size / 2)
				hi = hi:Max(p.Position + p.Size / 2)
			end
		end
		local size = hi - lo
		local longest = math.max(size.X, size.Y, size.Z)
		if longest > 0 and longest < math.huge then
			m:ScaleTo(m:GetScale() * e[2] / longest)
		end
		local s = water.Size
		m:PivotTo(water.CFrame * CFrame.new(rng:NextNumber(-0.3, 0.3) * s.X, rng:NextNumber(-0.2, 0.2) * s.Y, 0))
		m.Parent = swimmers
	end
	swimmers.Parent = aq
end

local function sign(player: Player, h: Home)
	local anchor = h.model:FindFirstChild("SignAnchor") :: BasePart?
	if not anchor then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(28, 5) -- in studs: wordt kleiner op afstand
	bb.MaxDistance = 250
	bb.AlwaysOnTop = false
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = player.DisplayName .. "'s Home"
	t.TextScaled = true
	t.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	t.TextColor3 = Color3.new(1, 1, 1)
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Parent = t
	t.Parent = bb
	bb.Parent = anchor
end

local function build(player: Player): Home?
	if homes[player] then
		return homes[player]
	end
	local template = ServerStorage:FindFirstChild("HomeTemplate") :: Model?
	if not template then
		warn("[HomeService] geen ServerStorage.HomeTemplate")
		return nil
	end
	local slot = 0
	for i = 1, Config.Home.slots do
		if not taken[i] then
			slot = i
			break
		end
	end
	if slot == 0 then
		return nil
	end
	taken[slot] = player
	local center = slotCenter(slot)
	local model = template:Clone()
	model.Name = "Home_" .. player.UserId
	model:PivotTo(center)
	model.Parent = folder
	local h: Home = { slot = slot, model = model, center = center, farm = {}, farmKey = "" }
	homes[player] = h
	sign(player, h)
	local portal = model:FindFirstChild("BackPortal") :: BasePart?
	if portal then
		local busy: { [Player]: boolean } = {}
		portal.Touched:Connect(function(hit)
			local p = Players:GetPlayerFromCharacter(hit.Parent)
			if p and not busy[p] then
				busy[p] = true
				teleport(p, hubCFrame())
				task.delay(1, function()
					busy[p] = nil
				end)
			end
		end)
	end
	fillFarm(player, h)
	fillAquarium(player, h)
	return h
end

local function remove(player: Player)
	local h = homes[player]
	if h then
		clearFarm(h)
		h.model:Destroy()
		taken[h.slot] = nil
		homes[player] = nil
	end
end

local function sendState(player: Player)
	local d = DataService.get(player)
	if d then
		Net.get("HomeState"):FireClient(player, {
			unlocked = d.home,
			price = Config.Home.price,
			have = distinctMonsters(d),
			need = Config.Home.freeAtMonsters,
		})
	end
end

local function goHome(player: Player)
	local h = build(player)
	if h then
		teleport(player, arriveCFrame(h))
	else
		Net.get("Notify"):FireClient(player, "All homes are busy, try again soon!", "info")
	end
end

function HomeService.request(player: Player, action: unknown): string
	local d = DataService.get(player)
	if not d or typeof(action) ~= "string" then
		return "no"
	end
	if action == "back" then
		teleport(player, hubCFrame())
		return "back"
	elseif action == "go" then
		if d.home then
			goHome(player)
			return "home"
		end
		sendState(player)
		return "locked"
	elseif action == "buy" then
		if d.home then
			goHome(player)
			return "home"
		end
		local free = distinctMonsters(d) >= Config.Home.freeAtMonsters
		if not free and not DataService.spendCandy(player, Config.Home.price) then
			Net.get("Notify"):FireClient(player, "Not enough candy yet!", "info")
			return "poor"
		end
		d.home = true
		d.homeLast = os.time()
		DataService.save(player)
		sendState(player)
		Net.get("Notify"):FireClient(player, "Your own Home is ready!", "good")
		goHome(player)
		return "bought"
	end
	return "no"
end

-- snoep van je farmdieren; ook voor de tijd dat je weg was (max offlineMaxHours)
local function payFarm(player: Player, seconds: number): number
	local d = DataService.get(player)
	if not d or not d.home then
		return 0
	end
	local amount = math.floor(ratePerMinute(d) * seconds / 60)
	d.homeLast = os.time()
	if amount > 0 then
		DataService.addCandy(player, amount)
	end
	return amount
end

local function onLoaded(player: Player)
	local d = DataService.get(player)
	if not d or not d.home then
		return
	end
	if d.homeLast > 0 then
		local away = math.clamp(os.time() - d.homeLast, 0, Config.Home.offlineMaxHours * 3600)
		local got = payFarm(player, away)
		if got > 0 then
			Net.get("Notify"):FireClient(player, ("Your farm made %d candy while you were away!"):format(got), "good")
		end
	else
		d.homeLast = os.time()
	end
	build(player)
end

function HomeService.init()
	folder = Instance.new("Folder")
	folder.Name = "Homes"
	folder.Parent = workspace
	Net.get("HomeRequest").OnServerEvent:Connect(function(player, action)
		HomeService.request(player, action)
	end)
	DataService.loaded.Event:Connect(onLoaded)
	for _, p in Players:GetPlayers() do
		task.spawn(onLoaded, p)
	end
	Players.PlayerRemoving:Connect(remove)

	-- elke tick: snoep uitbetalen en nieuwe getemde dieren op de wei zetten
	task.spawn(function()
		while true do
			task.wait(Config.Home.tickSeconds)
			for player, h in homes do
				payFarm(player, Config.Home.tickSeconds)
				fillFarm(player, h)
			end
		end
	end)
	-- van je eiland gevallen = terug bij de ingang; AtHome voor de HUD-knop
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local h = homes[player]
				local at = false
				if hrp and h then
					local flat = Vector3.new(hrp.Position.X - h.center.X, 0, hrp.Position.Z - h.center.Z)
					at = flat.Magnitude < 160 and hrp.Position.Y > h.center.Y - 260
					if at and hrp.Position.Y < Config.Home.fallY then
						teleport(player, arriveCFrame(h))
					end
				end
				if player:GetAttribute("AtHome") ~= at then
					player:SetAttribute("AtHome", at)
				end
			end
		end
	end)
end

return HomeService
