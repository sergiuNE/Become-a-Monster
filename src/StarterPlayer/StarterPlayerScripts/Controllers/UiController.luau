--!strict
-- Folk Stud-schermen, opgebouwd uit Config en de spelerdata (StateSync):
--   rail links: Shop, Monsters, Settings
--   FolkShop: zwaarden kopen met snoep (server beslist), of aantrekken als je ze hebt
--   FolkIndex (Monster Book): alle monsters per zone; nog niet gevonden = zwart silhouet ???,
--     de knop onderaan trekt het gekozen monster aan als je het hebt
--   FolkSettings: muziek- en geluidsvolume, tutorial opnieuw
-- Monster- en zwaardafbeeldingen zijn nog plaatsvervangers (kit-ster en kit-zwaard).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local M = require(ReplicatedStorage:WaitForChild("FolkStudUI")) :: any
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Sfx = require(ReplicatedStorage.Shared.Sfx)

local player = Players.LocalPlayer
local UiController = {}

local RARITY_ORDER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
local SWORD_RANK = { "STARTER", "SWEET", "RARE", "EPIC" }
local ZONE_LOOK = {
	PumpkinTown = { name = "Pumpkin", color = "orange" },
	CrystalCaves = { name = "Crystal", color = "purple" },
	SunnyDunes = { name = "Dunes", color = "amber" },
	FrostyPeaks = { name = "Frosty", color = "blue" },
	LavaLand = { name = "Lava", color = "crimson" },
	CandyCastle = { name = "Candy", color = "pink" },
}

local state: any = { owned = {}, swords = { WoodenSword = true } }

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

local function swordOffer(i: number, s: any): any
	local owned = state.swords[s.id] == true
	return {
		id = s.id,
		rank = SWORD_RANK[i] or "LEGEND",
		name = s.name,
		color = M.COLOR[({ "green", "red", "purple", "gold" })[i] or "gold"],
		art = { id = Config.SwordModels.icon[s.id] or M.ART.sword.id, rot = 30, scale = 1.25 },
		price = fmt(s.price),
		currency = "candy",
		owned = owned,
		title = s.name,
		desc = ("Damage x%d\nBonk harder!"):format(s.damage),
		tag = "BEST!",
	}
end

local function shopCfg(): any
	local crates, passes = {}, {}
	local n = 0
	for i, s in Config.Swords do
		if s.price then -- Robux-zwaarden komen in de nieuwe shop (deel D)
			n += 1
			table.insert(if n <= 3 then crates else passes, swordOffer(i, s))
		end
	end
	return {
		name = "FolkShop",
		title = "Shop",
		icon = M.ART.shop,
		crates = crates,
		cratesTitle = "SWORDS",
		cratesTab = "Swords",
		passes = passes,
		passesTitle = "LEGENDARY",
		passesTab = "Best",
	}
end

local function indexCfg(): any
	local sections = {}
	for _, z in Config.Zones do
		local look = ZONE_LOOK[z.id] or { name = z.id, color = "green" }
		local items = {}
		for name, def in Config.Monsters do
			if def.zone == z.id then
				local rar
				for _, r in Config.Rarities do
					if r.id == def.rarity then
						rar = r
					end
				end
				table.insert(items, {
					id = name,
					name = pretty(name),
					rarity = def.rarity,
					art = Config.Icons.portraits[name] or Config.Icons.book,
					found = (state.owned[name] or 0) > 0,
					desc = Config.Powers[def.power] or def.power,
					stats = {
						{ "POWER", string.upper(def.power) },
						{ "CANDY", "x" .. ((rar and rar.bonus or 1) * z.bonus) },
					},
				})
			end
		end
		table.sort(items, function(a, b)
			local ra, rb = RARITY_ORDER[a.rarity] or 9, RARITY_ORDER[b.rarity] or 9
			return if ra == rb then a.id < b.id else ra < rb
		end)
		table.insert(sections, {
			name = look.name,
			color = M.COLOR[look.color],
			icon = M.ART.star,
			reward = "x" .. z.bonus .. " CANDY",
			items = items,
		})
	end
	return {
		name = "FolkIndex",
		title = "Monster Book",
		icon = M.ART.star,
		claim = "EQUIP MONSTER",
		sections = sections,
	}
