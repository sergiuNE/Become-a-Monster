-- Bergring rond elk huis-eiland, zodat je niet ziet dat het eiland in de lucht zweeft.
-- Draai in Studio (Edit) via execute_luau. Moet bij Config.Home.positions passen.
-- Binnenrand ~r140 (gazon r125, muur r116), toppen 60-140 hoog, sneeuw op de hoogste toppen.
local POSITIONS = {
	Vector3.new(-900, 300, 1000),
	Vector3.new(-600, 300, 1180),
	Vector3.new(-300, 300, 1000),
	Vector3.new(0, 300, 1180),
	Vector3.new(300, 300, 1000),
	Vector3.new(600, 300, 1180),
	Vector3.new(900, 300, 1000),
}
local T = workspace.Terrain
local rng = Random.new(7)

for idx, P in POSITIONS do
	local phase = idx * 1.7
	for deg = 0, 359, 5 do
		local a = math.rad(deg)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		-- hoogte golft rond de ring, met wat toeval
		local h = 85 + 35 * math.sin(a * 3 + phase) + 20 * math.sin(a * 7 + phase * 2) + rng:NextNumber(-8, 8)
		local r = 178 + rng:NextNumber(-6, 10)
		local base = P + dir * r
		-- voet: breed en tot onder het eiland, zodat je geen lucht ziet
		T:FillBall(base + Vector3.new(0, -40, 0), 52, Enum.Material.Rock)
		-- gras op de binnenhelling
		T:FillBall(base - dir * 18 + Vector3.new(0, h * 0.25 - 10, 0), 34, Enum.Material.Grass)
		-- de top
		T:FillBall(base + Vector3.new(0, h * 0.55, 0), 30 + h * 0.12, Enum.Material.Rock)
		T:FillBall(base + dir * 6 + Vector3.new(0, h * 0.85, 0), 16 + h * 0.06, Enum.Material.Slate)
		if h > 105 then
			T:FillBall(base + dir * 6 + Vector3.new(0, h * 0.85 + 10, 0), 13, Enum.Material.Snow)
		end
	end
end
-- Slate is paars in deze place: toppen naar sneeuw.
T:ReplaceMaterial(
	Region3.new(Vector3.new(-1140, 200, 760), Vector3.new(1140, 520, 1420)):ExpandToGrid(4),
	4,
	Enum.Material.Slate,
	Enum.Material.Snow
)
-- Daarna: ~107 SnowPine-kopieën (met stam) op de hellingen r132-175, y305-380, geen sneeuw,
-- in workspace.HomeMountainTrees (in de place gezet, niet via dit script).
return "bergen klaar"
