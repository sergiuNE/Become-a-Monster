-- roblox-sfx: build the verified sounds straight into this place.
-- Generated. Creates SoundService/SFX/<role>, ready to hear immediately.
local SoundService = game:GetService("SoundService")

local root = SoundService:FindFirstChild("SFX")
if not root then
	root = Instance.new("Folder")
	root.Name = "SFX"
	root.Parent = SoundService
end
root:ClearAllChildren()

local BANK = {
	{ role = "ambience", id = 138404826425077, volume = 0.15, looped = true },
	{ role = "boss_roar", id = 110716346002611, volume = 0.6, looped = false },
	{ role = "brew", id = 9120341147, volume = 0.5, looped = false },
	{ role = "candy_pickup", id = 93529351909119, volume = 0.45, looped = false },
	{ role = "hit", id = 115965818546764, volume = 0.55, looped = false },
	{ role = "music_boss", id = 98757689536447, volume = 0.25, looped = true },
	{ role = "music_hub", id = 124476357052829, volume = 0.22, looped = true },
	{ role = "orb_pickup", id = 3406813517, volume = 0.55, looped = false },
	{ role = "poof", id = 101988252664265, volume = 0.6, looped = false },
	{ role = "purchase", id = 120891770644830, volume = 0.5, looped = false },
	{ role = "reveal", id = 3454671965, volume = 0.55, looped = false },
	{ role = "sword_swing", id = 135315310485417, volume = 0.5, looped = false },
	{ role = "tame", id = 108737612201173, volume = 0.55, looped = false },
	{ role = "transform", id = 104896783166331, volume = 0.55, looped = false },
	{ role = "ui_click", id = 15675059323, volume = 0.5, looped = false },
	{ role = "ui_error", id = 91501650514390, volume = 0.4, looped = false },
}

for _, e in ipairs(BANK) do
	local s = Instance.new("Sound")
	s.Name = e.role
	s.SoundId = "rbxassetid://" .. tostring(e.id)
	s.Volume = e.volume
	s.Looped = e.looped
	s.Parent = root
end

return string.format("installed %d sounds under SoundService.SFX", #BANK)
