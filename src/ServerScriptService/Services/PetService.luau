--!strict
-- Getemd wezen loopt mee naast je en geeft extra snoep (attribuut PetBonus).
-- Het huisdier hangt met AlignPosition aan je romp; jouw client simuleert het (vloeiend, geen lag).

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
	local model = CreatureService.build(kind, 0.55, false)
	model.Name = player.Name .. "_Pet"
	local root = model.PrimaryPart :: BasePart
	root.CanCollide = false
	root.Massless = false
	model:PivotTo(hrp.CFrame * CFrame.new(3, 0, 3))

	local a0 = Instance.new("Attachment")
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "PetSlot"
	a1.Position = Vector3.new(3, 0.5, 2.5)
	a1.Parent = hrp
	local ap = Instance.new("AlignPosition")
	ap.Attachment0 = a0
	ap.Attachment1 = a1
	ap.MaxForce = 1e5
	ap.Responsiveness = 18
	ap.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Attachment0 = a0
	ao.Attachment1 = a1
	ao.MaxTorque = 1e5
	ao.Responsiveness = 18
	ao.Parent = root
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(player)
	end)
	pets[player] = model
	model.Destroying:Connect(function()
		a1:Destroy()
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
