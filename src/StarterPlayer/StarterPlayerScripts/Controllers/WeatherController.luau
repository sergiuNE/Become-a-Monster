--!strict
-- Weer tekenen (de server kiest, zie WeatherService). Alles gaat zacht over in Config.Weather.transitionSeconds:
--   licht, atmosfeer, kleur, wolken, regendruppels rond de camera en het regengeluid.
-- Bliksem = korte dubbele flits en een donder iets later. Nooit pikdonker.
-- Bij elk nieuw weer een korte melding wat het doet ("CANDY RAIN!", "GOLDEN CREATURES!").

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Sfx = require(ReplicatedStorage.Shared.Sfx)
local SoundBank = require(ReplicatedStorage.Shared.SoundBank)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local W = Config.Weather
local player = Players.LocalPlayer
local WeatherController = {}

local hex = Color3.fromHex
local BANNERS = {
	Rain = { "CANDY RAIN!", "Candy falls from the sky", hex("7FD4FF") },
	Storm = { "THUNDERSTORM!", "Lots of candy rain", hex("C9A6FF") },
	Fog = { "MAGIC FOG!", "Golden creatures give 3x candy", hex("FFE14A") },
	Clear = { "SUNNY AGAIN!", "", hex("FFC24A") },
}

local function tw(o: Instance, t: number, props: { [string]: any })
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), props):Play()
end

function WeatherController.init()
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Parent = Lighting
	end
	local ccx = cc :: ColorCorrectionEffect
	-- de map zelf = helder weer
	local base = {
		brightness = Lighting.Brightness,
		density = atmo and atmo.Density or 0.3,
		haze = atmo and atmo.Haze or 1,
		sat = ccx.Saturation,
		tint = ccx.TintColor,
		ccBright = ccx.Brightness,
	}
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if not clouds then
		local c = Instance.new("Clouds")
		c.Cover = 0
		c.Density = 0.5
		c.Color = hex("E8E0F5")
		c.Parent = workspace.Terrain
		clouds = c
	end
	local cl = clouds :: Clouds
	local baseCover = cl.Cover

	-- regen rond de camera
	local rainPart = Instance.new("Part")
	rainPart.Name = "RainEmitter"
	rainPart.Anchored = true
	rainPart.CanCollide = false
	rainPart.CanQuery = false
	rainPart.CanTouch = false
	rainPart.Transparency = 1
	rainPart.Size = Vector3.new(60, 1, 60)
	rainPart.Parent = workspace -- alleen op deze client
	local drops = Instance.new("ParticleEmitter")
	drops.Name = "Drops"
	drops.Rate = 0
	drops.Lifetime = NumberRange.new(0.9, 1.2)
	drops.Speed = NumberRange.new(75, 90)
	drops.EmissionDirection = Enum.NormalId.Bottom
	drops.Acceleration = Vector3.new(4, 0, 2)
	drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	drops.Size = NumberSequence.new(0.9)
	drops.Squash = NumberSequence.new(3) -- positief = lange verticale streep
	drops.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	drops.Color = ColorSequence.new(hex("E6F0FF"))
	drops.Transparency = NumberSequence.new(0.2)
	drops.LightEmission = 0.5
	drops.Parent = rainPart
	local rateMult = if UserInputService.TouchEnabled then 0.5 else 1 -- telefoons: minder druppels
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if cam then
			rainPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 40, 0))
		end
	end)

	local rainSound: Sound? = nil
	local function setRainSound(level: number)
		local full = SoundBank.weather_rain.volume
		if level > 0 and not rainSound then
			local s = Sfx.play("weather_rain")
			if s then
				s.Volume = 0
				rainSound = s
			end
		end
		local s = rainSound
		if s then
			tw(s, 6, { Volume = full * math.min(level, 1.4) })
			if level == 0 then
				task.delay(6.1, function()
					if rainSound == s and s.Volume <= 0.01 then
						Sfx.stop(s)
						rainSound = nil
					end
				end)
			end
		end
	end

	-- melding
	local gui = UiBits.new("ScreenGui", {
		Name = "WeatherBanner",
		ResetOnSpawn = false,
		DisplayOrder = 20,
		IgnoreGuiInset = true,
	}, player:WaitForChild("PlayerGui"))
	local function banner(id: string)
		local b = BANNERS[id]
		if not b then
			return
		end
		local holder = UiBits.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(10, 10),
			BackgroundTransparency = 1,
		}, gui)
		local sc = UiBits.new("UIScale", { Scale = 0 }, holder)
		local v = workspace.CurrentCamera.ViewportSize
		local fit = math.clamp(v.Y / 900, 0.6, 1)
		UiBits.label(holder, b[1], 64, UDim2.fromOffset(0, 0), 5, b[3])
		if b[2] ~= "" then
			UiBits.label(holder, b[2], 28, UDim2.fromOffset(0, 52), 5)
		end
		TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = fit }):Play()
		task.delay(3.4, function()
			TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
				:Play()
			task.delay(0.35, function()
				holder:Destroy()
			end)
		end)
	end

	local function apply(id: string, first: boolean)
		local look = W.looks[id]
		local t = if first then 0.01 else W.transitionSeconds
		local brightness = if look then look.brightness else base.brightness
		tw(Lighting, t, { Brightness = brightness })
		if atmo then
			tw(atmo, t, {
				Density = if look then look.density else base.density,
				Haze = if look then look.haze else base.haze,
			})
		end
		tw(ccx, t, {
			Saturation = if look then look.sat else base.sat,
			TintColor = if look then look.tint else base.tint,
		})
		local rain = if look then look.rain else 0
		tw(cl, t, { Cover = if rain > 0 then 0.55 + rain * 0.12 else baseCover })
		-- druppels beginnen pas als de lucht al wat grijs is
		task.delay(if rain > 0 and not first then t * 0.35 else 0, function()
			if workspace:GetAttribute("Weather") == id then
				tw(drops, if first then 0.01 else 8, { Rate = rain * 380 * rateMult })
			end
		end)
		setRainSound(rain)
		if not first then
			banner(id)
		end
	end

	local function flash()
		local b0 = base.ccBright
		task.spawn(function()
			for i = 1, 2 do
				ccx.Brightness = b0 + (if i == 1 then 0.45 else 0.3)
				tw(ccx, 0.12, { Brightness = b0 })
				task.wait(0.16)
			end
		end)
		task.delay(0.5 + math.random() * 0.9, function()
			local s = Sfx.play("weather_thunder", nil, 0.12)
			if s then
				s.Volume = SoundBank.weather_thunder.volume
			end
		end)
	end

	apply((workspace:GetAttribute("Weather") :: string?) or "Clear", true)
	workspace:GetAttributeChangedSignal("Weather"):Connect(function()
		apply((workspace:GetAttribute("Weather") :: string?) or "Clear", false)
	end)
	workspace:GetAttributeChangedSignal("Lightning"):Connect(flash)
end

return WeatherController
