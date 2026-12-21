--!strict
-- Eigen huis (client): koopscherm als je huis nog op slot zit, en vissen die zwemmen in de aquaria.
-- De server beslist (HomeService); hier alleen tonen en vragen. Vissen zijn puur cosmetisch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)
local M = require(ReplicatedStorage:WaitForChild("FolkStudUI")) :: any

local HomeController = {}
local player = Players.LocalPlayer
local PAL = UiBits.PAL

-- ---------- koopscherm ----------
local function buildShop(pg: Instance)
	local gui, win, close = UiBits.window2(pg, "FolkHome", 600, 420, "My Home", Config.Icons.home, true)
	close.Activated:Connect(function()
		M.show(gui, false)
	end)
	UiBits.sticker(win, Config.Icons.home, 150, UDim2.fromOffset(120, 160), 5)
	local l1 = UiBits.label(win, "YOUR OWN ISLAND!", 34, UDim2.fromOffset(380, 100), 6)
	local l2 = UiBits.label(win, "Farm for your pets", 24, UDim2.fromOffset(380, 150), 6)
	local l3 = UiBits.label(win, "+ aquarium + candy", 24, UDim2.fromOffset(380, 185), 6)
	local prog = UiBits.label(win, "", 26, UDim2.fromOffset(380, 240), 6, Color3.fromHex("FFE14A"))
	local buy = UiBits.gloss(win, "Buy", UDim2.fromOffset(300, 345), 340, 80, PAL.lime, 40, "BUY", 40)
	local buyLbl = buy:FindFirstChild("Label", true) :: TextLabel?
	buy.Activated:Connect(function()
		Net.get("HomeRequest"):FireServer("buy")
	end)
	for _, l in { l1, l2, l3 } do
		l.TextColor3 = Color3.new(1, 1, 1)
	end

	Net.get("HomeState").OnClientEvent:Connect(function(info: any)
		if type(info) ~= "table" then
			return
		end
		if info.unlocked then
			if gui.Enabled then
				M.show(gui, false)
			end
			return
		end
		local free = info.have >= info.need
		prog.Text = ("Monsters: %d/%d = FREE"):format(math.min(info.have, info.need), info.need)
		if buyLbl then
			buyLbl.Text = if free then "GET IT FREE" else "BUY " .. Format.short(info.price) .. " CANDY"
		end
		if not gui.Enabled then
			local ui = require(script.Parent.UiController) :: any
			if ui.toggle then
				ui.toggle("FolkHome")
			else
				M.show(gui, true)
			end
		end
	end)
	return gui
end

-- ---------- vissen in de aquaria ----------
type Swimmer = {
	model: Model,
	root: BasePart,
	offset: CFrame,
	player: any?,
	water: BasePart,
	phase: number,
	speed: number,
	rx: number,
	rz: number,
	y: number,
}

-- kop van de vis t.o.v. de root (zelfde aanpak als SeaLifeController)
local function headDir(m: Model, root: BasePart): Vector3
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

local function startAquaria()
	local homes = workspace:WaitForChild("Homes", 60)
	local kit = ReplicatedStorage:FindFirstChild("FishKit")
	local FishPlayer = if kit and kit:FindFirstChild("FishPlayer")
		then require(kit:FindFirstChild("FishPlayer") :: ModuleScript) :: any
		else nil
	if not homes then
		return
	end
	local swimmers: { [Model]: Swimmer } = {}
	local rng = Random.new()

	local function add(m: Instance)
		if not m:IsA("Model") or swimmers[m] then
			return
		end
		local folder = m.Parent
		local aq = folder and folder.Parent
		local water = aq and aq:FindFirstChild("TankWater")
		if not (water and water:IsA("BasePart")) then
			return
		end
		local root = (m.PrimaryPart or m:FindFirstChild("RootPart", true)) :: BasePart?
		if not root then
			return
		end
		local s = water.Size
		local long = (m:GetAttribute("Len") :: number?) or 4
		local f: Swimmer = {
			model = m,
			root = root,
			offset = CFrame.lookAt(Vector3.zero, headDir(m, root)):Inverse(),
			player = nil,
			water = water,
			phase = rng:NextNumber(0, math.pi * 2),
			speed = rng:NextNumber(0.35, 0.7) * (if rng:NextNumber() < 0.5 then -1 else 1),
			rx = math.max(1, s.X / 2 - long * 0.6 - 1),
			rz = math.max(0.5, s.Z / 2 - long * 0.6 - 1),
			y = rng:NextNumber(-0.3, 0.3) * (s.Y - long),
		}
		swimmers[m] = f
		local anim = kit and kit:FindFirstChild(((m:GetAttribute("Kind") :: string?) or m.Name) .. "Anim")
		if FishPlayer and anim then
			local ok, p = pcall(FishPlayer.new, m, anim)
			if ok then
				f.player = p
				pcall(function()
					p:Play("Swim", 0)
				end)
			end
		end
		m.AncestryChanged:Connect(function()
			if not m:IsDescendantOf(workspace) then
				swimmers[m] = nil
			end
		end)
	end

	-- streaming: een vis kan er al zijn voor zijn onderdelen of het water; daarom elke seconde opnieuw kijken
	task.spawn(function()
		while true do
			for _, home in homes:GetChildren() do
				local aq = home:FindFirstChild("Aquarium")
				local sw = aq and aq:FindFirstChild("Swimmers")
				if sw then
					for _, m in sw:GetChildren() do
						if not swimmers[m :: Model] then
							add(m)
						end
					end
				end
			end
			task.wait(1)
		end
	end)

	-- rondjes zwemmen; alleen vlakbij (mobiel)
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local cam = workspace.CurrentCamera.CFrame.Position
		for _, f in swimmers do
			local c = f.water.CFrame
			if (c.Position - cam).Magnitude > 220 then
				continue
			end
			local a = f.phase + t * f.speed
			local function at(x: number): Vector3
				return c:PointToWorldSpace(
					Vector3.new(math.cos(x) * f.rx, f.y + math.sin(x * 2 + f.phase) * 0.6, math.sin(x) * f.rz)
				)
			end
			local p = at(a)
			local ahead = at(a + 0.05 * math.sign(f.speed))
			local cf = CFrame.lookAt(p, ahead) * f.offset
			local fp = f.player
			if fp then
				fp:Step(dt)
				f.root.CFrame = cf * (fp.RootCF or CFrame.identity)
			else
				f.root.CFrame = cf
			end
		end
	end)
end

function HomeController.init()
	local pg = player:WaitForChild("PlayerGui")
	local gui = buildShop(pg)
	task.spawn(startAquaria)
	local ui = require(script.Parent.UiController) :: any
	local waited = 0
	while not ui.register and waited < 10 do
		waited += task.wait(0.1)
	end
	if ui.register then
		ui.register("FolkHome", gui)
	end
end

return HomeController
