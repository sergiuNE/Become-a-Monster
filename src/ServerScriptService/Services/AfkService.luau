--!strict
-- AFK-zone: de grote groene pot in de stad (Workspace.AfkZone = midden, op de drab). Sta je in de pot, dan krijg je elke
-- minuut Config.Afk.candyPerMinute snoep. De server meet zelf wie erin staat; de client toont alleen
-- de teller (attribuut AfkNext = servertijd van de volgende uitbetaling).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local Funnels = require(script.Parent.Funnels)

local AfkService = {}

local inside: { [Player]: number } = {} -- player -> os.clock() van de volgende betaling

local function centre(): BasePart?
	local z = workspace:FindFirstChild("AfkZone")
	return if z and z:IsA("BasePart") then z else nil
end

local function isIn(player: Player, c: BasePart): boolean
	local char = player.Character
	-- lihfolk-ignore: findfirstchild-chain (char gecontroleerd met and)
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return false
	end
	local d = hrp.Position - c.Position
	-- in de pot: binnen de straal en op de drab (niet ernaast op de grond, daar ben je veel lager)
	return Vector2.new(d.X, d.Z).Magnitude <= Config.Afk.radius and d.Y > -5 and d.Y < 15
end

function AfkService.init()
	Players.PlayerRemoving:Connect(function(p)
		inside[p] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local c = centre()
			if not c then
				continue
			end
			for _, p in Players:GetPlayers() do
				if isIn(p, c) then
					if not inside[p] then
						inside[p] = os.clock() + 60
						p:SetAttribute("AfkNext", workspace:GetServerTimeNow() + 60)
					elseif os.clock() >= inside[p] then
						inside[p] = os.clock() + 60
						p:SetAttribute("AfkNext", workspace:GetServerTimeNow() + 60)
						DataService.addCandy(p, Config.Afk.candyPerMinute, "Gameplay", "AfkZone")
						Net.get("AfkPaid"):FireClient(p, Config.Afk.candyPerMinute)
						Funnels.event(p, "AfkPayout", Config.Afk.candyPerMinute)
					end
				elseif inside[p] then
					inside[p] = nil
					p:SetAttribute("AfkNext", nil)
				end
			end
		end
	end)
end

return AfkService
