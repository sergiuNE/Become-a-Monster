--!strict
-- Eigen huis: elke speler met een vrijgespeeld huis krijgt een zwevend eiland (kloon van
-- ServerStorage.HomeTemplate) op een vrij plot. Op de wei lopen je getemde dieren, in het aquarium
-- zwemmen vissen en je verdiende haaien-skins. Farmdieren maken snoep, ook als je weg bent (met een plafond).
-- Deel 2: elk farmdier heeft blijheid (voeren kost snoep, aaien is gratis), blij = meer snoep,
-- en een Farm Shop met upgrades (grotere wei, gouden trog, versiering).
-- Server beslist alles: kopen, teleporteren, snoep. Getallen in Config.Home en Config.Farm.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local DataService = require(script.Parent.DataService)
local CreatureService = require(script.Parent.CreatureService)
local Funnels = require(script.Parent.Funnels)
local Badges = require(script.Parent.Badges)

local HomeService = {}

type Home = { slot: number, model: Model, center: CFrame, farm: { Model }, farmKey: string }
local homes: { [Player]: Home } = {}
local taken: { [number]: Player } = {}
local folder: Folder
local rng = Random.new()

local function slotCenter(i: number): CFrame
	return CFrame.new(Config.Home.positions[i])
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

-- ---------- farmdata ----------
local function farm(d: any): any
	d.farm.happy = d.farm.happy or {} -- [kind] = os.time waarop de balk leeg is
	d.farm.levels = d.farm.levels or {} -- [shopId] = niveau
	return d.farm
end

local function level(d: any, id: string): number
	return farm(d).levels[id] or 0
end

local function decaySeconds(d: any): number
	local s = Config.Farm.decayHours * 3600
	s = if level(d, "Trough") > 0 then s * Config.Farm.troughDecay else s
	return s * (1 + Config.Farm.snackBonus * level(d, "Snacks")) -- Snack Bar
end

local function farmMax(d: any): number
	local extra = 0
	for _, item in Config.Farm.shop do
		if item.id == "Pen" then
			extra = level(d, "Pen") * (item.extra or 0)
		end
	end
	return Config.Home.farmMax + extra
end

-- 0 = verdrietig, 1 = helemaal blij
local function happiness(d: any, kind: string): number
	local untilT = farm(d).happy[kind]
	if not untilT then
		return 1
	end
	return math.clamp((untilT - os.time()) / decaySeconds(d), 0, 1)
end

-- welke dieren MAG je op je farm zetten: getemd, of vaak genoeg verslagen (geen bazen)
local function candidates(d: any): { [string]: boolean }
	local out = {}
	for kind, n in d.pets do
		if n > 0 and Config.Creatures[kind] and not Config.Creatures[kind].boss then
			out[kind] = true
		end
	end
	for kind, n in farm(d).defeated or {} do
		local def = Config.Creatures[kind]
		if def and not def.boss and n >= Config.Farm.defeatsToAdd then
			out[kind] = true
		end
	end
	return out
end

-- farmdieren: wat je zelf koos (Farm Shop > My Animals); nog niets gekozen = je getemde dieren, de beste eerst
local function farmKinds(d: any): { string }
	local kinds = {}
	local chosen = farm(d).animals
	local can = candidates(d)
	if farm(d).custom and chosen then
		for kind in chosen do
			if can[kind] then
				table.insert(kinds, kind)
			end
		end
	else
		for kind, n in d.pets do
			if n > 0 and Config.Creatures[kind] then
				table.insert(kinds, kind)
			end
		end
	end
	table.sort(kinds, function(a, b)
		return Config.Creatures[a].candy > Config.Creatures[b].candy
	end)
	while #kinds > farmMax(d) do
		table.remove(kinds)
	end
	return kinds
end

