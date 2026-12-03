--!strict
-- Alle RemoteEvents van de game, op een plek. De server maakt ze, de client wacht erop.
-- Richting staat erbij: S->C = server naar client, C->S = client naar server (altijd valideren).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"StateSync", -- S->C (state) volledige spelerstaat: candy, owned, equipped
	"CandyPop", -- S->C (position, amount) snoep opgepakt, voor het effect
	"BrewResult", -- S->C (monsterName, rarity, isNew) uitkomst van een drankje
	"EquipRequest", -- C->S (monsterName) wissel naar een monster dat je hebt
}

local Net = {}
local folder: Folder

if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder or Instance.new("Folder")
	folder.Name = "Remotes"
	for _, n in NAMES do
		if not folder:FindFirstChild(n) then
			local e = Instance.new("RemoteEvent")
			e.Name = n
			e.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Net.get(name: string): RemoteEvent
	assert(table.find(NAMES, name), "onbekende remote: " .. name)
	return folder:WaitForChild(name) :: RemoteEvent
end

return Net
