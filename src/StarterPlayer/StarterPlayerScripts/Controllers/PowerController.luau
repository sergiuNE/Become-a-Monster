--!strict
-- Krachten die beweging lokaal nodig hebben (beweging is client-gestuurd in Roblox):
-- FallSpeed: zweven/glijden zolang je springen ingedrukt houdt in de lucht.
-- ExtraJumps: extra sprongen in de lucht.
-- De server zet de attributen; beloningen blijven op de server.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local PowerController = {}

function PowerController.init()
	local jumpsLeft = 0
	local holding = false
	-- Roblox stuurt JumpRequest steeds opnieuw zolang je springen ingedrukt houdt. Een extra sprong in de
	-- lucht mag alleen bij een NIEUWE druk, anders springt ingedrukt houden vanzelf twee keer (bug 11 dec).
	local freshPress = false

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
			holding = true
			freshPress = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			holding = false
		end
	end)
	UserInputService.TouchStarted:Connect(function()
		holding = true
		freshPress = true
	end)
	UserInputService.TouchEnded:Connect(function()
		holding = false
	end)

	-- Sprinten: Shift ingedrukt = sneller lopen (Config.Sprint.mult). De server zet de gewone snelheid
	-- (monsterkracht, pass); wij onthouden die en zetten hem terug bij loslaten.
	local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
	local sprinting = false
	local base = 16
	local mine = 0 -- de snelheid die wij zelf zetten (om de server-waarde te herkennen)
	local function humanoid(): Humanoid?
		local c = player.Character
		return c and c:FindFirstChildOfClass("Humanoid")
	end
	local function setSprint(on: boolean)
		local hum = humanoid()
		if not hum then
			return
		end
		if on and not sprinting then
			base = hum.WalkSpeed
			mine = base * Config.Sprint.mult
			hum.WalkSpeed = mine
		elseif not on and sprinting then
			hum.WalkSpeed = base
		end
		sprinting = on
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift) then
			setSprint(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			setSprint(false)
		end
	end)
	-- nieuwe snelheid van de server tijdens het sprinten (ander monster, krachtbol): meenemen
	local function watch(char: Model)
		sprinting = false
		local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
		if not hum then
			return
		end
		hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
			if sprinting and math.abs(hum.WalkSpeed - mine) > 0.01 then
				base = hum.WalkSpeed
				mine = base * Config.Sprint.mult
				hum.WalkSpeed = mine
			end
		end)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end

	UserInputService.JumpRequest:Connect(function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not hrp then
			return
		end
		local state = hum:GetState()
		if state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed then
			jumpsLeft = (player:GetAttribute("ExtraJumps") :: number?) or 0
			freshPress = false -- deze druk is de gewone sprong
		elseif state == Enum.HumanoidStateType.Freefall and jumpsLeft > 0 and freshPress then
			freshPress = false
			jumpsLeft -= 1
			local v = math.sqrt(2 * workspace.Gravity * math.max(hum.JumpHeight, 7.2))
			hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, v, hrp.AssemblyLinearVelocity.Z)
		end
	end)

	-- Grote monsters: camera verder weg, zodat je niet in je eigen monster kijkt.
	local function zoom()
		local h = (player:GetAttribute("MonsterHeight") :: number?) or 0
		-- grote monsters (bazen tot 22 studs) verder weg: op een telefoon vulde je eigen lijf het halve scherm
		local minZoom = math.max(0.5, math.min(h * (if h > 8 then 2.1 else 1.3), 46))
		player.CameraMinZoomDistance = minZoom
		player.CameraMaxZoomDistance = math.max(128, minZoom * 3)
	end
	player:GetAttributeChangedSignal("MonsterHeight"):Connect(zoom)
	zoom()

	RunService.Heartbeat:Connect(function()
		local fall = player:GetAttribute("FallSpeed") :: number?
		if fall == nil or not holding then
			return
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp then
			return
		end
		local v = hrp.AssemblyLinearVelocity
		if v.Y < -fall then
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, -fall, v.Z)
		end
	end)
end

return PowerController