local function ratePerMinute(d: any): number
	local sum = 0
	for _, kind in farmKinds(d) do
		local sad = Config.Farm.sadIncome
		sum += Config.Creatures[kind].candy * (sad + (1 - sad) * happiness(d, kind))
	end
	return sum * Config.Home.candyRate * (1 + Config.Farm.makerBonus * level(d, "Maker")) -- Candy Maker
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
		local kdef = Config.Creatures[kind]
		local pscale = if kdef
			then math.min(Config.Home.petScale, Config.Home.petMaxHeight / math.max(kdef.size, 0.1))
			else Config.Home.petScale
		local ok, m = pcall(CreatureService.build, kind, pscale, true)
		if not ok or not m then
			continue
		end
		local model = m :: Model
		model.Name = player.Name .. "_Farm_" .. kind
		local happy = farm(d).happy
		if not happy[kind] then
			happy[kind] = os.time() + decaySeconds(d) * 0.4 -- nieuw dier heeft honger: zo leer je voeren (een blij dier kon je niet voeren)
		end
		model:SetAttribute("Owner", player.UserId)
		model:SetAttribute("Kind", kind)
		model:SetAttribute("Happy", happiness(d, kind))
		local function spot(): Vector3
			local s = area.Size
			return (area.CFrame * CFrame.new(rng:NextNumber(-0.5, 0.5) * s.X, 0, rng:NextNumber(-0.5, 0.5) * s.Z)).Position
		end
		model:PivotTo(CFrame.new(spot() + Vector3.new(0, 3, 0)))
		-- eigen naam (name tag): groot boven het dier
		local names = farm(d).names
		local given = type(names) == "table" and names[kind]
		local nroot = model.PrimaryPart
		if type(given) == "string" and nroot then
			local bb = Instance.new("BillboardGui")
			bb.Name = "NameTag"
			bb.Size = UDim2.fromScale(10, 2.2)
			bb.StudsOffsetWorldSpace = Vector3.new(0, nroot.Size.Y / 2 + 5, 0)
			bb.MaxDistance = 90
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.TextScaled = true
			t.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
			t.TextColor3 = Color3.fromRGB(255, 220, 70)
			t.Text = given
			local st = Instance.new("UIStroke")
			st.Thickness = 3
			st.Parent = t
			t.Parent = bb
			bb.Parent = nroot
		end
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

-- ---------- aquarium: jij kiest welke vissen en haaien erin zwemmen ----------
-- Kandidaten: alle vissen uit ReplicatedStorage.SeaLife (gratis) + haaien die je versloeg (skins).
-- ---------- name tag: eigen naam voor een farmdier (Robux, tekst gefilterd door Roblox) ----------
local pendingName: { [Player]: { kind: string, name: string } } = {}

