--!strict
-- Schatkist in de stad (Config.Chest). De server beslist: afstand, wachttijd en wat eruit komt.
-- Het attribuut ChestReady (servertijd) vertelt de client wanneer hij weer open mag.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local CreatureService = require(script.Parent.CreatureService)
local DataService = require(script.Parent.DataService)
local RewardsService = require(script.Parent.RewardsService)

local ChestService = {}
local rng = Random.new()

local function setReady(player: Player)
	local d = DataService.get(player)
	if d then
		local wait = math.clamp(d.lastChest + Config.Chest.cooldown - os.time(), 0, Config.Chest.cooldown)
		player:SetAttribute("ChestReady", workspace:GetServerTimeNow() + wait)
	end
end

local function open(player: Player, chest: BasePart)
	local C = Config.Chest
	local d = DataService.get(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not d or not hrp or (hrp.Position - chest.Position).Magnitude > C.reach + 6 then
		return
	end
	if os.time() - d.lastChest < C.cooldown then
		return
	end
	d.lastChest = os.time() -- eerst op slot, dan pas geven
	setReady(player)

	local best = 0
	for _, z in Config.Zones do
		if d.zones[z.id] then
			best = math.max(best, z.potionPrice)
		end
	end
	local amount = math.max(C.minCandy, math.floor(best * C.share))
	local jackpot = rng:NextNumber() < C.jackpotChance
	if jackpot then
		amount *= C.jackpotMult
	end
	local items = { "+" .. Format.short(amount) .. " candy" }
	DataService.addCandy(player, amount, "TimedReward", "Chest")
	if rng:NextNumber() < C.boostChance then
		RewardsService.addBoost(player, C.boostSeconds)
		table.insert(items, "2x candy " .. C.boostSeconds // 60 .. " min")
	else
		table.insert(items, "+ power orb!")
	end
	-- de bol valt tussen de kist en de speler, dus altijd goed bereikbaar
	local to = (hrp.Position - chest.Position) * Vector3.new(1, 0, 1)
	local dir = if to.Magnitude > 0.1 then to.Unit else Vector3.zAxis
	CreatureService.dropOrb(chest.Position + dir * 6.5, C.orbKind)
	DataService.sync(player)
	Net.get("ChestOpened"):FireClient(player, chest.Position, amount, jackpot)
	Net.get("RewardBurst")
		:FireClient(player, { title = if jackpot then "JACKPOT!" else "CHEST OPENED!", items = items })
end

local function hook(chest: Instance)
	if not chest:IsA("BasePart") or chest.Name ~= "DailyChest" or chest:FindFirstChild("ChestPrompt") then
		return
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = "ChestPrompt"
	p.ActionText = "Open chest"
	p.ObjectText = "Free candy and a power!"
	p.HoldDuration = 0
	p.MaxActivationDistance = Config.Chest.reach
	p.RequiresLineOfSight = false
	p.Parent = chest
	p.Triggered:Connect(function(player)
		open(player, chest)
	end)
end

function ChestService.init()
	for _, c in CollectionService:GetTagged("Glowing") do
		hook(c)
	end
	CollectionService:GetInstanceAddedSignal("Glowing"):Connect(hook)
	DataService.loaded.Event:Connect(setReady)
end

return ChestService
