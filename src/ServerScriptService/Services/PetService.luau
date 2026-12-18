--!strict
-- Getemd wezen loopt achter je aan OVER DE GROND (eigen Humanoid, stapt en huppelt zoals de wilde wezens)
-- en geeft extra snoep (attribuut PetBonus). Te ver weg (vastgelopen, teleport) = het springt naar je toe.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local CreatureService = require(script.Parent.CreatureService)

local PetService = {}
local pets: { [Player]: Model } = {}
local folder: Folder

local function clear(player: Player)
	local old = pets[player]
	if old then
		old:Destroy()
		pets[player] = nil
	end
	player:SetAttribute("PetBonus", nil)
	player:SetAttribute("Pet", nil)
end

function PetService.spawn(player: Player)
	clear(player)
	local d = DataService.get(player)
	local kind = d and d.pet
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not kind or not Config.Creatures[kind] or not hrp then
		return
	end
	local def = Config.Creatures[kind]
	local scale = math.min(Config.Pet.scale, Config.Pet.maxHeight / math.max(def.size, 0.1))
	local model = CreatureService.build(kind, scale, true)
	model.Name = player.Name .. "_Pet"
	-- botst met niets (je loopt er niet tegenaan), de Humanoid houdt het op de grond
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	local root = model.PrimaryPart :: BasePart
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	model:PivotTo(hrp.CFrame * CFrame.new(Config.Pet.offset))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(player) -- jouw client loopt het: vloeiend, geen lag
	end)
	pets[player] = model
	task.spawn(function()
		while model.Parent and player.Parent do
			local c = player.Character
			local h = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if h and hum then
				local target = (h.CFrame * CFrame.new(Config.Pet.offset)).Position
				local dist = (Vector3.new(target.X, 0, target.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
				if dist > Config.Pet.teleportDistance or math.abs(target.Y - root.Position.Y) > 25 then
					model:PivotTo(CFrame.new(target + Vector3.new(0, 2, 0)) * h.CFrame.Rotation)
				elseif dist > 1.2 then
					-- sneller als het verder achter loopt, rustig als het vlakbij is
					hum.WalkSpeed = math.clamp(dist * 3, 6, Config.Pet.maxSpeed)
					hum:MoveTo(target)
				else
					hum:MoveTo(root.Position)
				end
			end
			task.wait(0.25)
		end
	end)
	player:SetAttribute("Pet", kind)
	player:SetAttribute("PetBonus", 1 + Config.Tame.petCandyBonus)
end

function PetService.init()
	folder = Instance.new("Folder")
	folder.Name = "Pets"
	folder.Parent = workspace
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("HumanoidRootPart", 10)
			task.wait(0.2)
			PetService.spawn(player)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerRemoving:Connect(clear)
	DataService.loaded.Event:Connect(PetService.spawn)
	CreatureService.petChanged.Event:Connect(PetService.spawn)
end

return PetService
