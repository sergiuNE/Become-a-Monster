--!strict
-- Wezens en huisdieren leven: lopen = huppen + waggelen + voorover leunen, stilstaan = rustig ademen.
-- Zet alleen Motor6D.Transform van "VisualMotor" (lokaal, geen netwerk, de botsing blijft gelijk).
-- Ver weg = niet animeren (prestaties op mobiel).

local RunService = game:GetService("RunService")

local CreatureAnimController = {}

local MAX_DIST = 160
type Entry = { motor: Motor6D, root: BasePart, phase: number, scale: number, flyer: boolean, seed: number }

local entries: { [Model]: Entry } = {}

local function track(m: Instance)
	if not m:IsA("Model") then
		return
	end
	task.spawn(function()
		local root = m:WaitForChild("HumanoidRootPart", 5) :: BasePart?
		local motor = root and root:WaitForChild("VisualMotor", 5) :: Motor6D?
		if not root or not motor or not m.Parent then
			return
		end
		entries[m] = {
			motor = motor,
			root = root,
			phase = math.random() * 6,
			scale = (m:GetAttribute("AnimScale") :: number?) or 3,
			flyer = m.Name == "BatBuddy" or string.find(m.Name, "BatBuddy") ~= nil,
			seed = math.random() * 10,
		}
		m.AncestryChanged:Connect(function()
			if not m:IsDescendantOf(workspace) then
				entries[m] = nil
			end
		end)
	end)
end

local function watch(folderName: string)
	task.spawn(function()
		local f = workspace:WaitForChild(folderName, 30)
		if not f then
			return
		end
		for _, m in f:GetChildren() do
			track(m)
		end
		f.ChildAdded:Connect(track)
	end)
end

function CreatureAnimController.init()
	watch("Creatures")
	watch("Pets")
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera.CFrame.Position
		local t = os.clock()
		for m, e in entries do
			local pos = e.root.Position
			if (pos - cam).Magnitude > MAX_DIST then
				continue
			end
			local v = e.root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local s = e.scale
			if m:GetAttribute("Dizzy") then
				-- duizelig: wiebelen in een rondje
				e.motor.Transform = CFrame.Angles(math.sin(t * 6) * 0.25, 0, math.cos(t * 6) * 0.25)
			elseif e.flyer then
				-- vleermuis: zweeft op en neer, kantelt in bochten
				e.motor.Transform = CFrame.new(0, s * 0.35 + math.sin(t * 5 + e.seed) * s * 0.12, 0)
					* CFrame.Angles(0, 0, math.sin(t * 10 + e.seed) * 0.12)
			elseif speed > 0.8 then
				-- lopen: huppen (abs-sinus), waggelen links-rechts, iets voorover
				e.phase += dt * (4 + speed * 0.55)
				local hop = math.abs(math.sin(e.phase)) * s * 0.14
				local waddle = math.sin(e.phase) * 0.16
				e.motor.Transform = CFrame.new(0, hop, 0) * CFrame.Angles(-0.08, 0, waddle)
			else
				-- ademen
				local breathe = math.sin(t * 2 + e.seed) * s * 0.02
				e.motor.Transform = CFrame.new(0, breathe, 0) * CFrame.Angles(0, math.sin(t * 0.7 + e.seed) * 0.06, 0)
			end
		end
	end)
end

return CreatureAnimController
