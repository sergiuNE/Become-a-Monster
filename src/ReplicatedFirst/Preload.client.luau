--!strict
-- Laadt alle UI-plaatjes meteen bij het joinen, nog voor de HUD verschijnt. Zonder dit laadt Roblox een
-- plaatje pas als het op het scherm komt, en zie je de knoppen een paar seconden leeg.
-- Eerst de HUD-icoontjes (klein, direct zichtbaar), dan de rest (portretten, banners).
-- Draait in ReplicatedFirst: dat is het eerste script dat de client krijgt.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("Shared", 60)
local cfgModule = shared and shared:WaitForChild("Config", 60)
if not cfgModule then
	return
end
local Config = require(cfgModule :: ModuleScript) :: any

local first: { string } = {}
local later: { string } = {}
local seen: { [string]: boolean } = {}

local function collect(t: any, into: { string }, depth: number)
	if depth > 4 then
		return
	end
	for _, v in t do
		if type(v) == "string" and string.find(v, "rbxassetid://", 1, true) and not seen[v] then
			seen[v] = true
			table.insert(into, v)
		elseif type(v) == "table" then
			collect(v, into, depth + 1)
		end
	end
end

-- HUD: de losse icoontjes bovenaan Config.Icons, plus de stud-textuur van de UI-kit
for _, v in Config.Icons do
	if type(v) == "string" and not seen[v] then
		seen[v] = true
		table.insert(first, v)
	end
end
table.insert(first, "rbxassetid://3014551673")
collect(Config.Icons, later, 0)
if Config.SwordModels then
	collect(Config.SwordModels, later, 0)
end

-- Als ImageLabel meegeven: een losse "rbxassetid://"-tekst weet niet dat het een plaatje is en faalt.
local function load(list: { string })
	for i = 1, #list, 20 do
		local labels = {}
		for j = i, math.min(i + 19, #list) do
			local l = Instance.new("ImageLabel")
			l.Image = list[j]
			table.insert(labels, l)
		end
		pcall(function()
			ContentProvider:PreloadAsync(labels)
		end)
		for _, l in labels do
			l:Destroy()
		end
	end
end

task.spawn(function()
	load(first)
	load(later)
end)