end

local function settingsCfg(): any
	local c, a = M.COLOR, M.ART
	return {
		name = "FolkSettings",
		title = "Settings",
		icon = a.star,
		sections = {
			{
				name = "Audio",
				color = c.green,
				icon = a.star,
				rows = {
					{
						id = "music",
						kind = "slider",
						title = "Music",
						desc = "Songs and forest sounds",
						value = 100,
						color = c.blue,
					},
					{
						id = "sfx",
						kind = "slider",
						title = "Sound",
						desc = "Bonks, candy and clicks",
						value = 100,
						color = c.pink,
					},
				},
			},
			{
				name = "Help",
				color = c.blue,
				icon = a.sword,
				rows = {
					{
						id = "tutorial",
						kind = "button",
						title = "Replay Tutorial",
						desc = "Show the arrows again",
						label = "REPLAY",
						color = c.gold,
					},
				},
			},
		},
	}
end

-- Prijsknoppen bijwerken als je een zwaard koopt (zonder de winkel opnieuw te bouwen).
local function refreshShop(shop: ScreenGui)
	for _, b in shop:GetDescendants() do
		if b:IsA("TextButton") and b:GetAttribute("Action") == "buy" then
			local id = b:GetAttribute("Offer")
			local label = b:FindFirstChild("Price") :: TextLabel?
			if label then
				for _, s in Config.Swords do
					if s.id == id then
						label.Text = if state.sword == id
							then "EQUIPPED"
							elseif state.swords[id] then "EQUIP"
							else fmt(s.price or 0) .. " CANDY"
					end
				end
			end
		end
	end
end

function UiController.init()
	local pg = player:WaitForChild("PlayerGui")

	local shop = M.shop(pg, shopCfg())
	local index = M.index(pg, indexCfg())
	local settings = M.settings(pg, settingsCfg())
	for _, g in { shop, index, settings } do
		g.Enabled = false
	end
	M.live(shop, {
		buy = function(id: string)
			Net.get("BuySword"):FireServer(id)
		end,
	})
	M.live(index, {
		pick = function(id: string)
			M.selectItem(index, id)
		end,
		claim = function()
			local id = index:GetAttribute("Selected") :: string?
			if id and (state.owned[id] or 0) > 0 then
				Net.get("EquipRequest"):FireServer(id)
				M.show(index, false)
			end
		end,
	})
	M.settingsLive(settings, {
		change = function(id: string, value: number)
			if id == "music" then
				Sfx.setVolume("Music", value / 100)
			elseif id == "sfx" then
				Sfx.setVolume("Effects", value / 100)
			end
		end,
		press = function(id: string)
			if id == "tutorial" then
				M.show(settings, false)
				player:SetAttribute("TutorialStep", 1)
			end
		end,
	})
	-- Openen/sluiten vanuit de HUD: één scherm tegelijk.
	local screens: { [string]: any } = { FolkShop = shop, FolkIndex = index, FolkSettings = settings }
	-- andere controllers (beloningen) voegen hier hun schermen toe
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
	UiController.screens = { shop = shop, index = index }

	Net.get("StateSync").OnClientEvent:Connect(function(s: any)
		state = s
		state.owned = s.owned or {}
		state.swords = s.swords or { WoodenSword = true }
		for name in Config.Monsters do
			M.setFound(index, name, (state.owned[name] or 0) > 0)
		end
		refreshShop(shop)
	end)
	refreshShop(shop)
	Net.get("StateRequest"):FireServer()
end

return UiController
