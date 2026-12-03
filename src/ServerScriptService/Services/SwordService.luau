--!strict
-- Zwaard in je rugzak bij elke spawn. Upgraden bij de ShopStall met snoep (volgende in Config.Swords).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Combat = require(ReplicatedStorage.Shared.Core.Combat)
local DataService = require(script.Parent.DataService)

local SwordService = {}

local function swordDef(id: string)
	for _, s in Config.Swords do
		if s.id == id then
			return s
		end
	end
	return Config.Swords[1]
end

local function piece(tool: Tool, handle: BasePart, size: Vector3, z: number, color: Color3, neon: boolean?)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.CFrame = handle.CFrame * CFrame.new(0, 0, z)
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = p
	w.Parent = p
	p.Parent = tool
	return p
end

-- Lemmet wijst langs +Z van het handvat; de grip zet dat omhoog in je hand.
local function makeTool(id: string): Tool
	local def = swordDef(id)
	local tool = Instance.new("Tool")
	tool.Name = "Sword"
	tool.ToolTip = def.name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("SwordId", def.id)
	tool.GripPos = Vector3.new(0, 0, 0)
	tool.GripForward = Vector3.new(-1, 0, 0)
	tool.GripRight = Vector3.new(0, 1, 0)
	tool.GripUp = Vector3.new(0, 0, 1)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.45, 0.45, 1.4)
	handle.Color = Color3.fromRGB(120, 72, 40)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.CanTouch = false
	handle.Massless = true
	handle.CFrame = CFrame.new()
	handle.Parent = tool
	piece(tool, handle, Vector3.new(0.45, 1.9, 0.3), 0.85, Color3.fromRGB(255, 200, 40)) -- pareerstang
	local blade = piece(tool, handle, Vector3.new(0.25, 0.9, 4), 3.0, def.color) -- lemmet
	-- Zwaaispoor: de client zet het aan tijdens de hak
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0, -1.6)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 0, 2.4)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Name = "SwingTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.16
	trail.LightEmission = 0.8
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), def.color)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.Enabled = false
	trail.Parent = blade
	piece(tool, handle, Vector3.new(0.26, 0.5, 0.6), 5.0, Color3.new(1, 1, 1), true) -- glanzende punt
	local pommel = piece(tool, handle, Vector3.one * 0.6, -0.8, Color3.fromRGB(255, 200, 40))
	pommel.Shape = Enum.PartType.Ball
	return tool
end

function SwordService.give(player: Player)
	local d = DataService.get(player)
	local id = d and d.sword or Config.Swords[1].id
	for _, holder in { player:FindFirstChild("Backpack"), player.Character } do
		local old = holder and holder:FindFirstChild("Sword")
		if old then
			old:Destroy()
		end
	end
	local backpack = player:WaitForChild("Backpack", 10)
	if backpack then
		makeTool(id).Parent = backpack
	end
end

-- Koop het volgende zwaard. Geeft (ok, naam, prijs).
function SwordService.upgrade(player: Player): (boolean, string?, number?)
	local d = DataService.get(player)
	if not d then
		return false
	end
	local i = Combat.nextSword(Config.Swords, d.sword)
	if not i then
		return false, nil, nil -- al het beste zwaard
	end
	local def = Config.Swords[i]
	if not DataService.spendCandy(player, def.price) then
		return false, def.name, def.price
	end
	d.swords[def.id] = true
	d.sword = def.id
	DataService.sync(player)
	SwordService.give(player)
	return true, def.name, def.price
end

-- Koop een bepaald zwaard met snoep, of trek het aan als je het al hebt. Geeft (ok, naam, prijs).
function SwordService.buy(player: Player, id: string): (boolean, string?, number?)
	local d = DataService.get(player)
	local def
	for _, s in Config.Swords do
		if s.id == id then
			def = s
		end
	end
	if not d or not def then
		return false
	end
	if not d.swords[id] then
		if not DataService.spendCandy(player, def.price) then
			return false, def.name, def.price
		end
		d.swords[id] = true
	end
	d.sword = id
	DataService.sync(player)
	SwordService.give(player)
	return true, def.name, def.price
end

function SwordService.init()
	Net.get("BuySword").OnServerEvent:Connect(function(player, id)
		if typeof(id) ~= "string" then
			return
		end
		local ok, name, price = SwordService.buy(player, id)
		Net.get("ShopResult"):FireClient(player, ok, name, price)
	end)
	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			SwordService.give(player)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	DataService.loaded.Event:Connect(SwordService.give)

	task.spawn(function()
		local map = workspace:WaitForChild("PumpkinTown", 30)
		local props = map and map:WaitForChild("Props", 30)
		local shop = props and props:WaitForChild("ShopStall", 30) :: BasePart?
		if not shop then
			warn("[SwordService] geen ShopStall, geen zwaardwinkel")
			return
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Upgrade sword"
		prompt.ObjectText = "Sword Shop"
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt.Parent = shop
		prompt.Triggered:Connect(function(player)
			local ok, name, price = SwordService.upgrade(player)
			Net.get("ShopResult"):FireClient(player, ok, name, price)
		end)
	end)
end

return SwordService
