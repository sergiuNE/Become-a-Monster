-- Gegenereerd door map/to_studio.py uit lighting.py. Niet met de hand aanpassen.
return function()
local L = game:GetService("Lighting")
local skipped = {}
local function try(n, f) if not pcall(f) then table.insert(skipped, n) end end

-- Technology is expected to fail from plugin context (RobloxScript capability). It is attempted anyway so the report names it.
try("Technology", function() L.Technology = Enum.Technology.Future end)
try("ClockTime", function() L.ClockTime = 17.1 end)
try("GeographicLatitude", function() L.GeographicLatitude = 41 end)
try("Brightness", function() L.Brightness = 2.1 end)
try("ExposureCompensation", function() L.ExposureCompensation = 0.22 end)
try("EnvironmentDiffuseScale", function() L.EnvironmentDiffuseScale = 0.5 end)
try("EnvironmentSpecularScale", function() L.EnvironmentSpecularScale = 0.45 end)
try("ShadowSoftness", function() L.ShadowSoftness = 0.5 end)
try("Ambient", function() L.Ambient = Color3.fromRGB(46, 40, 44) end)
try("OutdoorAmbient", function() L.OutdoorAmbient = Color3.fromRGB(116, 100, 96) end)
try("ColorShift_Top", function() L.ColorShift_Top = Color3.fromRGB(38, 22, 6) end)
try("ColorShift_Bottom", function() L.ColorShift_Bottom = Color3.fromRGB(8, 6, 14) end)
try("GlobalShadows", function() L.GlobalShadows = true end)

-- CLEAR BY CLASS, NOT BY NAME. A Roblox place ships with its own Sky,
-- Atmosphere, Bloom, SunRays and DepthOfField, so an applier that only
-- deletes the instances it named itself leaves TWO of each in Lighting,
-- fighting. SKILL.md has said so since the farm map had exactly that;
-- this file was still clearing by name, so it had the defect its own
-- skill file documents.
for _, c in ipairs(L:GetChildren()) do
	if c:IsA("Sky") or c:IsA("Atmosphere") or c:IsA("PostEffect") then c:Destroy() end
end

-- ATMOSPHERE DOES NOTHING WITHOUT A SKY. Roblox requires at least one
-- Sky in Lighting for Atmosphere to affect the scene.
local sky = Instance.new("Sky")
sky.Name = "MapSky"
sky.SunAngularSize = 21
sky.StarCount = 0
sky.CelestialBodiesShown = true
sky.Parent = L

local atm = Instance.new("Atmosphere")
atm.Name = "MapAtmosphere"
atm.Density = 0.15
atm.Offset = 0.15
atm.Glare = 0.45
atm.Haze = 0.9
atm.Color = Color3.fromRGB(255, 226, 190)
atm.Decay = Color3.fromRGB(150, 122, 128)
atm.Parent = L

local bloom = Instance.new("BloomEffect")
bloom.Name = "MapBloom"
bloom.Intensity = 0.75 bloom.Size = 26 bloom.Threshold = 0.86
bloom.Parent = L

local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "MapCC"
cc.Brightness = 0.0 cc.Contrast = 0.14 cc.Saturation = 0.2
cc.TintColor = Color3.fromRGB(255, 246, 232)
cc.Parent = L

local sr = Instance.new("SunRaysEffect")
sr.Name = "MapSunRays"
sr.Intensity = 0.14 sr.Spread = 0.86
sr.Parent = L

return "lighting applied. could not set: " .. (#skipped > 0 and table.concat(skipped, ", ") or "nothing")
end
