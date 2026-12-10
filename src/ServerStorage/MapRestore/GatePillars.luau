-- Herstel-script (uit Studio-sessie 6 dec 2026). Gebruik: require(game.ServerStorage.MapRestore.GatePillars)()
return function()
	for _, n in { "GateGlowArch", "GateMoonArch" } do
		local a = workspace.PumpkinTown.Props[n]
		for _, sx in { -1, 1 } do
			local p = Instance.new("Part")
			p.Name = n .. "Pillar"
			p.Anchored = true
			p.Transparency = 1
			p.CanQuery = false
			p.Size = Vector3.new(4, a.Size.Y, 4)
			p.CFrame = a.CFrame * CFrame.new(sx * (a.Size.X / 2 - 3), 0, 0)
			p.Parent = a.Parent
		end
	end
	return "ok"
end
