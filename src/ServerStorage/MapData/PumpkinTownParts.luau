-- Gegenereerd door map/to_studio.py uit emit.py. Niet met de hand aanpassen.
return function()
-- PumpkinTown: built from spec by roblox-map. DO NOT HAND-EDIT.
-- Regenerate with:  python emit.py pumpkin_town --lua
-- 119 parts, profile default
local ws = game:GetService("Workspace")
local old = ws:FindFirstChild("PumpkinTown")
if old then old:Destroy() end

local root = Instance.new("Model")
root.Name = "PumpkinTown"

local function part(class, name, sx, sy, sz, x, y, z, yaw, r, g, b, mat, solid, vis)
	local p = Instance.new(class)
	p.Name = name
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0)
	p.Anchored = true
	p.CanCollide = solid
	p.Transparency = vis and 0 or 1
	p.Color = Color3.fromRGB(r, g, b)
	p.Material = Enum.Material[mat]
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = root
	return p
end

part("Part", "FountainBase", 26, 6, 26, 0, 81, 0, 0, 255, 140, 30, "SmoothPlastic", true, true)  -- landmark
part("Part", "FountainPumpkin", 12, 12, 12, 0, 90, 0, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- landmark
part("Part", "DailyChest", 8, 6, 6, -26, 81, 22, 0, 255, 200, 40, "SmoothPlastic", true, true)  -- prop
part("Part", "Leaderboard1", 20, 19, 4, -30, 87.5, -30, 45, 120, 60, 200, "SmoothPlastic", true, true)  -- prop
part("Part", "Leaderboard2", 20, 19, 4, 30, 87.5, -30, 315, 120, 60, 200, "SmoothPlastic", true, true)  -- prop
part("Part", "PotionLabHouse", 40, 34, 34, 0, 115, -141, 0, 110, 50, 170, "SmoothPlastic", true, true)  -- landmark
part("Part", "BigGreenCauldron", 16, 10, 16, 22, 103, -117, 0, 40, 40, 60, "SmoothPlastic", true, true)  -- landmark
part("Part", "GalleryHall", 48, 22, 34, 143, 85, -10, 0, 240, 230, 210, "SmoothPlastic", true, true)  -- landmark
part("Part", "BigCauldron", 28, 16, 28, -146, 78, -20, 0, 50, 40, 70, "SmoothPlastic", true, true)  -- landmark
part("Part", "ShopStall", 22, 14, 14, 0, 81, 131, 0, 255, 90, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "RollStart", 12, 1, 12, -125, 130.5, 120, 0, 255, 170, 0, "SmoothPlastic", true, true)  -- activity
part("Part", "GateGlowArch", 26, 24, 4, -205, 70, 0, 90, 255, 60, 60, "SmoothPlastic", false, true)  -- gate
part("Part", "GateMoonArch", 26, 24, 4, 0, 70, -215, 0, 255, 60, 60, "SmoothPlastic", false, true)  -- gate
part("Part", "GateFrostArch", 26, 24, 4, 210, 70, 0, 90, 255, 60, 60, "SmoothPlastic", false, true)  -- gate
part("Part", "GateCandyArch", 26, 24, 4, 150, 70, 150, 45, 255, 60, 60, "SmoothPlastic", false, true)  -- gate
part("Part", "CityBridgeGate", 14, 3, 30, -60, 59.5, 195, 320, 140, 90, 50, "SmoothPlastic", true, true)  -- gate
part("Part", "PumpkinPlaza1", 4, 4, 4, 18.6, 80, 3.8, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinPlaza2", 4, 4, 4, 10.5, 80, 15.8, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinPlaza3", 4, 4, 4, -3.8, 80, 18.6, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinPlaza4", 4, 4, 4, -15.8, 80, 10.5, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinPlaza5", 4, 4, 4, -18.6, 80, -3.8, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinPlaza6", 4, 4, 4, -10.5, 80, -15.8, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinPlaza7", 4, 4, 4, 3.8, 80, -18.6, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinPlaza8", 4, 4, 4, 15.8, 80, -10.5, 0, 255, 120, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "BottlePotionLab1", 2, 3, 2, 36, 99.5, -117, 0, 80, 255, 80, "SmoothPlastic", true, true)  -- prop
part("Part", "BottlePotionLab2", 2, 3, 2, 30.7, 99.5, -106.1, 0, 80, 255, 80, "SmoothPlastic", true, true)  -- prop
part("Part", "BottlePotionLab3", 2, 3, 2, 18.9, 99.5, -103.4, 0, 80, 255, 80, "SmoothPlastic", true, true)  -- prop
part("Part", "BottlePotionLab4", 2, 3, 2, 9.4, 99.5, -110.9, 0, 80, 255, 80, "SmoothPlastic", true, true)  -- prop
part("Part", "BottlePotionLab5", 2, 3, 2, 9.4, 99.5, -123.1, 0, 80, 255, 80, "SmoothPlastic", true, true)  -- prop
part("Part", "BottlePotionLab6", 2, 3, 2, 18.9, 99.5, -130.6, 0, 80, 255, 80, "SmoothPlastic", true, true)  -- prop
part("Part", "BottlePotionLab7", 2, 3, 2, 30.7, 99.5, -127.9, 0, 80, 255, 80, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinCauldron1", 3, 3, 3, -126, 71.5, -20, 0, 255, 140, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinCauldron2", 3, 3, 3, -133.5, 71.5, -4.4, 0, 255, 140, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinCauldron3", 3, 3, 3, -150.5, 71.5, -0.5, 0, 255, 140, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinCauldron4", 3, 3, 3, -164, 71.5, -11.3, 0, 255, 140, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinCauldron5", 3, 3, 3, -164, 71.5, -28.7, 0, 255, 140, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinCauldron6", 3, 3, 3, -150.5, 71.5, -39.5, 0, 255, 140, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "PumpkinCauldron7", 3, 3, 3, -133.5, 71.5, -35.6, 0, 255, 140, 0, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery1", 4, 8, 4, 133.3, 78, 18.4, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery2", 4, 8, 4, 117.3, 78, 5.5, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery3", 4, 8, 4, 113.4, 78, -14.6, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery4", 4, 8, 4, 123.3, 78, -32.6, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery5", 4, 8, 4, 142.4, 78, -40, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery6", 4, 8, 4, 161.8, 78, -33.4, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery7", 4, 8, 4, 172.4, 78, -15.8, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery8", 4, 8, 4, 169.3, 78, 4.5, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "StatueGallery9", 4, 8, 4, 153.8, 78, 18, 0, 220, 220, 220, "SmoothPlastic", true, true)  -- prop
part("Part", "House1", 20, 22, 18, -104.1, 126.8, -101.4, 46, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House2", 20, 22, 18, 47.2, 91.8, -161.6, 344, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House3", 20, 22, 18, 59.3, 87.9, -42.6, 306, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House4", 20, 22, 18, -86.7, 88.5, 17.1, 101, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House5", 20, 22, 18, 22.2, 88, -72.6, 343, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House6", 20, 22, 18, -55.2, 87.9, -50.2, 48, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House7", 20, 22, 18, 21.4, 89.2, 82, 195, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House8", 20, 22, 18, 47.2, 74.4, 161.5, 196, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House9", 20, 22, 18, -62.4, 79.4, -159.4, 21, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House10", 20, 22, 18, -50.2, 85, 81.4, 148, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House11", 20, 22, 18, 48.1, 94.7, -104.8, 335, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House12", 20, 22, 18, 71.4, 68.3, 154.1, 205, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House13", 20, 22, 18, 152.2, 79.9, -72, 295, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "House14", 20, 22, 18, 164.3, 96.1, 38.5, 257, 255, 150, 60, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree1", 12, 20, 12, 86.4, 87.1, 55.7, 237, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree2", 12, 20, 12, -147.5, 130.2, -123.3, 50, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree3", 12, 20, 12, -103.5, 112.4, 163.2, 148, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree4", 12, 20, 12, 64.4, 90.8, 34.5, 242, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree5", 12, 20, 12, -147.9, 129, -99.1, 56, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree6", 12, 20, 12, -110.9, 86.7, 31.7, 106, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree7", 12, 20, 12, 180.3, 99.9, 65.8, 250, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree8", 12, 20, 12, -22.7, 82.4, -195.9, 7, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree9", 12, 20, 12, -117.5, 129.4, -125.8, 43, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree10", 12, 20, 12, -145.5, 125.5, 141.9, 134, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree11", 12, 20, 12, -102.5, 86.9, 0.4, 90, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree12", 12, 20, 12, 36.9, 80.9, -180.7, 348, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree13", 12, 20, 12, -86.3, 104.6, -143.9, 31, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree14", 12, 20, 12, -82.5, 123.7, -113.1, 36, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree15", 12, 20, 12, -171.8, 81.6, 40.7, 103, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree16", 12, 20, 12, -104.3, 121, -138.8, 37, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree17", 12, 20, 12, -86.4, 117.2, 122.4, 145, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree18", 12, 20, 12, -106.2, 124.1, 146.1, 144, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree19", 12, 20, 12, 107.2, 82.7, -114.3, 317, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree20", 12, 20, 12, -58.3, 94.6, -99.4, 30, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree21", 12, 20, 12, 73.7, 88.5, 12.9, 260, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree22", 12, 20, 12, -140.6, 84.5, 54.6, 111, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree23", 12, 20, 12, -173.4, 127.7, -96.6, 61, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree24", 12, 20, 12, 57.7, 84.1, -138, 337, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree25", 12, 20, 12, -113.2, 127.3, -77.9, 55, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree26", 12, 20, 12, -81, 91.9, -65.9, 51, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree27", 12, 20, 12, -129.3, 128.9, -136.7, 43, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree28", 12, 20, 12, -85.8, 83.6, 50.4, 120, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree29", 12, 20, 12, -29, 67, 192.8, 171, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Tree30", 12, 20, 12, -96.2, 111, -77.6, 51, 230, 110, 30, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern1", 2, 10, 2, 92.9, 80.9, -78.9, 310, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern2", 2, 10, 2, -113.5, 85.6, 55.4, 116, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern3", 2, 10, 2, -175.6, 74.7, 20.1, 97, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern4", 2, 10, 2, 41.5, 81.3, -55.7, 323, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern5", 2, 10, 2, 151.4, 95.9, 66.7, 246, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern6", 2, 10, 2, -35.8, 86.8, -98.6, 20, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern7", 2, 10, 2, -35.6, 74.2, 153, 167, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern8", 2, 10, 2, -121.2, 81.1, 16.5, 98, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern9", 2, 10, 2, -89.6, 83.2, 1.3, 91, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern10", 2, 10, 2, 72.9, 76.8, 105.1, 215, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern11", 2, 10, 2, 20.4, 71.7, 161.7, 187, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern12", 2, 10, 2, 39.8, 81, -61, 327, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern13", 2, 10, 2, -14.1, 82.5, -58.5, 14, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern14", 2, 10, 2, 77.5, 76.5, 106.3, 216, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern15", 2, 10, 2, -55, 80.8, 33, 121, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern16", 2, 10, 2, -134.7, 123.5, -68.9, 63, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern17", 2, 10, 2, 43.4, 82.7, -41.6, 314, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern18", 2, 10, 2, -79.3, 81.8, 36.3, 115, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern19", 2, 10, 2, 89.1, 81.4, -36.2, 292, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern20", 2, 10, 2, 135.8, 95.6, 49.6, 250, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern21", 2, 10, 2, 78.4, 75.7, 109.5, 216, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern22", 2, 10, 2, 120.6, 95.5, 71.5, 239, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern23", 2, 10, 2, 49.3, 83.9, 31.8, 237, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "Lantern24", 2, 10, 2, 80.2, 81.5, -78.3, 314, 255, 220, 120, "SmoothPlastic", true, true)  -- prop
part("Part", "BarrierN", 2700, 1000, 4, 0, 508, -1320, 0, 163, 162, 165, "SmoothPlastic", true, false)  -- boundary (rand van de zee, 11 dec: oude grens blokkeerde de nieuwe eilanden)
part("Part", "BarrierS", 2700, 1000, 4, 0, 508, 1320, 0, 163, 162, 165, "SmoothPlastic", true, false)  -- boundary (rand van de zee, 11 dec: oude grens blokkeerde de nieuwe eilanden)
part("Part", "BarrierW", 4, 1000, 2700, -1320, 508, 0, 0, 163, 162, 165, "SmoothPlastic", true, false)  -- boundary (rand van de zee, 11 dec: oude grens blokkeerde de nieuwe eilanden)
part("Part", "BarrierE", 4, 1000, 2700, 1320, 508, 0, 0, 163, 162, 165, "SmoothPlastic", true, false)  -- boundary (rand van de zee, 11 dec: oude grens blokkeerde de nieuwe eilanden)

local spawns = Instance.new("Folder")
spawns.Name = "Spawns"
spawns.Parent = root
do local sp = Instance.new("SpawnLocation") sp.Name = "Spawn1" sp.Size = Vector3.new(6, 1, 6) sp.CFrame = CFrame.new(0, 81.5, 32) sp.Anchored = true sp.CanCollide = false sp.Transparency = 1 sp.Duration = 0 sp.Neutral = true sp.Parent = spawns end

do local kp = Instance.new("Part") kp.Name = "KillPlane" kp.Size = Vector3.new(1800, 1, 1800) kp.CFrame = CFrame.new(0, -60, 0) kp.Anchored = true kp.CanCollide = false kp.Transparency = 1 kp:SetAttribute("RingOutOffset", 0) game:GetService("CollectionService"):AddTag(kp, "KillPlane") kp.Parent = root end

root.Parent = ws
if root.PrimaryPart == nil then
	root.PrimaryPart = root:FindFirstChildWhichIsA("BasePart")
end
return "PumpkinTown: built " .. #root:GetChildren() .. " instances"

end
