--!strict
-- Beloningen, overgenomen van Prison Overdrive (Rewards/Roulette/Code/Invite/Progression) en omgezet naar snoep:
--   daily (7 dagen, streak), draairad (1 gratis per dag, daarna Lucky Spin), codes, dagelijkse quests,
--   invite-beloning, en 2x-snoep-boost (attribuut BoostMult, gebruikt door Candy/CreatureService).
-- Alles wordt op de server gecontroleerd en meteen in de data gezet: wie weggaat tijdens het draaien
-- van het rad of vlak na een beloning, verliest niets (TikTok-tip "leave at the worst moment").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Rewards = require(ReplicatedStorage.Shared.Core.Rewards)
local Funnels = require(script.Parent.Funnels)
local DataService = require(script.Parent.DataService)

local RewardsService = {}
local last: { [Player]: { [string]: number } } = {}

local function limited(player: Player, key: string, interval: number): boolean
	last[player] = last[player] or {}
	local now = os.clock()
	if now - (last[player][key] or 0) < interval then
		return true
	end
	last[player][key] = now
	return false
end

local function notify(player: Player, text: string, kind: string?)
	Net.get("Notify"):FireClient(player, text, kind or "info")
end

local function fmtTime(sec: number): string
	if sec >= 3600 then
		return ("%dh %02dm"):format(sec // 3600, (sec % 3600) // 60)
	end
	return ("%dm %02ds"):format(sec // 60, sec % 60)
end

local function setBoostAttr(player: Player)
	local d = DataService.get(player)
	local active = d ~= nil and d.boostUntil > os.time()
	player:SetAttribute("BoostMult", if active then Config.Boost.candyMult else nil)
	player:SetAttribute("BoostUntil", if active and d then d.boostUntil else nil)
end

local function addBoost(player: Player, seconds: number)
	local d = DataService.get(player)
	if not d then
		return
	end
	d.boostUntil = math.max(d.boostUntil, os.time()) + seconds
	setBoostAttr(player)
end

RewardsService.addBoost = addBoost -- ook voor de schatkist

-- ---------- daily ----------
local function claimDaily(player: Player)
	if limited(player, "daily", 1) then
		return
	end
	local d = DataService.get(player)
	if not d then
		return
	end
	local C = Config.Daily
	local ok, streak, left = Rewards.daily(d.lastDaily, d.dailyStreak, os.time(), C.cooldown, C.resetAfter, #C.days)
	if not ok then
		return notify(player, "Next gift in " .. fmtTime(left), "warn")
	end
	local day = C.days[streak]
	local items = {}
	DataService.addCandy(player, day.candy, "TimedReward", "Daily")
	table.insert(items, "+" .. Format.short(day.candy) .. " candy")
	if day.spins then
		d.extraSpins += day.spins
		table.insert(items, "+" .. day.spins .. " spin")
	end
	if day.boost then
		addBoost(player, day.boost)
		table.insert(items, "2x candy " .. day.boost // 60 .. " min")
	end
	d.lastDaily = os.time()
	d.dailyStreak = streak
	DataService.sync(player)
	DataService.save(player)
	Net.get("RewardBurst"):FireClient(player, { title = "DAY " .. streak .. "!", items = items })
end

-- ---------- playtime-cadeaus ----------
local sessionStart: { [Player]: number } = {}
local giftsClaimed: { [Player]: { [number]: boolean } } = {}

local function startSession(player: Player)
	sessionStart[player] = workspace:GetServerTimeNow()
	giftsClaimed[player] = {}
	player:SetAttribute("PlaytimeStart", sessionStart[player])
	player:SetAttribute("GiftsClaimed", "")
end

local function claimPlaytime(player: Player, index: any)
	if typeof(index) ~= "number" or limited(player, "playtime", 0.4) then
		return
	end
	local gift = Config.Playtime.gifts[index]
	local start = sessionStart[player]
	local claimed = giftsClaimed[player]
	local d = DataService.get(player)
	if not gift or not start or not claimed or not d or claimed[index] then
		return
	end
	local left = start + gift.minutes * 60 - workspace:GetServerTimeNow()
	if left > 1 then
		return notify(player, "Gift in " .. fmtTime(math.ceil(left)), "warn")
	end
	claimed[index] = true
	local items = {}
	if gift.candy then
		DataService.addCandy(player, gift.candy, "TimedReward", "Playtime")
		table.insert(items, "+" .. Format.short(gift.candy) .. " candy")
	end
	if gift.spins then
		d.extraSpins += gift.spins
		table.insert(items, "+" .. gift.spins .. " spin")
	end
	if gift.boost then
		addBoost(player, gift.boost)
		table.insert(items, "2x candy " .. gift.boost // 60 .. " min")
	end
	local list = {}
	for i in claimed do
		table.insert(list, tostring(i))
	end
	player:SetAttribute("GiftsClaimed", table.concat(list, ","))
	DataService.sync(player)
	DataService.save(player)
	Net.get("RewardBurst"):FireClient(player, { title = "GIFT!", items = items })
end

-- ---------- draairad ----------
local function spin(player: Player)
	if limited(player, "spin", 4.5) then
		return
	end
	local d = DataService.get(player)
	if not d then
		return
	end
	-- gespaarde spins tellen niet meer: 1 gratis per periode, daarna Lucky Spin (Robux)
	local kind, left =
		Rewards.spinSource(d.lastFreeSpin, 0, os.time(), Config.Spin.freeCooldown, d.freeUsed, Config.Spin.freePerCycle)
	if kind == "none" then
		last[player].spin = 0
		return notify(player, "No free spins left. Free spins in " .. fmtTime(left), "warn")
	elseif kind == "free" then
		if os.time() - d.lastFreeSpin >= Config.Spin.freeCooldown then
			d.lastFreeSpin = os.time() -- nieuwe periode
			d.freeUsed = 1
		else
			d.freeUsed = (d.freeUsed or 0) + 1
		end
	else
		d.extraSpins -= 1
	end
	local segs = Config.Spin.segments
	local weights = {}
	for i, s in segs do
		weights[i] = s.weight
	end
	local index = Rewards.pick(weights, math.random())
	local seg = segs[index]
	local text
	if seg.kind == "candy" then
		DataService.addCandy(player, seg.amount, "TimedReward", "FreeSpin")
		text = "+" .. Format.short(seg.amount) .. " candy"
	elseif seg.kind == "boost" then
		addBoost(player, seg.seconds)
		text = "2x candy for " .. seg.seconds // 60 .. " min"
	else
		d.extraSpins += seg.amount
		text = "+" .. seg.amount .. " spin"
	end
	DataService.bump(player, "spins")
	-- prijs staat al in de data en wordt nu bewaard; de client draait alleen nog het rad
	DataService.sync(player)
	DataService.save(player)
	Net.get("SpinResult"):FireClient(player, index, text)
end

-- ---------- Super Spin (na een Robux-aankoop, via MonetizationService) ----------
-- Geeft (index, tekst). De prijs staat meteen in de data; de aanroeper bewaart en bevestigt de aankoop.
function RewardsService.superSpin(player: Player): (number?, string?)
	local d = DataService.get(player)
	if not d then
		return nil, nil
	end
	local segs = Config.SuperSpin.segments
	local weights = {}
	for i, sg in segs do
		weights[i] = sg.weight
	end
	local index = Rewards.pick(weights, math.random())
	local seg = segs[index]
	local text
	if seg.kind == "candy" then
		DataService.addCandy(player, seg.amount, "IAP", "LuckySpin")
		text = "+" .. Format.short(seg.amount) .. " candy"
	elseif seg.kind == "boost" then
		addBoost(player, seg.seconds)
		text = "2x candy for " .. seg.seconds // 3600 .. " hours"
	elseif seg.kind == "spins" then
		d.extraSpins += seg.amount
		text = "+" .. seg.amount .. " spins"
	elseif seg.kind == "sword" then
		if d.swords[seg.id] then
			DataService.addCandy(player, 5000, "IAP", "LuckySpin") -- al in bezit: snoep i.p.v. dubbel zwaard
			text = "You had " .. seg.id .. ": +5K candy"
		else
			require(script.Parent.SwordService).grant(player, seg.id)
			text = "NEW SWORD: " .. seg.label
		end
	else
		-- monster van die rarity uit Pumpkin Town (later: de zone waar je bent)
		local pool = {}
		for name, def in Config.Monsters do
			if def.rarity == seg.rarity and def.zone == "PumpkinTown" and not def.boss then
				table.insert(pool, name)
			end
		end
		table.sort(pool)
		local name = pool[math.random(1, math.max(#pool, 1))]
		if name then
			d.owned[name] = (d.owned[name] or 0) + 1
			text = seg.rarity:upper() .. " MONSTER: " .. name
		else
			DataService.addCandy(player, 10000, "IAP", "LuckySpin")
			text = "+10000 candy"
		end
	end
	DataService.bump(player, "superSpins")
	DataService.sync(player)
	return index, text
end

-- ---------- codes ----------
local function redeem(player: Player, raw: any)
	if typeof(raw) ~= "string" or #raw > 30 then
		return
	end
	local reply = Net.get("CodeResult")
	if limited(player, "code", 1) then
		return reply:FireClient(player, false, "Slow down! Try again in a second.")
	end
	local code = string.upper((string.gsub(raw, "%s", "")))
	local def = Config.Codes[code]
	local d = DataService.get(player)
	if not def then
		return reply:FireClient(player, false, "That code does not exist.")
	elseif not d then
		return reply:FireClient(player, false, "Still loading, try again.")
	elseif d.codes[code] then
		return reply:FireClient(player, false, "You already used this code.")
	end
	d.codes[code] = true
	local parts = {}
	if def.candy then
		DataService.addCandy(player, def.candy, "Onboarding", "Code")
		table.insert(parts, "+" .. Format.short(def.candy) .. " candy")
	end
	if def.spins then
		d.extraSpins += def.spins
		table.insert(parts, "+" .. def.spins .. " spin")
	end
	DataService.sync(player)
	DataService.save(player)
	reply:FireClient(player, true, (def.note and (def.note .. " ") or "") .. table.concat(parts, "  "))
end

-- ---------- quests ----------
local function claimQuest(player: Player, id: any)
	if typeof(id) ~= "string" or limited(player, "quest", 0.3) then
		return
	end
	local d = DataService.get(player)
	local q
	for _, x in Config.Quests do
		if x.id == id then
			q = x
		end
	end
	if not d or not q then
		return
	end
	DataService.bump(player, "_touch", 0) -- dag-reset als het een nieuwe dag is
	if d.claimedQuests[id] then
		return
	end
	if (d.today[q.stat] or 0) < q.need then
		return notify(player, "Not done yet!", "warn")
	end
	d.claimedQuests[id] = true
	local items = { "+" .. Format.short(q.candy) .. " candy" }
	DataService.addCandy(player, q.candy, "Gameplay", "Quest")
	if q.spins then
		d.extraSpins += q.spins
		table.insert(items, "+" .. q.spins .. " spin")
	end
	DataService.sync(player)
	DataService.save(player)
	Net.get("RewardBurst"):FireClient(player, { title = "QUEST DONE!", items = items })
end

-- ---------- invite ----------
local function handleInvite(player: Player)
	local tries = 0
	while not DataService.get(player) and tries < 30 and player.Parent do
		tries += 1
		task.wait(1)
	end
	local ok, join = pcall(function()
		return player:GetJoinData()
	end)
	if not ok or type(join) ~= "table" then
		return
	end
	local refId = (join :: any).ReferredByPlayerId
	if type(refId) ~= "number" or refId <= 0 or refId == player.UserId then
		return
	end
	local me = DataService.get(player)
	if me and not me.inviteBonus then
		me.inviteBonus = true
		addBoost(player, Config.Invite.boostSeconds)
		notify(player, "Your friend invited you: 15 min of 2x candy!", "good")
	end
	local referrer = Players:GetPlayerByUserId(refId)
	local rd = referrer and DataService.get(referrer)
	if referrer and rd and rd.invitesRewarded < Config.Invite.max then
		rd.invitesRewarded += 1
		DataService.addCandy(referrer, Config.Invite.candy, "Gameplay", "Invite")
		addBoost(referrer, Config.Invite.boostSeconds)
		DataService.sync(referrer)
		Net.get("RewardBurst"):FireClient(referrer, {
			title = "FRIEND JOINED!",
			items = { player.DisplayName, "+" .. Format.short(Config.Invite.candy) .. " candy", "2x candy 15 min" },
		})
	end
end

-- ---------- Starter Pack (eenmalig, na de tutorial) ----------
local function starterPack(player: Player)
	if limited(player, "starter", 2) then
		return
	end
	local d = DataService.get(player)
	if not d or d.starter then
		return
	end
	d.starter = true
	Funnels.onboarding(player, "TutorialDone")
	local S = Config.Starter
	DataService.addCandy(player, S.candy, "Onboarding", "StarterPack")
	d.extraSpins += S.spins
	addBoost(player, S.boostSeconds)
	DataService.sync(player)
	DataService.save(player)
	Net.get("RewardBurst"):FireClient(player, {
		title = "STARTER PACK!",
		items = {
			"+" .. Format.short(S.candy) .. " candy",
			"+" .. S.spins .. " spins",
			"2x candy " .. S.boostSeconds // 60 .. " min",
		},
	})
end

function RewardsService.init()
	Net.get("TutorialDone").OnServerEvent:Connect(starterPack)
	Net.get("ClaimDaily").OnServerEvent:Connect(claimDaily)
	Net.get("ClaimPlaytime").OnServerEvent:Connect(claimPlaytime)
	Players.PlayerAdded:Connect(startSession)
	for _, p in Players:GetPlayers() do
		startSession(p)
	end
	Net.get("Spin").OnServerEvent:Connect(spin)
	Net.get("RedeemCode").OnServerEvent:Connect(redeem)
	Net.get("ClaimQuest").OnServerEvent:Connect(claimQuest)
	DataService.loaded.Event:Connect(function(player: Player)
		setBoostAttr(player)
		task.spawn(handleInvite, player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		sessionStart[p] = nil
		giftsClaimed[p] = nil
	end)
	-- boost aflopen
	task.spawn(function()
		while true do
			task.wait(5)
			for _, p in Players:GetPlayers() do
				local d = DataService.get(p)
				if d and p:GetAttribute("BoostMult") and d.boostUntil <= os.time() then
					setBoostAttr(p)
				end
			end
		end
	end)
end

return RewardsService
