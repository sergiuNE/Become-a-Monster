--!strict
-- Islands-venster: alle eilanden als kaarten (banner, naam). Vrij = GO (snel reizen). Kan het volgende
-- eiland open (baas verslagen, genoeg snoep), dan UNLOCK: openen en meteen erheen. Anders zegt de knop waarom.
-- De server beslist (ZoneService.travel); hier alleen tonen en vragen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)
local M = require(ReplicatedStorage:WaitForChild("FolkStudUI")) :: any

local IslandsController = {}
local player = Players.LocalPlayer
local PAL = UiBits.PAL

local function pretty(id: string): string
	return (id:gsub("(%l)(%u)", "%1 %2"))
end

local function fmt(n: number): string
	if n >= 1e6 then
		return (string.format("%.1fM", n / 1e6):gsub("%.0M", "M"))
	elseif n >= 1e3 then
		return (string.format("%.1fK", n / 1e3):gsub("%.0K", "K"))
	end
	return tostring(n)
end

function IslandsController.init()
	local pg = player:WaitForChild("PlayerGui")
	local W, H = 1000, 600
	local gui, win, close = UiBits.window2(pg, "FolkIslands", W, H, "Islands", Config.Icons.islands, true)
	close.Activated:Connect(function()
		M.show(gui, false)
	end)

	local gates = require(script.Parent.ZoneGateController) :: any
	local cards: { [string]: { btn: TextButton, lock: Frame } } = {}
	local cw, ch = 300, 230
	for i, z in Config.Zones do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local x, y = 30 + col * (cw + 20), 70 + row * (ch + 25)
		local card = UiBits.card(win, "Z" .. z.id, UDim2.fromOffset(x, y), UDim2.fromOffset(cw, ch), PAL.blue, 4)
		local banner = Config.Icons.zoneBanner and Config.Icons.zoneBanner[z.id]
		local img = UiBits.new("ImageLabel", {
			Name = "Banner",
			Image = banner or "",
			ScaleType = Enum.ScaleType.Crop,
			BackgroundColor3 = Color3.fromHex("241A3A"),
			Position = UDim2.fromOffset(10, 10),
			Size = UDim2.fromOffset(cw - 20, 130),
			ZIndex = 6,
		}, card)
		UiBits.corner(img, 14)
		UiBits.new("UIStroke", { Thickness = 3, Color = Color3.fromHex("120C1E") }, img)
		local name = UiBits.label(card, string.upper(pretty(z.id)), 26, UDim2.fromOffset(cw / 2, 158), 8)
		name.AnchorPoint = Vector2.new(0.5, 0.5)
		local btn = UiBits.gloss(card, "Go", UDim2.fromOffset(cw / 2, 200), 200, 50, PAL.lime, 16, "GO!", 28)
		btn.Activated:Connect(function()
			if player:GetAttribute("Zone_" .. z.id) or z.id == "PumpkinTown" then
				Net.get("Travel"):FireServer(z.id)
				M.show(gui, false)
			elseif gates.status and (gates.status(z.id)) then
				Net.get("BuyZone"):FireServer(z.id, true)
				M.show(gui, false)
			end
		end)
		-- slot over de banner als je het eiland nog niet hebt
		local lock = UiBits.new("Frame", {
			Name = "Lock",
			BackgroundColor3 = Color3.fromHex("0A0614"),
			BackgroundTransparency = 0.35,
			Position = UDim2.fromOffset(10, 10),
			Size = UDim2.fromOffset(cw - 20, 130),
			ZIndex = 7,
		}, card)
		UiBits.corner(lock, 14)
		local price =
			UiBits.label(lock, fmt(z.unlockPrice), 34, UDim2.fromScale(0.5, 0.55), 9, Color3.fromHex("FFE14A"))
		price.AnchorPoint = Vector2.new(0.5, 0.5)
		UiBits.sticker(lock, Config.Icons.candy, 54, UDim2.new(0.5, -price.TextBounds.X / 2 - 34, 0.55, 0), 9)
		cards[z.id] = { btn = btn, lock = lock }
	end

	local function refresh()
		for _, z in Config.Zones do
			local c = cards[z.id]
			local have = z.id == "PumpkinTown" or player:GetAttribute("Zone_" .. z.id) == true
			c.lock.Visible = not have
			local lbl = c.btn:FindFirstChild("Label", true) :: TextLabel?
			local can = not have and gates.status and (gates.status(z.id))
			if lbl then
				lbl.Text = if have then "GO!" elseif can then "UNLOCK" else "LOCKED"
			end
			UiBits.setGloss(c.btn, if have then PAL.lime elseif can then PAL.sun else PAL.red)
		end
	end
	refresh()
	player.AttributeChanged:Connect(function(a)
		if string.sub(a, 1, 5) == "Zone_" or string.sub(a, 1, 5) == "Boss_" or a == "Candy" then
			refresh()
		end
	end)

	local ui = require(script.Parent.UiController) :: any
	local waited = 0
	while not ui.register and waited < 10 do
		waited += task.wait(0.1)
	end
	if ui.register then
		ui.register("FolkIslands", gui)
	end
end

return IslandsController
