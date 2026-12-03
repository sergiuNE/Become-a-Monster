--!strict
-- Alle geluid van de game, op een plek. Speelt op ROL via Sfx (nooit een asset-id hier).
-- Muziek: vrolijke hub-loop + bosgeluiden; dichtbij een baas wordt het baasmuziek.
-- Daarnaast de "zonder geluid"-regel: fouten en respawn krijgen een flits of schok,
-- zodat elk moment ook op mute te lezen is (de rest zit al in Combat/Candy/Brew).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)
local Config = require(ReplicatedStorage.Shared.Config)
local Sfx = require(ReplicatedStorage.Shared.Sfx)

local player = Players.LocalPlayer
local SoundController = {}

local BOSS_MUSIC_RANGE = 90 -- studs tot een baas waarbinnen de baasmuziek begint
local FADE = 1.2

local gui: ScreenGui
local shakeUntil = 0

local function fadeTo(sound: Sound?, volume: number)
	if sound then
		TweenService:Create(sound, TweenInfo.new(FADE), { Volume = volume }):Play()
	end
end

local function flash(color: Color3, strength: number)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 1 - strength
	f.BorderSizePixel = 0
	f.Parent = gui
	TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
	task.delay(0.45, function()
		f:Destroy()
	end)
end

local function anchorAt(pos: Vector3): Part
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.one
	a.Position = pos
	a.Parent = workspace
	task.delay(4, function()
		a:Destroy()
	end)
	return a
end

local function isBoss(model: Instance?): boolean
	local def = model and Config.Creatures[model.Name]
	return def ~= nil and def.boss == true
end

function SoundController.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "MuteFeedback"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	task.spawn(Sfx.preload)

	-- Muziek en sfeer
	local hub = Sfx.play("music_hub")
	local boss = Sfx.play("music_boss")
	local hubVol = hub and hub.Volume or 0
	local bossVol = boss and boss.Volume or 0
	if boss then
		boss.Volume = 0
	end
	Sfx.play("ambience")
	local inBoss = false
	task.spawn(function()
		while true do
			task.wait(1)
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local near = false
			local folder = workspace:FindFirstChild("Creatures")
			if hrp and folder then
				for _, m in folder:GetChildren() do
					if isBoss(m) and m:IsA("Model") and m.PrimaryPart then
						if (m.PrimaryPart.Position - hrp.Position).Magnitude < BOSS_MUSIC_RANGE then
							near = true
							break
						end
					end
				end
			end
			if near ~= inBoss then
				inBoss = near
				fadeTo(hub, if near then 0 else hubVol)
				fadeTo(boss, if near then bossVol else 0)
			end
		end
	end)

	-- Snoep
	Net.get("CandyPop").OnClientEvent:Connect(function(pos: Vector3)
		Sfx.play("candy_pickup", anchorAt(pos), 0.12)
	end)

	-- Gevecht
	Net.get("Swing").OnClientEvent:Connect(function(who: Player)
		local char = who.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		Sfx.play("sword_swing", hrp, 0.1)
	end)
	local lastRoar = 0
	Net.get("CreatureHit").OnClientEvent:Connect(function(model: Model)
		local root = model and model.PrimaryPart
		Sfx.play("hit", root, 0.15)
		if isBoss(model) and os.clock() - lastRoar > 8 then
			lastRoar = os.clock()
			Sfx.play("boss_roar", root, 0.05)
		end
	end)
	Net.get("CreatureDefeated").OnClientEvent:Connect(function(pos: Vector3)
		Sfx.play("poof", anchorAt(pos), 0.1)
	end)
	Net.get("PowerBoost").OnClientEvent:Connect(function()
		Sfx.play("orb_pickup")
	end)
	Net.get("Tamed").OnClientEvent:Connect(function()
		Sfx.play("tame")
	end)

	-- Brouwen en transformeren
	Net.get("BrewResult").OnClientEvent:Connect(function(name: string?)
		if name then
			Sfx.play("brew")
			task.delay(1.2, function()
				Sfx.play("reveal")
			end)
		else
			Sfx.play("ui_error")
			flash(Color3.fromRGB(255, 70, 70), 0.3)
			shakeUntil = os.clock() + 0.15
		end
	end)
	player:GetAttributeChangedSignal("Monster"):Connect(function()
		Sfx.play("transform")
	end)

	-- Winkel
	Net.get("ShopResult").OnClientEvent:Connect(function(ok: boolean)
		if ok then
			Sfx.play("purchase")
		else
			Sfx.play("ui_error")
			flash(Color3.fromRGB(255, 70, 70), 0.3)
			shakeUntil = os.clock() + 0.15
		end
	end)

	-- Elke knop in elke UI klikt.
	local pg = player:WaitForChild("PlayerGui")
	local function hookButton(d: Instance)
		if d:IsA("GuiButton") then
			d.Activated:Connect(function()
				Sfx.play("ui_click", nil, 0.05)
			end)
		end
	end
	for _, d in pg:GetDescendants() do
		hookButton(d)
	end
	pg.DescendantAdded:Connect(hookButton)

	-- Respawn op mute: witte flits zodat je ziet dat je opnieuw begint.
	player.CharacterAdded:Connect(function()
		flash(Color3.new(1, 1, 1), 0.7)
		Sfx.play("poof")
	end)

	-- Kleine schok bij een fout
	local camera = workspace.CurrentCamera
	RunService.RenderStepped:Connect(function()
		if os.clock() < shakeUntil then
			camera.CFrame *= CFrame.new((math.random() - 0.5) * 0.25, 0, 0)
		end
	end)
end

return SoundController
