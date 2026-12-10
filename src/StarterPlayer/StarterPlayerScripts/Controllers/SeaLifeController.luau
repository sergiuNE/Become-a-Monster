--!strict
-- Zeeleven: vissen uit ReplicatedStorage.SeaLife zwemmen rondjes in diep water rond de eilanden.
-- Alleen client en puur cosmetisch: faalt het, dan merkt de gameplay niets.
-- Performance: dichtbij geanimeerd (FishPlayer), verder alleen bewegen, heel ver weg uit de wereld.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local SeaLifeController = {}

type Fish = {
	model: Model,
	root: BasePart,
	offset: CFrame,
	player: any?,
	center: Vector3,
	radius: number,
	angle: number,
	angSpeed: number,
	depth: number,
	phase: number,
	shown: boolean,
}

local function findHead(m: Model, root: BasePart): Vector3
	for _, n in { "Head", "Jaw", "Body1" } do
		local p = m:FindFirstChild(n, true)
		if p and p:IsA("BasePart") and p ~= root then
			local v = root.CFrame:VectorToObjectSpace(p.Position - root.Position)
			v = Vector3.new(v.X, 0, v.Z)
			if v.Magnitude > 0.05 then
				return v.Unit
			end
		end
	end
	return Vector3.new(0, 0, -1)
end

function SeaLifeController.init()
	local C = Config.SeaLife
	local lib = ReplicatedStorage:WaitForChild("SeaLife", 30)
	local kit = ReplicatedStorage:WaitForChild("FishKit", 30)
	if not lib or not kit then
		return
	end
	local FishPlayer = require(kit:WaitForChild("FishPlayer") :: ModuleScript) :: any

	local spots =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SeaSpots") :: ModuleScript) :: { { number } }

	local rng = Random.new()
	local folder = Instance.new("Folder")
	folder.Name = "SeaLife"
	folder.Parent = workspace
	local fish: { Fish } = {}

	for name, spec in C.fish do
		local src = lib:FindFirstChild(name)
		local anim = kit:FindFirstChild(name .. "Anim")
		if not (src and src:IsA("Model")) then
			continue
		end
		for _ = 1, spec[1] do
			-- vast zwemrondje (SeaSpots), grote vissen alleen op ruime plekken
			local spot = spots[rng:NextInteger(1, #spots)]
			for _ = 1, 10 do
				if spot[3] >= spec[2] * 0.8 then
					break
				end
				spot = spots[rng:NextInteger(1, #spots)]
			end
			local center = Vector3.new(spot[1], C.waterY, spot[2])
			local radius = rng:NextNumber(0.55, 1) * spot[3]
			local m = src:Clone()
			local root = (m.PrimaryPart or m:FindFirstChild("RootPart", true)) :: BasePart?
			if not root then
				m:Destroy()
				continue
			end
			m.PrimaryPart = root
			local _, size = m:GetBoundingBox()
			local longest = math.max(size.X, size.Y, size.Z)
			if longest > 0 then
				m:ScaleTo(m:GetScale() * spec[2] / longest)
			end
			local head = findHead(m, root)
			local f: Fish = {
				model = m,
				root = root,
				offset = CFrame.lookAt(Vector3.zero, head):Inverse(),
				player = nil,
				center = center,
				radius = radius,
				angle = rng:NextNumber(0, math.pi * 2),
				angSpeed = (spec[3] / radius) * (if rng:NextNumber() < 0.5 then -1 else 1),
				depth = rng:NextNumber(C.swimDepth[1], C.swimDepth[2]) + spec[2] * 0.15,
				phase = rng:NextNumber(0, 10),
				shown = true,
			}
			if anim and anim:IsA("ModuleScript") then
				local ok, p = pcall(FishPlayer.new, m, anim)
				if ok then
					f.player = p
					pcall(function()
						p:Play(if name == "ReefClownfish" or name == "Seahorse" then "Idle" else "Swim", 0)
					end)
				end
			end
			m.Parent = folder
			table.insert(fish, f)
		end
	end

	-- zeemonsters (server beweegt ze): hier alleen de zwem-animatie
	local monsters: { [Model]: any } = {}
	local function bindMonster(m: Instance)
		if not m:IsA("Model") then
			return
		end
		local anim = kit:FindFirstChild((m:GetAttribute("Kind") :: string? or m.Name) .. "Anim")
		if anim and anim:IsA("ModuleScript") then
			local ok, p = pcall(FishPlayer.new, m, anim)
			if ok then
				pcall(function()
					p:Play("Swim", 0)
				end)
				monsters[m] = p
			end
		end
	end
	task.spawn(function()
		local mf = workspace:WaitForChild("SeaMonsters", 60)
		if mf then
			for _, m in mf:GetChildren() do
				bindMonster(m)
			end
			mf.ChildAdded:Connect(function(m)
				task.wait(0.2)
				bindMonster(m)
			end)
			mf.ChildRemoved:Connect(function(m)
				monsters[m :: Model] = nil
			end)
		end
	end)

	local cam = workspace.CurrentCamera
	RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.1)
		local camPos = cam.CFrame.Position
		local now = os.clock()
		for m, p in monsters do
			local pv = m.PrimaryPart
			if pv and (pv.Position - camPos).Magnitude < C.animDistance then
				p:Step(dt)
			end
		end
		for _, f in fish do
			f.angle += f.angSpeed * dt
			local a = f.angle
			local pos = f.center
				+ Vector3.new(
					math.cos(a) * f.radius,
					-f.depth + math.sin(now * 0.8 + f.phase) * 0.6,
					math.sin(a) * f.radius
				)
			local dist = (pos - camPos).Magnitude
			if dist > C.hideDistance then
				if f.shown then
					f.shown = false
					f.model.Parent = nil
				end
				continue
			elseif not f.shown then
				f.shown = true
				f.model.Parent = folder
			end
			-- bewegingsrichting = raaklijn aan de cirkel
			local s = if f.angSpeed > 0 then 1 else -1
			local dir = Vector3.new(-math.sin(a) * s, 0, math.cos(a) * s)
			local cf = CFrame.lookAt(pos, pos + dir) * f.offset
			local p = f.player
			if p and dist < C.animDistance then
				p:Step(dt)
				f.root.CFrame = cf * (p.RootCF or CFrame.identity)
			else
				f.root.CFrame = cf
			end
		end
	end)

	print(("[SeaLife] %d vissen"):format(#fish))
end

return SeaLifeController
