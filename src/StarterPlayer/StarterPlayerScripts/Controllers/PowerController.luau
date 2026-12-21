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
	-- Touch: alleen de springknop telt (een vinger op de joystick liet je anders opstijgen). Roblox stuurt
	-- JumpRequest steeds opnieuw zolang de knop ingedrukt is.
	local lastJump = 0
	UserInputService.JumpRequest:Connect(function()
		local t = os.clock()
		if t - lastJump > 0.2 then
			freshPress = true
		end
		lastJump = t
	end)
	-- de springknop op het scherm zelf: ingedrukt = omhoog, losgelaten = zakken (werkt ook als JumpRequest
	-- niet blijft komen)
	task.spawn(function()
		local pg = player:WaitForChild("PlayerGui")
		local hooked: { [Instance]: boolean } = {}
		local function hook(o: Instance)
			if o.Name ~= "JumpButton" or not o:IsA("GuiObject") or hooked[o] then
				return
			end
			hooked[o] = true
			local function isPress(input: InputObject): boolean
				return input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
			end
			o.InputBegan:Connect(function(input)
				if isPress(input) then
					holding = true
					freshPress = true
					-- ook als de vinger van de knop af schuift telt het loslaten
					input:GetPropertyChangedSignal("UserInputState"):Connect(function()
						if input.UserInputState == Enum.UserInputState.End then
							holding = false
						end
					end)
				end
			end)
			o.InputEnded:Connect(function(input)
				if isPress(input) then
					holding = false
				end
			end)
		end
		for _, d in pg:GetDescendants() do
			hook(d)
		end
		pg.DescendantAdded:Connect(hook)
	end)
	local function jumpHeld(): boolean
		return holding or os.clock() - lastJump < 0.2
	end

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

	local downRay = RaycastParams.new()
	downRay.FilterType = Enum.RaycastFilterType.Exclude
	RunService.Heartbeat:Connect(function()
		local fall = player:GetAttribute("FallSpeed") :: number?
		local fly = player:GetAttribute("FlyUp") :: number?
		if fall == nil then
			return
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then
			return
		end
		local held = jumpHeld()
		local v = hrp.AssemblyLinearVelocity
		if fly and held then
			-- vliegen: omhoog tot het plafond, daar blijven hangen
			downRay.FilterDescendantsInstances = { char :: Model }
			local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -200, 0), downRay)
			local height = if hit then hrp.Position.Y - hit.Position.Y else 0
			if hum.FloorMaterial ~= Enum.Material.Air then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, if height < Config.FlyCeiling then fly else 0, v.Z)
		elseif (fly or held) and v.Y < -fall then
			-- vliegen: altijd rustig zakken; zweven/glijden: zolang je springen vasthoudt
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, -fall, v.Z)
		end
	end)

	-- vleugels van alle spelers klapperen (Motor6D.Transform moet in Stepped)
	RunService.Stepped:Connect(function()
		local t = os.clock()
		for _, p in Players:GetPlayers() do
			local fx = p.Character and p.Character:FindFirstChild("PowerFx")
			if fx then
				for _, d in fx:GetDescendants() do
					if d:IsA("Motor6D") and d.Name == "WingMotor" then
						local side = (d:GetAttribute("Side") :: number?) or 1
						d.Transform = CFrame.Angles(0, side * (0.35 + math.sin(t * 9) * 0.55), 0)
					end
				end
			end
		end
	end)
end

return PowerController