local function applyName(player: Player): boolean
	local pend = pendingName[player]
	local d = DataService.get(player)
	local h = homes[player]
	if not (pend and d) then
		return false
	end
	local ok, filtered = pcall(function()
		local res = TextService:FilterStringAsync(pend.name, player.UserId)
		return res:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or type(filtered) ~= "string" then
		Net.get("Notify"):FireClient(player, "That name can't be used, try another!", "warn")
		return false
	end
	local f = farm(d)
	f.names = type(f.names) == "table" and f.names or {}
	f.names[pend.kind] = filtered
	pendingName[player] = nil
	if h then
		h.farmKey = ""
		fillFarm(player, h)
	end
	Net.get("Notify"):FireClient(player, "Your " .. pend.kind .. " is now called " .. filtered .. "!", "info")
	return true
end

local function fishCandidates(d: any): { [string]: string }
	local out: { [string]: string } = {}
	local lib = ReplicatedStorage:FindFirstChild("SeaLife")
	if lib then
		for _, m in lib:GetChildren() do
			if m:IsA("Model") then
				out[m.Name] = "fish"
			end
		end
	end
	local sharks = ServerStorage:FindFirstChild("SeaMonsters")
	if sharks then
		for kind in d.skins or {} do
			if sharks:FindFirstChild(kind) then
				out[kind] = "shark"
			end
		end
	end
	return out
end

-- Wat er nu in je aquarium zwemt: je eigen keuze, of (nog niet gekozen) de startvissen + je haaien.
-- zoveel vissen en haaien passen in je aquarium (Bigger Aquarium geeft er per niveau bij)
local function aquariumMax(d: any): number
	local extra = 0
	for _, item in Config.Farm.shop do
		if item.id == "Tank" then
			extra = level(d, "Tank") * (item.extra or 0)
		end
	end
	return Config.Home.aquariumMax + extra
end

local function fishList(d: any): { string }
	local f = farm(d)
	local list = {}
	if f.fishCustom and type(f.fish) == "table" then
		for name in f.fish do
			table.insert(list, name)
		end
	else
		for _, name in Config.Home.aquariumFish do
			table.insert(list, name)
		end
		local can = fishCandidates(d)
		for name, kind in can do
			if kind == "shark" and #list < aquariumMax(d) then
				table.insert(list, name)
			end
		end
	end
	table.sort(list)
	return list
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
	local sharks = ServerStorage:FindFirstChild("SeaMonsters")
	for _, name in (if d then fishList(d) else {}) do
		local src = lib and lib:FindFirstChild(name)
		if src and src:IsA("Model") then
			table.insert(list, { src, Config.Home.fishSize })
		else
			local sh = sharks and sharks:FindFirstChild(name)
			if sh and sh:IsA("Model") then
				table.insert(list, { sh, Config.Home.sharkSize })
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
	for i = 1, #Config.Home.positions do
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
	HomeService.decorate(player)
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
		if not free and not DataService.spendCandy(player, Config.Home.price, "Home") then
			Net.get("Notify"):FireClient(player, "Not enough candy yet!", "info")
			return "poor"
		end
		d.home = true
		d.homeLast = os.time()
		Funnels.home(player, "HomeBought")
		Badges.award(player, "HomeSweetHome")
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
		DataService.addCandy(player, amount, "Gameplay", "Farm")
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
			Net.get("Notify")
				:FireClient(player, "Your farm made " .. Format.short(got) .. " candy while you were away!", "good")
		end
	else
		d.homeLast = os.time()
	end
	build(player)
end

-- ---------- Farm Shop en verzorgen ----------
local GOLD = Color3.fromRGB(255, 200, 40)

-- versiering en gouden trog tonen volgens je upgrades
function HomeService.decorate(player: Player)
	local h, d = homes[player], DataService.get(player)
	if not (h and d) then
		return
	end
	local lib = ServerStorage:FindFirstChild("HomeDecor")
	for _, item in Config.Farm.shop do
		if level(d, item.id) <= 0 then
			continue
		end
		if item.id == "Trough" then
			local trough = h.model:FindFirstChild("Trough", true) :: BasePart?
			if trough then
				trough.Color = GOLD
				trough.Material = Enum.Material.Foil
			end
		elseif lib and not h.model:FindFirstChild("Decor_" .. item.id) then
			local src = lib:FindFirstChild(item.id) :: Model?
			local spot = h.model:FindFirstChild("Spot_" .. item.id, true) :: BasePart?
			if src and spot then
				local m = src:Clone()
				m.Name = "Decor_" .. item.id
				m:PivotTo(spot.CFrame)
				m.Parent = h.model
			end
		end
	end
end

local function sendFarm(player: Player)
	local d = DataService.get(player)
	if d then
		local can = {}
		for kind in candidates(d) do
			table.insert(can, kind)
		end
		table.sort(can)
		local fishCan = {}
		for name, kind in fishCandidates(d) do
			table.insert(fishCan, { name = name, kind = kind })
		end
		table.sort(fishCan, function(a, b)
			if a.kind ~= b.kind then
				return a.kind == "shark" -- haaien eerst
			end
			return a.name < b.name
		end)
		Net.get("FarmState"):FireClient(player, {
			levels = farm(d).levels,
			candidates = can,
			animals = farmKinds(d),
			max = farmMax(d),
			fishCandidates = fishCan,
			fish = fishList(d),
			fishMax = aquariumMax(d),
		})
	end
end

local function setHappy(player: Player, kind: string)
	local h, d = homes[player], DataService.get(player)
	if not (h and d) then
		return
	end
	for _, m in h.farm do
		if m:GetAttribute("Kind") == kind then
			m:SetAttribute("Happy", happiness(d, kind))
		end
	end
end

local petAt: { [Player]: { [string]: number } } = {}

function HomeService.farmAction(player: Player, action: unknown, arg: unknown): string
	local d, h = DataService.get(player), homes[player]
	if not (d and h) or typeof(action) ~= "string" or typeof(arg) ~= "string" then
		return "no"
	end
	local F = Config.Farm
	if action == "feed" or action == "pet" then
		-- je eigen dier, en je staat ernaast
		local model: Model? = nil
		for _, m in h.farm do
			if m:GetAttribute("Kind") == arg then
				model = m
			end
		end
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not (model and model.PrimaryPart and hrp) then
			return "no"
		end
		if (model.PrimaryPart.Position - hrp.Position).Magnitude > F.reach then
			return "far"
		end
		local happy = farm(d).happy
		local full = os.time() + decaySeconds(d)
		if action == "feed" then
			if happiness(d, arg) >= 0.98 then
				return "full"
			end
			if not DataService.spendCandy(player, F.feedCost, "FarmFeed", "Gameplay") then
				Net.get("Notify"):FireClient(player, "Not enough candy to feed!", "info")
				return "poor"
			end
			happy[arg] = full
			Funnels.home(player, "FirstFeed")
		else
			petAt[player] = petAt[player] or {}
			local last = petAt[player][arg] or 0
			if os.clock() - last < F.petCooldown then
				return "wait"
			end
			petAt[player][arg] = os.clock()
			local amount = if level(d, "Brush") > 0 then F.petAmountBrush else F.petAmount -- Pet Brush
			happy[arg] = math.min(math.max(happy[arg] or os.time(), os.time()) + decaySeconds(d) * amount, full)
		end
		setHappy(player, arg)
		return action
	elseif action == "buy" then
		for _, item in F.shop do
			if item.id ~= arg then
				continue
			end
			local lv = level(d, item.id)
			local price = item.prices[lv + 1]
			if not price then
				return "max"
			end
			if not DataService.spendCandy(player, price, "FarmShop_" .. item.id) then
				Net.get("Notify"):FireClient(player, "Not enough candy yet!", "info")
				return "poor"
			end
			farm(d).levels[item.id] = lv + 1
			DataService.save(player)
			if item.id == "Pen" then
				h.farmKey = "" -- opnieuw vullen met meer dieren
				fillFarm(player, h)
			end
			HomeService.decorate(player)
			sendFarm(player)
			Net.get("Notify"):FireClient(player, item.name .. "!", "good")
			return "bought"
		end
	elseif action == "add" or action == "remove" then
		-- dier op de farm zetten of eraf halen (alleen dieren die je mag: getemd of vaak verslagen)
		local f = farm(d)
		if not f.custom then
			-- eerste keuze: begin bij wat er nu loopt, daarna beslis jij (ook een lege wei blijft leeg)
			f.animals = {}
			for _, kind in farmKinds(d) do
				f.animals[kind] = true
			end
			f.custom = true
		end
		if action == "add" then
			if not candidates(d)[arg] then
				return "no"
			end
			local n = 0
			for _ in f.animals do
				n += 1
			end
			if n >= farmMax(d) then
				Net.get("Notify"):FireClient(player, "Your pen is full! Buy a Bigger Pen.", "info")
				return "full"
			end
			f.animals[arg] = true
		else
			f.animals[arg] = nil
		end
		h.farmKey = ""
		fillFarm(player, h)
		sendFarm(player)
		return action
	elseif action == "fishadd" or action == "fishremove" then
		local f = farm(d)
		if not f.fishCustom then
			f.fish = {}
			for _, name in fishList(d) do
				f.fish[name] = true
			end
			f.fishCustom = true
		end
		if action == "fishadd" then
			if type(arg) ~= "string" or not fishCandidates(d)[arg] then
				return "no"
			end
			local n = 0
			for _ in f.fish do
				n += 1
			end
			if n >= aquariumMax(d) then
				Net.get("Notify"):FireClient(player, "Your aquarium is full!", "info")
				return "full"
			end
			f.fish[arg] = true
		elseif type(arg) == "string" then
			f.fish[arg] = nil
		end
		fillAquarium(player, h)
		sendFarm(player)
		return action
	elseif action == "state" then
		sendFarm(player)
		return "state"
	end
	return "no"
end

function HomeService.init()
	folder = Instance.new("Folder")
	folder.Name = "Homes"
	folder.Parent = workspace
	Net.get("HomeRequest").OnServerEvent:Connect(function(player, action)
		HomeService.request(player, action)
	end)
	-- name tag: eerst de naam doorgeven, dan betalen (of in Studio gratis testen)
	local tagCfg = Config.Farm.nameTag
	Net.get("FarmName").OnServerEvent:Connect(function(player, kind, name)
		local d = DataService.get(player)
		if not d or type(kind) ~= "string" or type(name) ~= "string" then
			return
		end
		name = string.gsub(name, "^%s+", "")
		name = string.gsub(name, "%s+$", "")
		if #name < 1 or utf8.len(name) == nil or (utf8.len(name) :: number) > tagCfg.maxLength then
			return
		end
		local onFarm = false
		for _, k in farmKinds(d) do
			if k == kind then
				onFarm = true
			end
		end
		if not onFarm then
			return
		end
		pendingName[player] = { kind = kind, name = name }
		if tagCfg.productId > 0 then
			MarketplaceService:PromptProductPurchase(player, tagCfg.productId)
		elseif RunService:IsStudio() then
			applyName(player) -- Studio-test zonder product
		else
			Net.get("Notify"):FireClient(player, "Name tags are coming soon!", "info")
		end
	end)
	local Monetization = require(script.Parent.MonetizationService)
	Monetization.register(tagCfg.productId, function(player)
		applyName(player)
		Funnels.home(player, "NameTag")
	end)
	DataService.loaded.Event:Connect(onLoaded)
	for _, p in Players:GetPlayers() do
		task.spawn(onLoaded, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		remove(p)
		petAt[p] = nil
	end)
	Net.get("FarmAction").OnServerEvent:Connect(function(player, action, arg)
		HomeService.farmAction(player, action, arg)
	end)

	-- elke tick: snoep uitbetalen en nieuwe getemde dieren op de wei zetten
	task.spawn(function()
		while true do
			task.wait(Config.Home.tickSeconds)
			for player, h in homes do
				payFarm(player, Config.Home.tickSeconds)
				fillFarm(player, h)
				local d = DataService.get(player)
				for _, m in h.farm do
					local kind = m:GetAttribute("Kind")
					if d and typeof(kind) == "string" then
						m:SetAttribute("Happy", happiness(d, kind))
					end
				end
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
					at = flat.Magnitude < 185 and hrp.Position.Y > h.center.Y - 260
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
