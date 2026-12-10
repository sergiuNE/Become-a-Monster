-- selene: allow(deprecated)
-- Herstel-script (uit Studio-sessie 6 dec 2026). Gebruik: require(game.ServerStorage.MapRestore.Cleanup)()
return function()
	local SS = game.ServerStorage
	local PT = workspace.PumpkinTown
	local trash = game.ServerStorage:FindFirstChild("RemovedProps") or Instance.new("Folder", SS)
	trash.Name = "RemovedProps"
	local removed = {}
	for _, inst in
		{
			workspace:FindFirstChild("GenFrankie"),
			workspace:FindFirstChild("_TestPlate"),
			PT:FindFirstChild("CityBridgeGate"),
			PT:FindFirstChild("RollStart"),
			PT.Props:FindFirstChild("GateFrostArch"),
			PT.Props:FindFirstChild("GateCandyArch"),
		}
	do
		if inst then
			table.insert(removed, inst.Name)
			inst.Parent = trash
		end
	end
	-- crystal-wezens: modellen uit de monsterbibliotheek kopiëren
	for _, n in { "EyeOrb", "GeodeCrawler", "ShroomElder", "ChainWisp" } do
		local src = SS.Monsters:FindFirstChild(n)
		if src and not SS.Creatures:FindFirstChild(n) then
			local c = src:Clone()
			c.Parent = SS.Creatures
		end
	end
	-- bloemenbolletjes rond de spawn weg
	local sd = PT:FindFirstChild("SpawnDecor")
	local nb = 0
	if sd then
		for _, p in sd:GetChildren() do
			if
				p:IsA("Part")
				and p.Shape == Enum.PartType.Ball
				and (p.Size.X < 3)
				and (p.Position - Vector3.new(0, 78.8, 32)).Magnitude > 12
			then
				p:Destroy()
				nb += 1
			end
		end
	end
	return "weg: " .. table.concat(removed, ",") .. " | bolletjes " .. nb
end
